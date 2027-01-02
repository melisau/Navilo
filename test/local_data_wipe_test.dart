import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navilo/data/app_settings.dart';
import 'package:navilo/data/community_session.dart';
import 'package:navilo/data/local_data_wipe.dart';
import 'package:navilo/data/local_product_store.dart';
import 'package:navilo/features/skin_test/skin_test_service.dart';
import 'package:navilo/main.dart';
import 'package:navilo/domain/policy.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MemoryTokenStore implements RefreshTokenStore {
  String? token = 'stored-token';
  bool failDelete = false;
  @override
  Future<String?> read() async => token;
  @override
  Future<void> write(String value) async => token = value;
  @override
  Future<void> delete() async {
    if (failDelete) throw StateError('locked');
    token = null;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory root, documents, temporary;
  late LocalProductStore products;
  late AppSettingsStore settings;
  late MemoryTokenStore tokens;

  final product = LocalProduct(
      barcode: '8690577001764',
      category: 'food',
      name: 'Test ürünü',
      ingredients: 'pirinç, tuz',
      reviewedAt: DateTime.utc(2027, 1, 2));

  Future<void> seed() async {
    await products.save(product);
    final source = File('${temporary.path}/picked.jpg')
      ..writeAsBytesSync([1, 2, 3]);
    await products.attachImage(product, source);
    await products.queueSubmission(product, language: 'tr');
    await settings.save(const AppSettings(
        introSeen: true, preferences: ['Alerji:milk', 'Vegan']));
    Directory('${temporary.path}/cropper').createSync();
    File('${temporary.path}/cropper/cropped.jpg').writeAsBytesSync([1]);
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({SkinTestStorage.key: '{}'});
    root = Directory.systemTemp.createTempSync('navilo_wipe_');
    documents = Directory('${root.path}/documents')..createSync();
    temporary = Directory('${root.path}/cache')..createSync();
    products =
        LocalProductStore(Directory('${documents.path}/navilo_products'));
    settings = AppSettingsStore(documents);
    tokens = MemoryTokenStore();
  });
  tearDown(() => root.deleteSync(recursive: true));

  Future<void> wipe() => wipeLocalData(
      products: products,
      settings: settings,
      session: CommunitySession(tokens),
      temporaryDirectories: [temporary]);

  Future<void> expectNothingLeft() async {
    expect(documents.listSync(recursive: true), isEmpty);
    expect(temporary.listSync(), isEmpty);
    expect(temporary.existsSync(), isTrue);
    expect((await SharedPreferences.getInstance()).getKeys(), isEmpty);
  }

  test('removes products, photos, queue, settings, skin result and session',
      () async {
    await seed();
    await wipe();
    await expectNothingLeft();
    expect(tokens.token, isNull);
  });

  test('a save still in progress cannot bring the settings back', () async {
    final saving = settings.save(const AppSettings(introSeen: true));
    await wipe();
    await saving;
    expect(documents.listSync(), isEmpty);
  });

  test('works when nothing was ever saved', () async {
    await wipe();
    await expectNothingLeft();
  });

  test('one failing step does not stop the others, and is reported', () async {
    await seed();
    tokens.failDelete = true;
    await expectLater(wipe(), throwsStateError);
    await expectNothingLeft();
  });

  testWidgets('Profile deletes everything only after confirmation',
      (tester) async {
    addTearDown(() async => tester.pumpWidget(const SizedBox()));
    await tester.runAsync(seed);

    // Real file access only completes inside runAsync.
    Future<void> waitFor(Finder finder) async {
      for (var i = 0; i < 50 && finder.evaluate().isEmpty; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(finder, findsWidgets);
    }

    await tester.pumpWidget(IngredientApp(
        storageDirectory: documents,
        initialPolicy: Policy('test', const []),
        communitySession: CommunitySession(tokens),
        temporaryDirectories: [temporary]));
    await waitFor(find.text('Profilim'));
    await tester.tap(find.text('Profilim'));
    await tester.pumpAndSettle();

    final button = find.text('Cihazdaki tüm verilerimi sil');
    Future<void> openDialog() async {
      await tester.scrollUntilVisible(button, 250,
          scrollable: find.byType(Scrollable).first);
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
    }

    await openDialog();
    await tester.tap(find.text('Vazgeç'));
    await tester.pumpAndSettle();
    expect(tokens.token, 'stored-token');
    expect(products.directory.existsSync(), isTrue);

    await openDialog();
    await tester.tap(find.text('Hepsini sil'));
    await waitFor(find.text('Başlayalım'));
    expect(find.text('Cihazdaki verilerin silindi.'), findsOneWidget);
    await tester.runAsync(expectNothingLeft);
    expect(tokens.token, isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Privacy policy shows the text of the chosen language',
      (tester) async {
    for (final (english, heading, other) in [
      (false, 'Alerji ve cilt bilgilerin', 'Your allergy and skin information'),
      (true, 'Your allergy and skin information', 'Alerji ve cilt bilgilerin'),
    ]) {
      await tester.pumpWidget(MaterialApp(
          home: PrivacyPolicyPage(key: UniqueKey(), english: english)));
      for (var i = 0; i < 50 && find.text(heading).evaluate().isEmpty; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump();
      }
      expect(find.text(heading), findsOneWidget);
      expect(find.text(other), findsNothing);
    }
  });
}
