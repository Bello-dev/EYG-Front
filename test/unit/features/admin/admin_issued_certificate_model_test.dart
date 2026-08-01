import 'package:flutter_test/flutter_test.dart';
import 'package:mentor_her/features/admin/model/admin_models.dart';

void main() {
  test('AdminIssuedCertificateModel parses guest certificate payload', () {
    final model = AdminIssuedCertificateModel.fromJson({
      'id': '11111111-1111-1111-1111-111111111111',
      'certificate_number': 'MHC-20260801-ABCD1234',
      'recipient_name': 'Marie Guest',
      'course_id': '22222222-2222-2222-2222-222222222222',
      'course_title': 'Certification',
      'score_percent': 91,
      'issued_at': '2026-08-01',
      'access_url': 'https://example.test/cert.pdf',
      'verify_url': 'https://example.test/verify',
      'issuance_source': 'ADMIN_MANUAL',
      'user_id': null,
      'status': 'ACTIVE',
    });

    expect(model.recipientName, 'Marie Guest');
    expect(model.userId, isNull);
    expect(model.scorePercent, 91);
    expect(model.issuanceSource, 'ADMIN_MANUAL');
    expect(model.accessUrl, contains('cert.pdf'));
  });

  test(
    'AdminIssuedCertificateModel parses existing-user camelCase payload',
    () {
      final model = AdminIssuedCertificateModel.fromJson({
        'id': 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa',
        'certificateNumber': 'MHC-20260801-ZZZZ9999',
        'recipientName': 'Amina Mentor',
        'courseId': 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb',
        'courseTitle': 'Level 1',
        'scorePercent': 88,
        'issuedAt': '2026-08-01',
        'accessUrl': '',
        'verifyUrl': 'https://example.test/v',
        'issuanceSource': 'ADMIN_MANUAL',
        'userId': 'cccccccc-cccc-cccc-cccc-cccccccccccc',
        'status': 'ACTIVE',
      });

      expect(model.userId, 'cccccccc-cccc-cccc-cccc-cccccccccccc');
      expect(model.courseTitle, 'Level 1');
    },
  );
}
