// AtreaOS key generator — for the seller only, never shipped to shops.
//
//   flutter run -d windows -t lib/main_keygen.dart
//
// Reads the private key from Documents\AtreaOS Keygen\keypair.json (made by tool/gen_keypair.dart),
// signs license keys for a shop's machine ID, and logs every key issued to issued.csv next to it.
import 'dart:convert';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:path/path.dart' as p;

import 'core/license/keygen_folder.dart';
import 'core/license/license.dart';
import 'core/license/public_key.dart';
import 'core/theme.dart';
import 'core/ui/dialogs.dart';
import 'core/ui/widgets.dart';
import 'l10n/app_localizations.dart';

void main() => runApp(const KeygenApp());

class KeygenApp extends StatelessWidget {
  const KeygenApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'AtreaOS Key Generator',
    debugShowCheckedModeBanner: false,
    theme: buildTheme(dark: false, arabic: false),
    locale: const Locale('en'),
    supportedLocales: S.supportedLocales,
    localizationsDelegates: const [
      S.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: const KeygenPage(),
  );
}

class KeygenPage extends StatefulWidget {
  const KeygenPage({super.key});
  @override
  State<KeygenPage> createState() => _KeygenPageState();
}

class _KeygenPageState extends State<KeygenPage> {
  File keyFile = File(p.join(keygenFolder(homeFolder).path, 'keypair.json'));
  List<int>? seed;
  String? pub, loadError;
  final shop = TextEditingController(), mid = TextEditingController();
  String edition = 'standard';
  String? issued;
  List<List<String>> log = [];

