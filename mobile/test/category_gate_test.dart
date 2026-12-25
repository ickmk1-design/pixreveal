import 'package:flutter_test/flutter_test.dart';
import 'package:pixreveal/services/level_progress.dart';

void main() {
  test('beach/fitness go to paywall without premium', () {
    for (final c in [GameCategory.beach, GameCategory.fitness]) {
      expect(categoryDestination(c, isPremium: false), '/paywall');
    }
  });
  test('beach/fitness open levels for premium', () {
    for (final c in [GameCategory.beach, GameCategory.fitness]) {
      expect(categoryDestination(c, isPremium: true), '/levels');
    }
  });
  test('other categories always open levels', () {
    for (final c in [GameCategory.cars, GameCategory.space, GameCategory.animals, GameCategory.fantasy]) {
      expect(categoryDestination(c, isPremium: false), '/levels');
    }
  });
}
