import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../common.dart';

/// Centered card on the canvas with the shop logo, used by activation, setup and sign-in.
class AuthFrame extends ConsumerWidget {
  const AuthFrame({super.key, required this.icon, required this.title, required this.sub, required this.children, this.width = 460});
  final String icon, title, sub;
  final List<Widget> children;
  final double width;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c, t = context.t, s = ref.watch(settingsProvider);
    return Scaffold(
      backgroundColor: c.bg,
      body: Stack(children: [
        Positioned(
          top: -160,
          left: -120,
          child: Container(width: 520, height: 520, decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [c.glowRed, c.glowRed.withValues(alpha: 0)]))),
        ),
        Positioned(
          bottom: -200,
          right: -140,
          child: Container(width: 560, height: 560, decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [c.glowAmber, c.glowAmber.withValues(alpha: 0)]))),
        ),
        PositionedDirectional(
          top: 18,
          end: 22,
          child: SizedBox(
            width: 190,
            child: Seg<String>(
              small: true,
              items: const [SegItem('en', 'English'), SegItem('ar', 'العربية')],
              value: s.lang,
              onChanged: (v) => ref.read(settingsRepoProvider).set('lang', v),
            ),
          ),
        ),
        Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: width),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Container(
                    width: 52,
                    height: 52,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: c.card,
                      border: Border.all(color: c.wordmark, width: 2),
                      boxShadow: const [BoxShadow(color: Color(0x99A4231D), blurRadius: 16, offset: Offset(0, 6), spreadRadius: -10)],
                    ),
                    child: MzIcon('scale', size: 26, stroke: 2, color: c.wordmark),
                  ),
                  const SizedBox(width: 12),
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(t.app.toUpperCase(), style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: 1.2, color: c.wordmark, height: 1)),
                    Text(t.tagline, style: TextStyle(fontSize: 12.5, color: c.mut)),
                  ]),
                ]),
                const SizedBox(height: 22),
                Container(
                  padding: const EdgeInsets.fromLTRB(28, 26, 28, 26),
                  decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(24), border: Border.all(color: c.line), boxShadow: c.shadowDialog),
                  child: Gap(gap: 16, children: [
                    Row(children: [
                      ToneIcon(icon, tone: 'red', size: 40, round: true),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(title, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800, letterSpacing: -.4)),
                          Text(sub, style: TextStyle(fontSize: 13.5, color: c.mut)),
                        ]),
                      ),
                    ]),
                    ...children,
                  ]),
                ),
              ]),
            ),
          ),
        ),
      ]),
    );
  }
}