  File get _logFile => File(p.join(keyFile.parent.path, 'issued.csv'));

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final j = jsonDecode(await keyFile.readAsString()) as Map<String, dynamic>;
      seed = base64.decode(j['privateSeed'] as String);
      pub = j['publicKey'] as String?;
      loadError = null;
    } catch (e) {
      seed = null;
      loadError = 'Could not read ${keyFile.path}\n$e';
    }
    if (await _logFile.exists()) {
      log = (await _logFile.readAsLines()).skip(1).where((l) => l.trim().isNotEmpty).map(_csvSplit).toList().reversed.toList();
    }
    if (mounted) setState(() {});
  }

  static List<String> _csvSplit(String line) {
    final out = <String>[];
    final b = StringBuffer();
    var q = false;
    for (var i = 0; i < line.length; i++) {
      final ch = line[i];
      if (q) {
        if (ch == '"' && i + 1 < line.length && line[i + 1] == '"') {
          b.write('"');
          i++;
        } else if (ch == '"') {
          q = false;
        } else {
          b.write(ch);
        }
      } else if (ch == '"') {
        q = true;
      } else if (ch == ',') {
        out.add(b.toString());
        b.clear();
      } else {
        b.write(ch);
      }
    }
    out.add(b.toString());
    return out;
  }

  static String _csv(String s) => s.contains(RegExp(r'[",\n]')) ? '"${s.replaceAll('"', '""')}"' : s;

  Future<void> _pickKeyFile() async {
    final f = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(label: 'Key pair', extensions: ['json']),
      ],
    );
    if (f == null) return;
    keyFile = File(f.path);
    await _load();
  }

  Future<void> _generate() async {
    final s = seed;
    if (s == null) return;
    final m = normalizeMachineId(mid.text);
    if (shop.text.trim().isEmpty || m.length != 16) {
      Toast.show(context, 'Enter the shop name and the 16-character machine ID', bad: true);
      return;
    }
    final id = '${m.substring(0, 4)}-${m.substring(4, 8)}-${m.substring(8, 12)}-${m.substring(12)}';
    final info = LicenseInfo(shop: shop.text.trim(), machineId: id, edition: edition, issued: DateTime.now());
    final key = await signLicense(info, s);
    // Check it the same way the app will.
    final ok = (await verifyLicense(key, id, publicKey: pub == null ? null : base64.decode(pub!))).ok;
    if (!ok) {
      if (mounted) Toast.show(context, 'Signing failed — the key pair file looks damaged', bad: true);
      return;
    }
    final exists = await _logFile.exists();
    await _logFile.writeAsString(
      '${exists ? '' : 'date,shop,machine_id,edition,key\n'}${[DateTime.now().toIso8601String().substring(0, 16), info.shop, id, edition, key].map(_csv).join(',')}\n',
      mode: FileMode.append,
      flush: true,
    );
    setState(() => issued = key);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final mismatch = pub != null && pub != kLicensePublicKey;
    return Scaffold(
      backgroundColor: c.bg,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: Gap(
              children: [
                Row(
                  children: [
                    ToneIcon('key', tone: 'red', size: 44, round: true),
                    const SizedBox(width: 14),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('AtreaOS Key Generator', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -.6)),
                        Text('For the seller only. Never give this program or the key pair to a shop.', style: TextStyle(color: c.mut)),
                      ],
                    ),
                  ],
                ),
                AoCard(
                  children: [
                    CardHead(
                      'Private key',
                      icon: 'lock',
                      trailing: AoButton(label: 'Choose file…', size: BtnSize.sm, onTap: _pickKeyFile),
                    ),
                    Text(keyFile.path, style: TextStyle(color: c.mut, fontSize: 13)),
                    if (loadError != null) Text(loadError!, style: TextStyle(color: c.red)),
                    if (seed != null && !mismatch)
                      Text(
                        'Loaded. Its public key matches the one built into this version of AtreaOS.',
                        style: TextStyle(color: c.ok, fontWeight: FontWeight.w600),
                      ),
                    if (mismatch)
                      Text(
                        'Warning: this key pair does not match the public key built into the app (lib/core/license/public_key.dart). Keys made with it will be refused.',
                        style: TextStyle(color: c.red, fontWeight: FontWeight.w600),
                      ),
                  ],
                ),
                AoCard(
                  children: [
                    const CardHead('New license', icon: 'plus'),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Field('Shop name', child: AoInput(controller: shop)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Field(
                            'Machine ID (from the shop’s activation screen)',
                            child: AoInput(controller: mid, dir: TextDirection.ltr, hint: 'XXXX-XXXX-XXXX-XXXX', onChanged: (_) => setState(() {})),
                          ),
                        ),
                      ],
                    ),
                    // The ID's last character is a check: a typo read out over the phone shows here.
                    if (normalizeMachineId(mid.text).length == 16 && !machineIdLooksRight(mid.text))
                      Text(
                        'Check this machine ID for a typo. (IDs shown by versions before the hardware lock cannot be checked; those are fine.)',
                        style: TextStyle(color: c.warn, fontWeight: FontWeight.w600),
                      ),
                    Field(
                      'Edition',
                      child: SizedBox(
                        width: 320,
                        child: Seg<String>(
                          items: const [SegItem('standard', 'Standard'), SegItem('pro', 'Pro')],
                          value: edition,
                          onChanged: (v) => setState(() => edition = v),
                        ),
                      ),
                    ),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: AoButton(label: 'Generate key', icon: 'key', kind: BtnKind.pri, onTap: seed == null ? null : _generate),
                    ),
                    if (issued != null) ...[
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: c.card2,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: c.line2),
                        ),
                        child: SelectableText(issued!, style: const TextStyle(fontFamily: 'Consolas', fontSize: 13)),
                      ),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: AoButton(
                          label: 'Copy key',
                          icon: 'copy',
                          onTap: () {
                            Clipboard.setData(ClipboardData(text: issued!));
                            Toast.show(context, 'Copied');
                          },
                        ),
                      ),
                    ],
                  ],
                ),
                AoCard(
                  children: [
                    CardHead('Issued keys', icon: 'file', sub: _logFile.path),
                    if (log.isEmpty)
                      const EmptyState('key', 'No keys issued yet')
                    else
                      Column(
                        children: [
                          for (var i = 0; i < log.length && i < 100; i++)
                            ListRow(
                              first: i == 0,
                              children: [
                                TitleSub(
                                  log[i].length > 1 ? log[i][1] : '?',
                                  '${log[i].isNotEmpty ? log[i][0] : ''} · ${log[i].length > 2 ? log[i][2] : ''} · ${log[i].length > 3 ? log[i][3] : ''}',
                                ),
                                if (log[i].length > 4)
                                  AoButton(
                                    icon: 'copy',
                                    size: BtnSize.sm,
                                    kind: BtnKind.ghost,
                                    tooltip: 'Copy key',
                                    onTap: () {
                                      Clipboard.setData(ClipboardData(text: log[i][4]));
                                      Toast.show(context, 'Copied');
                                    },
                                  ),
                              ],
                            ),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
