import 'package:flutter_test/flutter_test.dart';
import 'package:omundu/core/services/whatsapp_contact.dart';

void main() {
  test('national and international variants resolve to the same recipient', () {
    for (final input in [
      '6 73 20 87 42',
      '+237 673 208 742',
      '237673208742',
      '00237 673208742',
    ]) {
      expect(whatsappNumber(input), '237673208742');
    }
  });

  test(
    'the draft is intact after decoding, including punctuation and accents',
    () {
      const draft = 'Bonjour Aïcha, rapport du 1 au 7 ? Merci & à bientôt.';
      final uri = whatsappDraftUri('+237673208742', draft);
      expect(uri?.host, 'wa.me');
      expect(uri?.path, '/237673208742');
      expect(uri?.queryParameters, {'text': draft});
    },
  );

  test('an internal account identifier is not a WhatsApp number', () {
    expect(whatsappDraftUri('em_123456789', 'test'), isNull);
  });
}
