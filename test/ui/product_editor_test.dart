import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kcoin_merchant/ui/widgets/product_image_thumbnail.dart';
import 'package:kcoin_merchant/ui/widgets/product_models.dart';

void main() {
  void expectCover(WidgetTester tester, String name, {required bool selected}) {
    final thumbnail = find.byKey(ValueKey<String>(name));
    expect(thumbnail, findsOneWidget);
    expect(tester.widget<ProductImageThumbnail>(thumbnail).isCover, selected);
    expect(
      find.descendant(of: thumbnail, matching: find.text('Cover')),
      selected ? findsOneWidget : findsNothing,
    );
    final semantics = tester.widget<Semantics>(
      find.descendant(of: thumbnail, matching: find.byType(Semantics)).first,
    );
    expect(semantics.properties.selected, selected);
    final outline = tester.widget<DecoratedBox>(
      find.descendant(
        of: thumbnail,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              widget.decoration is BoxDecoration &&
              (widget.decoration as BoxDecoration).border != null,
        ),
      ),
    );
    final border = (outline.decoration as BoxDecoration).border! as Border;
    expect(border.top.width, selected ? 3 : 1);
    if (selected) {
      final badge = tester.widget<Container>(
        find
            .ancestor(
              of: find.descendant(of: thumbnail, matching: find.text('Cover')),
              matching: find.byType(Container),
            )
            .first,
      );
      expect(border.top.color, (badge.decoration! as BoxDecoration).color);
    } else {
      expect(
        border.top.color,
        Theme.of(tester.element(thumbnail)).dividerColor,
      );
    }
  }

  test('stored cover is first even when media order differs', () {
    final images = productImageDrafts({
      'image_url': 'cover.png',
      'images': [
        {'url': 'other.png'},
        {'url': 'cover.png'},
        {'url': 'other.png'},
      ],
    });
    expect(images.map((image) => image.url), ['cover.png', 'other.png']);
  });

  test('legacy cover absent from media is retained', () {
    final images = productImageDrafts({
      'image_url': 'cover.png',
      'images': [
        {'url': 'other.png'},
      ],
    });
    expect(images.map((image) => image.url), ['cover.png', 'other.png']);
    expect(productImageDrafts(null), isEmpty);
  });

  test('selecting a cover keeps other images in their relative order', () {
    final images = [
      ImageDraft(url: 'first.png'),
      ImageDraft(url: 'second.png'),
      ImageDraft(url: 'third.png'),
    ];
    selectCoverImage(images, 2);
    expect(images.map((image) => image.url), [
      'third.png',
      'first.png',
      'second.png',
    ]);
    selectCoverImage(images, 0);
    expect(images.first.url, 'third.png');
    images.removeAt(0);
    expect(images.first.url, 'first.png');
  });

  test('publication and stock statuses remain distinct in the editor', () {
    expect(productEditorStatus(null), 'active');
    expect(productEditorStatus({'status': 'out_of_stock'}), 'out_of_stock');
    expect(productEditorStatus({'status': 'draft'}), 'draft');
    expect(productEditorStatus({'status': 'archived'}), 'archived');
    expect(productEditorStatus({'status': 'inactive'}), 'draft');
  });

  testWidgets('clicking another thumbnail moves the cover outline and badge', (
    tester,
  ) async {
    final images = [
      ImageDraft(name: 'one'),
      ImageDraft(name: 'two'),
      ImageDraft(name: 'three'),
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              return Row(
                children: [
                  for (var index = 0; index < images.length; index++)
                    ProductImageThumbnail(
                      key: ValueKey<String>(images[index].name!),
                      image: Text(images[index].name!),
                      isCover: index == 0,
                      onSelectCover: () => setState(() {
                        selectCoverImage(images, index);
                      }),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
    expectCover(tester, 'one', selected: true);
    expectCover(tester, 'two', selected: false);
    expectCover(tester, 'three', selected: false);
    await tester.tap(find.byKey(const ValueKey('two')));
    await tester.pump();
    expect(images.map((image) => image.name), ['two', 'one', 'three']);
    expectCover(tester, 'two', selected: true);
    expectCover(tester, 'one', selected: false);
    expectCover(tester, 'three', selected: false);
    expect(find.text('Cover'), findsOneWidget);

    // A second click exercises the callbacks rebuilt after reordering.
    await tester.tap(find.byKey(const ValueKey('three')));
    await tester.pump();
    expect(images.map((image) => image.name), ['three', 'two', 'one']);
    expectCover(tester, 'three', selected: true);
    expectCover(tester, 'two', selected: false);
    expectCover(tester, 'one', selected: false);
    expect(find.text('Cover'), findsOneWidget);
  });

  testWidgets('disabled thumbnail cannot change cover during upload', (
    tester,
  ) async {
    final images = [ImageDraft(name: 'one'), ImageDraft(name: 'two')];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Row(
            children: [
              for (var index = 0; index < images.length; index++)
                ProductImageThumbnail(
                  key: ValueKey<String>(images[index].name!),
                  image: Text(images[index].name!),
                  isCover: index == 0,
                  onSelectCover: null,
                ),
            ],
          ),
        ),
      ),
    );
    expectCover(tester, 'one', selected: true);
    expectCover(tester, 'two', selected: false);
    for (final inkWell in tester.widgetList<InkWell>(find.byType(InkWell))) {
      expect(inkWell.onTap, isNull);
    }
    await tester.tap(find.byKey(const ValueKey('two')));
    await tester.pump();
    expect(images.map((image) => image.name), ['one', 'two']);
    expectCover(tester, 'one', selected: true);
    expectCover(tester, 'two', selected: false);
    expect(find.text('Cover'), findsOneWidget);
  });
}
