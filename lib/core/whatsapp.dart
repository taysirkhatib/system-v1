import 'package:url_launcher/url_launcher.dart';

/// wa.me link for a local phone number, adding the country code (default 961).
/// "03 412 558" -> 9613412558, "0096170..." -> 96170..., numbers already starting with the code are kept.
Uri waLink(String phone, String countryCode, String text) {
  final d = phone.replaceAll(RegExp(r'\D'), '');
  final cc = countryCode.replaceAll(RegExp(r'\D'), '');
  String n;
  if (d.isEmpty) {
    n = '';
  } else if (d.startsWith('00')) {
    n = d.substring(2);
  } else if (cc.isNotEmpty && d.startsWith(cc) && d.length > 9) {
    n = d;
  } else {
    n = cc + d.replaceFirst(RegExp(r'^0'), '');
  }
  return Uri.parse('https://wa.me/$n?text=${Uri.encodeComponent(text)}');
}

Future<bool> openWhatsApp(String phone, String countryCode, String text) =>
    launchUrl(waLink(phone, countryCode, text), mode: LaunchMode.externalApplication);

/// Fills {name}, {id}… placeholders in a message template.
String fillTemplate(String tpl, Map<String, String> v) => tpl.replaceAllMapped(RegExp(r'\{(\w+)\}'), (m) => v[m[1]] ?? m[0]!);
