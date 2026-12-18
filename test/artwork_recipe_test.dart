import 'package:flutter_test/flutter_test.dart';
import 'package:test_app/data/models/generation_options.dart';
import 'package:test_app/ui/artwork/artwork_recipe.dart';

void main() {
  ArtworkRecipe recipe(int seed, {double creativity = 0.5}) => ArtworkRecipe.of(
    prompt: 'A paper lantern',
    seed: seed,
    options: GenerationOptions(creativity: creativity),
  );

  test('different settings do not reuse an old drawing', () {
    expect(
      recipe(1, creativity: 0.501),
      isNot(same(recipe(1, creativity: 0.504))),
    );
  });

  test('recent recipes stay cached while older drawings can be reclaimed', () {
    final old = recipe(42);
    final current = recipe(43);
    for (var i = 100; i < 400; i++) {
      recipe(i);
      expect(recipe(43), same(current));
    }
    final rebuilt = recipe(42);
    expect(rebuilt, isNot(same(old)));
    expect(rebuilt.background, old.background);
    expect(rebuilt.shapes.length, old.shapes.length);
    expect(rebuilt.backgroundAngle, old.backgroundAngle);
  });
}
