import 'package:flutter_test/flutter_test.dart';
import 'package:omundu/core/models/core_models.dart';

void main() {
  test('parses the nested backend version response', () {
    final result = VersionCheckResult.fromJson({
      'update_available': true,
      'update_required': false,
      'latest_version': {
        'version_code': '1.0.8',
        'is_mandatory': false,
      },
    });

    expect(result.updateAvailable, isTrue);
    expect(result.updateRequired, isFalse);
    expect(result.isMandatory, isFalse);
    expect(result.latestVersion, '1.0.8');
  });
}
