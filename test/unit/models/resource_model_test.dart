import 'package:flutter_test/flutter_test.dart';
import 'package:mentor_her/features/resources/model/resource_model.dart';

void main() {
  group('ResourceModel', () {
    final testJson = {
      'id': 'res_1',
      'title': 'Leadership 101',
      'description': 'An introductory guide to leadership',
      'type': 'article',
      'url': 'https://example.com/article',
      'thumbnailUrl': 'https://example.com/thumb.jpg',
      'content': 'Full article content...',
      'authorId': 'author_1',
      'authorName': 'Jane Doe',
      'tags': ['leadership', 'education'],
      'category': 'leadership',
      'viewCount': 150,
      'likeCount': 42,
      'isFeatured': true,
      'createdAt': '2024-01-01T00:00:00.000Z',
      'updatedAt': '2024-06-01T00:00:00.000Z',
    };

    test('fromJson creates valid ResourceModel', () {
      final resource = ResourceModel.fromJson(testJson);

      expect(resource.id, 'res_1');
      expect(resource.title, 'Leadership 101');
      expect(resource.type, ResourceType.article);
      expect(resource.category, ResourceCategory.leadership);
      expect(resource.viewCount, 150);
      expect(resource.likeCount, 42);
      expect(resource.isFeatured, isTrue);
      expect(resource.tags, hasLength(2));
    });

    test('toJson produces valid map', () {
      final resource = ResourceModel.fromJson(testJson);
      final json = resource.toJson();

      expect(json['id'], 'res_1');
      expect(json['type'], 'article');
      expect(json['category'], 'leadership');
    });

    test('copyWith creates updated copy', () {
      final resource = ResourceModel.fromJson(testJson);
      final updated = resource.copyWith(viewCount: 200, isFeatured: false);

      expect(updated.viewCount, 200);
      expect(updated.isFeatured, isFalse);
      expect(updated.id, resource.id);
    });

    test('fromJson handles missing optional fields', () {
      final minimalJson = {
        'id': 'res_2',
        'title': 'Test',
        'type': 'article',
        'authorId': 'author_1',
        'createdAt': '2024-01-01T00:00:00.000Z',
        'updatedAt': '2024-01-01T00:00:00.000Z',
      };

      final resource = ResourceModel.fromJson(minimalJson);

      expect(resource.description, isNull);
      expect(resource.url, isNull);
      expect(resource.tags, isEmpty);
      expect(resource.viewCount, 0);
      expect(resource.isFeatured, isFalse);
    });
  });

  group('ResourceType', () {
    test('fromString returns correct type', () {
      expect(ResourceType.fromString('article'), ResourceType.article);
      expect(ResourceType.fromString('video'), ResourceType.video);
      expect(ResourceType.fromString('document'), ResourceType.document);
      expect(ResourceType.fromString('podcast'), ResourceType.podcast);
      expect(ResourceType.fromString('course'), ResourceType.course);
    });

    test('fromString returns article for unknown', () {
      expect(ResourceType.fromString('unknown'), ResourceType.article);
    });
  });

  group('ResourceCategory', () {
    test('fromString returns correct category', () {
      expect(ResourceCategory.fromString('general'), ResourceCategory.general);
      expect(
        ResourceCategory.fromString('academic'),
        ResourceCategory.academic,
      );
      expect(
        ResourceCategory.fromString('leadership'),
        ResourceCategory.leadership,
      );
      expect(ResourceCategory.fromString('career'), ResourceCategory.career);
      expect(
        ResourceCategory.fromString('wellness'),
        ResourceCategory.wellness,
      );
      expect(ResourceCategory.fromString('skills'), ResourceCategory.skills);
    });

    test('fromString returns general for unknown', () {
      expect(ResourceCategory.fromString('unknown'), ResourceCategory.general);
    });
  });
}
