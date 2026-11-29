import 'dart:async';
import 'dart:typed_data';

import 'package:fastphoto/gallery/photo_tile.dart';
import 'package:fastphoto/models/media_models.dart';
import 'package:fastphoto/preview/photo_preview.dart';
import 'package:fastphoto/shared/photo_hero.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_library.dart';
import 'gallery_test.dart' show startApp, photo;

Finder flight(String id) => find.byKey(ValueKey('photo-flight-$id'));
Finder previewHero() => find.descendant(
  of: find.byType(PhotoPreview),
  matching: find.byWidgetPredicate(
    (widget) => widget is PhotoHero && widget.enabled,
  ),
);

Future<void> decodeGridThumbnail(WidgetTester tester) async {
  final tile = tester.widget<PhotoTile>(photo(0));
  final bytes = tile.cache.peek(tile.photo.id, 360)!;
  await tester.runAsync(
    () => precacheImage(MemoryImage(bytes), tester.element(photo(0))),
  );
  await tester.pump();
}

class PreviewLibrary extends FakeLibrary {
  final fullImage = Completer<Uint8List?>();
  bool delayFullImage = false;
  int loads = 0;

  @override
  Future<LibrarySnapshot> load() {
    loads++;
    return super.load();
  }

  @override
  Future<Uint8List?> thumbnail(String id, int size) =>
      delayFullImage && size == 3200
      ? fullImage.future
      : super.thumbnail(id, size);
}

void main() {
  test('platform rotation is applied to the displayed aspect ratio', () {
    final rotated = Photo.fromMap({
      'id': 'rotated',
      'width': 4000,
      'height': 3000,
      'rotation': 270,
    });
    expect(rotated.displayAspectRatio, .75);
    expect(Photo.fromMap({'id': 'unknown'}).displayAspectRatio, isNull);
  });

  testWidgets('photo flies from its tile to preview and back', (tester) async {
    await startApp(tester, FakeLibrary());
    final tile = tester.getRect(photo(0));
    await tester.tap(photo(0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final opening = tester.getRect(flight('p0'));
    expect(opening.width, greaterThan(tile.width));
    expect(opening.width, lessThan(430));
    expect(flight('p1'), findsNothing);
    await tester.pumpAndSettle();
    final preview = tester.getRect(previewHero());
    expect(preview.width, 430);
    expect(preview.width / preview.height, closeTo(4 / 3, .001));

    await tester.tap(find.byType(BackButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.getRect(flight('p0')).width, lessThan(preview.width));
    await tester.pumpAndSettle();
    expect(tester.getRect(photo(0)), tile);
    expect(flight('p0'), findsNothing);
  });

  testWidgets('delayed full image keeps the cached thumbnail visible', (
    tester,
  ) async {
    final library = PreviewLibrary()..delayFullImage = true;
    await startApp(tester, library);
    await decodeGridThumbnail(tester);
    await tester.tap(photo(0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      find.descendant(of: flight('p0'), matching: find.byType(Image)),
      findsOneWidget,
    );
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: previewHero(),
        matching: find.byIcon(Icons.image_outlined),
      ),
      findsNothing,
    );
    library.fullImage.complete(await library.thumbnail('p0', 360));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
  });

  testWidgets('paging returns to the current offscreen photo', (tester) async {
    await startApp(tester, FakeLibrary());
    await tester.tap(photo(0));
    await tester.pumpAndSettle();
    tester.widget<PageView>(find.byType(PageView)).controller!.jumpToPage(40);
    await tester.pumpAndSettle();
    expect(find.text('41 / 90'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(flight('p40'), findsOneWidget);
    expect(flight('p0'), findsNothing);
    await tester.pumpAndSettle();
    expect(photo(40).hitTestable(), findsOneWidget);
  });

  testWidgets('media refresh waits until the reverse flight has landed', (
    tester,
  ) async {
    final library = PreviewLibrary();
    await startApp(tester, library);
    await tester.tap(photo(0));
    await tester.pumpAndSettle();
    final initialLoads = library.loads;
    library.controller.add(null);
    await tester.pump();
    await tester.tap(find.byType(BackButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(flight('p0'), findsOneWidget);
    expect(library.loads, initialLoads);
    await tester.pumpAndSettle();
    expect(library.loads, initialLoads + 1);
  });

  testWidgets('zoomed return fades; resetting zoom restores Hero', (
    tester,
  ) async {
    await startApp(tester, FakeLibrary());
    for (final resetZoom in [false, true]) {
      await tester.tap(photo(0));
      await tester.pumpAndSettle();
      Future<void> doubleTap() async {
        final center = tester.getCenter(find.byType(InteractiveViewer).first);
        await tester.tapAt(center);
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tapAt(center);
        await tester.pumpAndSettle();
      }

      await doubleTap();
      expect(previewHero(), findsNothing);
      if (resetZoom) await doubleTap();
      await tester.tap(find.byType(BackButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(flight('p0'), resetZoom ? findsOneWidget : findsNothing);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });
}
