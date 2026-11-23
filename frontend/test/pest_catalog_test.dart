import 'package:agriassist/data/pest_catalog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('pest catalog contains only the six supported model classes', () {
    expect(pestCatalog, hasLength(6));
    expect(
      activePestCatalog.map((pest) => pest.slug),
      unorderedEquals([
        'brown-planthopper',
        'green-leafhopper',
        'leaf-folder',
        'rice-bug',
        'stem-borer',
        'whorl-maggot',
      ]),
    );
  });
}
