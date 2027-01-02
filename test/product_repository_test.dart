import 'package:flutter_test/flutter_test.dart';
import 'package:navilo/data/product_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<Map<String, dynamic>> offline(Uri uri) async =>
      throw const FormatException('Product not found');

  test('Cosmetic barcode scanned on the food tab is found in the catalogue',
      () async {
    final product = await ProductRepository(loader: offline)
        .find('8691190703004', category: 'food');
    expect(product.category, 'cosmetic');
  });

  test('Food barcode scanned on the cosmetic tab is found in the catalogue',
      () async {
    final product = await ProductRepository(loader: offline)
        .find('8697702984183', category: 'cosmetic');
    expect(product.category, 'food');
  });

  for (final (selected, host, found, order) in [
    (
      'food',
      'world.openbeautyfacts.org',
      'cosmetic',
      [
        'world.openfoodfacts.org',
        'world.openproductsfacts.org',
        'world.openpetfoodfacts.org',
        'world.openbeautyfacts.org',
      ]
    ),
    (
      'cosmetic',
      'world.openfoodfacts.org',
      'food',
      [
        'world.openbeautyfacts.org',
        'world.openproductsfacts.org',
        'world.openfoodfacts.org',
      ]
    ),
  ]) {
    test('Open Facts falls back from the $selected sources to $found', () async {
      final requested = <String>[];
      final product = await ProductRepository(loader: (uri) async {
        requested.add(uri.host);
        if (uri.host != host) return {'status': 0};
        return {
          'status': 1,
          'product': {'ingredients_text': 'Aqua'}
        };
      }).find('12345670', category: selected);
      expect(product.category, found);
      expect(requested, order);
    });
  }

  test(
      'Empty translated field falls back, preserves original ingredients and evidence',
      () {
    final p = ProductRecord.parse('12345670', {
      'status': 1,
      'product': {
        'ingredients_text_tr': '',
        'ingredients_text': 'Dimethicone, Parfum',
        'allergens_tags': ['en:milk'],
        'traces_tags': ['en:gluten'],
        'labels_tags': ['en:lactose-free'],
        'last_modified_t': 1000
      }
    });
    expect(p.ingredients, 'Dimethicone, Parfum');
    expect(p.allergens, ['en:milk']);
    expect(p.traces, ['en:gluten']);
    expect(p.modified, isNotNull);
  });
  test('Unknown product or missing ingredients never yields analysis data', () {
    expect(() => ProductRecord.parse('12345670', {'status': 0}),
        throwsFormatException);
    expect(() => ProductRecord.parse('12345670', {'status': 1, 'product': {}}),
        throwsFormatException);
  });
}
