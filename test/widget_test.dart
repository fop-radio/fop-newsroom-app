import 'package:flutter_test/flutter_test.dart';
import 'package:fop_newsroom/models.dart';

void main() {
  test('Article parses gateway JSON', () {
    final a = Article.fromJson({
      'id': 7,
      'status': 'in_review',
      'title': 'Market fire',
      'desk_category': 'Local',
      'featured_image': 'abc',
      'can_publish': true,
      'date_updated': '2026-12-16T10:00:00Z',
    });
    expect(a.id, 7);
    expect(a.canPublish, isTrue);
    expect(a.canEdit, isFalse);
    expect(a.featuredImage, 'abc');
  });

  test('Config falls back to built-in desks and styles', () {
    final c = NewsroomConfig.fromJson({});
    expect(c.desks, contains('Sport'));
    expect(c.styles.length, 8);
  });
}
