import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shoplite/data/api_client.dart';
import 'package:shoplite/data/product_repository.dart';
import 'package:shoplite/models/product.dart';
import 'package:shoplite/models/product_page.dart';
import 'package:shoplite/providers/catalog_provider.dart';

class MockProductRepository extends Mock implements ProductRepository {}

void main() {
  late MockProductRepository repo;
  late CatalogProvider catalog;

  setUp(() {
    repo = MockProductRepository();
    catalog = CatalogProvider(repo, pageSize: 10);
  });

  test(
    'CatalogProvider.refresh: repository-оос эхний хуудсыг нэг удаа авна',
    () async {
      when(() => repo.fetchProducts(limit: 10, skip: 0)).thenAnswer(
        (_) async => const ProductPage(
          products: [Product(id: 1, title: 'Phone', price: 100)],
          total: 25,
          skip: 0,
          limit: 10,
        ),
      );

      await catalog.refresh();

      expect(catalog.products.single.title, 'Phone');
      expect(catalog.hasMore, isTrue);
      expect(catalog.isLoading, isFalse);
      verify(() => repo.fetchProducts(limit: 10, skip: 0)).called(1);
    },
  );

  test(
    'CatalogProvider.refresh: ApiException гарвал error мессеж хадгална',
    () async {
      when(() => repo.fetchProducts(limit: 10, skip: 0))
          .thenThrow(const ApiException('Сүлжээ алга'));

      await catalog.refresh();

      expect(catalog.error, 'Сүлжээ алга');
      expect(catalog.products, isEmpty);
      expect(catalog.isLoading, isFalse);
    },
  );
}
