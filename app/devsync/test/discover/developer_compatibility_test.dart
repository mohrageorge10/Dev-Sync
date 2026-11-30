import 'package:devsync/features/discover_project/data/model/developer_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DeveloperModel compatibility scoring', () {
    final currentUser = <String, dynamic>{
      'uid': 'me',
      'track': 'uiUx',
      'level': 'intermediate',
      'skills': ['Figma', 'Flutter', 'Firebase'],
      'country': 'Egypt',
      'nativeLanguage': 'Arabic',
    };

    test('scores complementary track with shared skills and location high', () {
      final dev = DeveloperModel.fromFirestore({
        'uid': 'dev1',
        'name': 'Mohraeel George',
        'track': 'mobile',
        'level': 'intermediate',
        'skills': ['Flutter', 'Dart', 'Firebase', 'Python'],
        'country': 'Egypt',
        'nativeLanguage': 'Arabic',
        'bio': 'Mobile developer building Flutter apps.',
        'githubConnected': true,
      }, currentUser: currentUser);

      expect(dev.matchPercent, greaterThanOrEqualTo(85));
      expect(dev.matchReasons.length, 5);
      expect(
        dev.matchReasons.first.detail.toLowerCase(),
        contains('complementary'),
      );
    });

    test('parses isPro from subscription map', () {
      final dev = DeveloperModel.fromFirestore({
        'uid': 'dev2',
        'name': 'Pro Dev',
        'track': 'backend',
        'subscription': {'plan': 'pro'},
      }, currentUser: currentUser);

      expect(dev.isPro, isTrue);
    });
  });
}
