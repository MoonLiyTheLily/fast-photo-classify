import 'dart:async';

import 'package:fastphoto/gallery/gallery_controller.dart';
import 'package:fastphoto/models/media_error.dart';
import 'package:fastphoto/models/media_models.dart';
import 'package:fastphoto/models/transfer_result.dart';
import 'package:fastphoto/settings/settings_controller.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_library.dart';

class DelayedLibrary extends FakeLibrary {
  DelayedLibrary() : super(photoCount: 3, albumCount: 0);

  bool delayReads = false;
  final reads = <Completer<LibrarySnapshot>>[];
  int loadCount = 0;
  Completer<TransferResult>? transferResult;

  LibrarySnapshot get currentSnapshot =>
      LibrarySnapshot(photos: List.of(photos), permission: permission);

  @override
  Future<LibrarySnapshot> load() {
    loadCount++;
    if (!delayReads) return Future.value(currentSnapshot);
    final read = Completer<LibrarySnapshot>();
    reads.add(read);
    return read.future;
  }

  @override
  Future<TransferResult> transfer(List<String> ids, Album album, bool copy) =>
      transferResult?.future ?? super.transfer(ids, album, copy);
}

Future<void> flushEvents() => Future<void>.delayed(Duration.zero);

void main() {
  late DelayedLibrary library;
  late GalleryController gallery;
  late SettingsController settingsController;

  setUp(() async {
    library = DelayedLibrary();
    settingsController = SettingsController(library, initial: library.settings);
    gallery = GalleryController(
      library: library,
      settingsController: settingsController,
      onNotice: (_) {},
    );
    await gallery.requestReload();
  });

  tearDown(() async {
    gallery.dispose();
    settingsController.dispose();
    await library.controller.close();
  });

  for (final interaction in [
    GalleryInteraction.sweeping,
    GalleryInteraction.dragging,
  ]) {
    test(
      '${interaction.name} defers a stale query and coalesces events',
      () async {
        gallery.selection.add('p0');
        library.delayReads = true;
        final inFlight = gallery.requestReload();
        gallery.setInteraction(interaction);
        library.photos.removeAt(0);
        for (var event = 0; event < 10; event++) {
          library.controller.add(null);
        }
        await flushEvents();
        library.reads.single.complete(library.currentSnapshot);
        await inFlight;
        expect(gallery.snapshot.photos, hasLength(3));
        expect(gallery.selection, contains('p0'));
        expect(library.reads, hasLength(1));

        gallery.setInteraction(GalleryInteraction.idle);
        library.reads.last.complete(library.currentSnapshot);
        await flushEvents();
        expect(gallery.snapshot.photos, hasLength(2));
        expect(gallery.selection, isEmpty);
        expect(library.reads, hasLength(2));
      },
    );
  }

  test(
    'transfer removes only completed photos and refreshes afterward',
    () async {
      const album = Album(path: 'Pictures/整理/');
      gallery.selection.addAll(['p0', 'p1', 'p2']);
      library.transferResult = Completer<TransferResult>();
      final transfer = gallery.transferSelectionTo(album);
      expect(gallery.isTransferring, true);
      library.controller.add(null);
      await flushEvents();
      expect(library.loadCount, 1);

      library.transferResult!.complete(
        const TransferResult(
          successfulIds: ['p0'],
          skippedIds: ['p1'],
          failures: [
            TransferFailure(
              photoId: 'p2',
              reason: MediaError(MediaErrorCode.moveFailed),
            ),
          ],
          cancelled: true,
        ),
      );
      final result = await transfer;
      expect(result!.cancelled, true);
      expect(gallery.selection.toSet(), {'p2'});
      expect(gallery.isTransferring, false);
      expect(library.loadCount, 2);
      expect(gallery.settings.recentTargets, contains(album.key));
    },
  );

  test(
    'transfer errors release the refresh hold and preserve selection',
    () async {
      gallery.selection.add('p0');
      library.transferResult = Completer<TransferResult>();
      final transfer = gallery.transferSelectionTo(
        const Album(path: 'Pictures/整理/'),
      );
      final failure = expectLater(transfer, throwsA(isA<PlatformException>()));
      library.transferResult!.completeError(
        PlatformException(code: 'write_failed'),
      );
      await failure;
      expect(gallery.isTransferring, false);
      expect(gallery.selection, contains('p0'));
      expect(library.loadCount, 2);
    },
  );
}
