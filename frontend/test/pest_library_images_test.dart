import 'package:agriassist/data/pest_catalog.dart';
import 'package:agriassist/models/models.dart';
import 'package:agriassist/models/selected_image.dart';
import 'package:agriassist/screens/feature_screens.dart';
import 'package:agriassist/screens/identify_screen.dart';
import 'package:agriassist/services/api_client.dart';
import 'package:agriassist/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _PestLibraryApiClient extends ApiClient {
  _PestLibraryApiClient(this._pests);

  final List<PestInfo> _pests;
  var identifyCalls = 0;
  SelectedImage? identifiedImage;

  @override
  Future<List<PestInfo>> pests() async => _pests;

  @override
  Future<IdentifyResult> identify(SelectedImage file) async {
    identifyCalls++;
    identifiedImage = file;
    return const IdentifyResult(
      detected: false,
      label: 'No supported rice pest detected',
      confidence: 0,
    );
  }
}

void main() {
  const expected = <(String, String, String)>[
    (
      'brown-planthopper',
      'Brown Planthopper',
      'assets/images/pests/brown-planthopper.jpg',
    ),
    (
      'green-leafhopper',
      'Green Leafhopper',
      'assets/images/pests/green-leafhopper.jpg',
    ),
    ('leaf-folder', 'Leaf Folder', 'assets/images/pests/leaf-folder.jpg'),
    ('rice-bug', 'Rice Bug', 'assets/images/pests/rice-bug.jpg'),
    ('stem-borer', 'Stem Borer', 'assets/images/pests/stem-borer.jpg'),
    ('whorl-maggot', 'Whorl Maggot', 'assets/images/pests/whorl-maggot.jpg'),
  ];

  testWidgets('Pest Library maps all six classes to loadable images', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final pests = [
      for (final (slug, name, _) in expected)
        PestInfo(
          id: 1,
          slug: slug,
          commonName: name,
          description: 'Description',
          symptoms: 'Symptoms',
          damage: 'Damage',
          management: 'Management',
        ),
    ];

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthService>(
        create: (_) => AuthService(api: _PestLibraryApiClient(pests)),
        child: const MaterialApp(home: Scaffold(body: LibraryScreen())),
      ),
    );
    await tester.pumpAndSettle();

    final renderedAssets = tester
        .widgetList<Image>(find.byType(Image))
        .map((image) => image.image)
        .whereType<AssetImage>()
        .map((image) => image.assetName)
        .toSet();

    for (final (slug, name, asset) in expected) {
      expect(find.text(name), findsOneWidget, reason: slug);
      expect(renderedAssets, contains(asset), reason: slug);
      expect(pestAssetFor(slug)?.asset, asset, reason: slug);
      expect((await rootBundle.load(asset)).lengthInBytes, greaterThan(0));
    }

    await tester.enterText(find.byType(TextField).first, 'Rice Bug');
    await tester.pumpAndSettle();
    expect(find.text('Rice Bug'), findsAtLeastNWidgets(1));
    expect(find.text('Brown Planthopper'), findsNothing);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    final saveButton = find.byTooltip('Save pest').first;
    await tester.ensureVisible(saveButton);
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    final savedFilter = find.text('Saved');
    final filterList = find.byType(ListView).first;
    await tester.ensureVisible(filterList);
    await tester.drag(filterList, const Offset(-1000, 0));
    await tester.pumpAndSettle();
    await tester.ensureVisible(savedFilter);
    await tester.tap(savedFilter);
    await tester.pumpAndSettle();
    expect(find.text('Brown Planthopper'), findsOneWidget);
    expect(find.text('Green Leafhopper'), findsNothing);

    final detailsButton = find.widgetWithText(FilledButton, 'View Details');
    await tester.ensureVisible(detailsButton);
    await tester.tap(detailsButton);
    await tester.pumpAndSettle();
    final dialog = find.byType(Dialog);
    expect(
      find.descendant(of: dialog, matching: find.text('Description')),
      findsNWidgets(2),
    );
    expect(
      find.descendant(
        of: dialog,
        matching: find.text('Management and Prevention'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('Identification samples use catalog images without predicting', (
    tester,
  ) async {
    final api = _PestLibraryApiClient(const []);
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthService>(
        create: (_) => AuthService(api: api),
        child: const MaterialApp(home: Scaffold(body: IdentifyScreen())),
      ),
    );
    await tester.pumpAndSettle();

    final sampleTitle = find.text('Sample Images');
    final outerScroll = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(sampleTitle, 300, scrollable: outerScroll);
    final sampleList = find.byWidgetPredicate(
      (widget) =>
          widget is ListView && widget.scrollDirection == Axis.horizontal,
    );
    final horizontalScroll = find.descendant(
      of: sampleList,
      matching: find.byType(Scrollable),
    );
    for (final (slug, name, asset) in expected) {
      final catalogPest = pestAssetFor(slug)!;
      expect(catalogPest.asset, asset, reason: slug);

      final nameFinder = find.text(name);
      await tester.scrollUntilVisible(
        nameFinder,
        200,
        scrollable: horizontalScroll,
      );
      await tester.ensureVisible(nameFinder);
      final sampleImage = find.descendant(
        of: find.ancestor(of: nameFinder, matching: find.byType(InkWell)),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Image &&
              widget.image is AssetImage &&
              (widget.image as AssetImage).assetName == asset,
        ),
      );
      expect(sampleImage, findsOneWidget, reason: slug);
      await tester.tap(nameFinder);
      await tester.pumpAndSettle();
      expect(api.identifyCalls, 0, reason: 'Samples must not auto-submit');
    }

    await tester.drag(outerScroll, const Offset(0, 1000));
    await tester.pumpAndSettle();
    expect(find.text('Image ready for identification'), findsOneWidget);
    expect(find.text('whorl-maggot.jpg'), findsOneWidget);
    expect(api.identifyCalls, 0);

    await tester.scrollUntilVisible(
      find.text('Identify Pest'),
      300,
      scrollable: outerScroll,
    );
    await tester.tap(find.text('Identify Pest'));
    await tester.pumpAndSettle();
    expect(api.identifyCalls, 1);
    expect(api.identifiedImage?.name, 'whorl-maggot.jpg');
    expect(api.identifiedImage?.bytes, isNotEmpty);
  });
}
