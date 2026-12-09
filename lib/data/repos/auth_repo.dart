import 'dart:isolate';

import 'package:bcrypt/bcrypt.dart';
import 'package:drift/drift.dart';

import '../../core/ids.dart';
import '../../core/permissions.dart';
import '../models.dart';

/// Who is signed in, and what they may do.
class Session {
  Session(this.user, this.role);
  final User user;
  final Role role;

  /// The owner can do everything; anyone else has the pages and rights the owner gave them.
  late final Set<Perm> perms = role.isOwner ? Perm.values.toSet() : Perm.parse(user.permissions ?? role.permissions);
  bool get isOwner => role.isOwner;
  bool can(Perm p) => perms.contains(p);
  bool canPage(String page) {
    final p = pagePerm[page];
    return p == null || can(p);
  }

  /// The first page this person may open, in rail order (settings is always open).
  String get home => pagePerm.keys.firstWhere(canPage, orElse: () => 'settings');
}

/// Users, roles and sign-in. Passwords and PINs are stored as bcrypt hashes.
class AuthRepo {
  AuthRepo(this.db);
  final AppDatabase db;

  static Future<String> hash(String secret) => Isolate.run(() => BCrypt.hashpw(secret, BCrypt.gensalt(logRounds: 10)));
  static Future<bool> check(String secret, String hash) => Isolate.run(() {
    try {
      return BCrypt.checkpw(secret, hash);
    } catch (_) {
      return false;
    }
  });

  Future<bool> hasUsers() async =>
      (await (db.select(db.users)
                ..where((t) => t.deletedAt.isNull())
                ..limit(1))
              .get())
          .isNotEmpty;

  Future<List<User>> users() =>
      (db.select(db.users)
            ..where((t) => t.deletedAt.isNull())
            ..orderBy([(t) => OrderingTerm.asc(t.displayName)]))
          .get();

  Future<List<Role>> roles() =>
      (db.select(db.roles)
            ..where((t) => t.deletedAt.isNull())
            ..orderBy([(t) => OrderingTerm.desc(t.isOwner), (t) => OrderingTerm.asc(t.name)]))
          .get();

  Future<Role?> role(String id) => (db.select(db.roles)..where((t) => t.id.equals(id))).getSingleOrNull();

  /// First run: creates the Owner role (all permissions) and the owner account.
  Future<Session> createOwner({required String name, required String username, required String password, String? pin}) async {
    final ph = await hash(password);
    final pinH = (pin == null || pin.isEmpty) ? null : await hash(pin);
    return db.transaction(() async {
      final roleId = newId();
      await db
          .into(db.roles)
          .insert(RolesCompanion.insert(id: Value(roleId), name: 'Owner', isOwner: const Value(true), permissions: Value(Perm.encode(Perm.values))));
      await db
          .into(db.roles)
          .insert(RolesCompanion.insert(name: 'Cashier', permissions: Value(Perm.encode([Perm.sell, Perm.reservations, Perm.invoices, Perm.payments]))));
      final uid = newId();
      await db
          .into(db.users)
          .insert(
            UsersCompanion.insert(
              id: Value(uid),
              username: username.trim().toLowerCase(),
              displayName: name.trim(),
              passwordHash: ph,
              pinHash: Value(pinH),
              roleId: roleId,
            ),
          );
      final u = await (db.select(db.users)..where((t) => t.id.equals(uid))).getSingle();
      final r = await (db.select(db.roles)..where((t) => t.id.equals(roleId))).getSingle();
      return Session(u, r);
    });
  }

  Future<Session?> login(String username, String password) async {
    final u = await (db.select(
      db.users,
    )..where((t) => t.username.equals(username.trim().toLowerCase()) & t.deletedAt.isNull() & t.active.equals(true))).getSingleOrNull();
    if (u == null) {
      await hash('timing-equaliser');
      return null;
    }
    if (!await check(password, u.passwordHash)) return null;
    return _open(u);
  }

  Future<Session?> loginPin(String userId, String pin) async {
    final u = await (db.select(db.users)..where((t) => t.id.equals(userId) & t.deletedAt.isNull() & t.active.equals(true))).getSingleOrNull();
    if (u == null || u.pinHash == null) return null;
    if (!await check(pin, u.pinHash!)) return null;
    return _open(u);
  }

  Future<Session?> _open(User u) async {
    final r = await role(u.roleId);
    if (r == null) return null;
    await (db.update(db.users)..where((t) => t.id.equals(u.id))).write(UsersCompanion(lastLoginAt: Value(DateTime.now())));
    return Session(u, r);
  }

  /// Returns false when the username is taken by someone else.
  /// The role new employees are filed under (their own permissions decide what they can do).
  Future<String> staffRoleId() async {
    final r = (await roles()).where((r) => !r.isOwner).firstOrNull;
    if (r != null) return r.id;
    final id = newId();
    await db.into(db.roles).insert(RolesCompanion.insert(id: Value(id), name: 'Staff'));
    return id;
  }

  /// Returns false when the username is taken by someone else. [perms] is what the person may
  /// open and do; leave it null to keep what they have.
  Future<bool> saveUser({
    String? id,
    required String username,
    required String name,
    required String roleId,
    String? password,
    String? pin,
    bool active = true,
    Set<Perm>? perms,
  }) async {
    final un = username.trim().toLowerCase();
    final clash = await (db.select(db.users)..where((t) => t.username.equals(un) & t.deletedAt.isNull())).get();
    if (clash.any((u) => u.id != id)) return false;
    final now = DateTime.now();
    final ph = (password == null || password.isEmpty) ? null : await hash(password);
    final pinH = (pin == null || pin.isEmpty) ? null : await hash(pin);
    if (id == null) {
      await db
          .into(db.users)
          .insert(
            UsersCompanion.insert(
              username: un,
              displayName: name.trim(),
              passwordHash: ph ?? '',
              pinHash: Value(pinH),
              roleId: roleId,
              active: Value(active),
              permissions: Value(perms == null ? null : Perm.encode(perms)),
            ),
          );
    } else {
      await (db.update(db.users)..where((t) => t.id.equals(id))).write(
        UsersCompanion(
          username: Value(un),
          displayName: Value(name.trim()),
          roleId: Value(roleId),
          active: Value(active),
          passwordHash: ph == null ? const Value.absent() : Value(ph),
          pinHash: pinH == null ? const Value.absent() : Value(pinH),
          permissions: perms == null ? const Value.absent() : Value(Perm.encode(perms)),
          updatedAt: Value(now),
        ),
      );
    }
    return true;
  }

  Future<void> saveRole({String? id, required String name, required Set<Perm> perms}) async {
    if (id == null) {
      await db.into(db.roles).insert(RolesCompanion.insert(name: name.trim(), permissions: Value(Perm.encode(perms))));
    } else {
      await (db.update(db.roles)..where((t) => t.id.equals(id))).write(
        RolesCompanion(name: Value(name.trim()), permissions: Value(Perm.encode(perms)), updatedAt: Value(DateTime.now())),
      );
    }
  }
}
