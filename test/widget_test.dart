import 'package:flutter_test/flutter_test.dart';
import 'package:pathfinder/features/roadmap/data/roadmap_model.dart';

void main() {
  test('roadmap progress is counted from done modules', () {
    final roadmap = Roadmap.fromMap({
      'title': 'Flutter',
      'description': 'd',
      'level': 'Beginner',
      'duration': '3 Months',
      'sections': [
        {
          'title': 'Basics',
          'modules': [
            {'title': 'Dart', 'description': 'x', 'done': true},
            {'title': 'Widgets', 'description': 'y'},
          ],
        },
      ],
    }, 'id1');
    expect(roadmap.totalModules, 2);
    expect(roadmap.doneModules, 1);
    expect(roadmap.percent, 50);
  });
}
