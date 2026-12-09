import 'package:flutter_test/flutter_test.dart';
import 'package:atreaos/core/printing/invoice_pdf.dart';

/// Receipts mix English and Arabic (the footer, names); each language is drawn as its own piece.
void main() {
  test('footer with both languages splits into English, separator, Arabic', () {
    expect(scriptRuns('Thank you — fresh every day · شكراً لزيارتكم'), [('Thank you — fresh every day', false), ('·', false), ('شكراً لزيارتكم', true)]);
  });

  test('Arabic first, then English', () {
    expect(scriptRuns('ملحمة الأمانة - Amana Butchery'), [('ملحمة الأمانة', true), ('-', false), ('Amana Butchery', false)]);
  });

  test('one language stays one piece, punctuation inside English is kept', () {
    expect(scriptRuns('Garlic sauce (toum)'), [('Garlic sauce (toum)', false)]);
    expect(scriptRuns('شكراً لزيارتكم، أهلاً'), [('شكراً لزيارتكم، أهلاً', true)]);
  });
}
