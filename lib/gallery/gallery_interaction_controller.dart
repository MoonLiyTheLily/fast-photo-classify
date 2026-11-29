import 'dart:async';

import 'package:flutter/material.dart';
import 'package:fastphoto/gallery/gallery_controller.dart';
import 'package:fastphoto/gallery/gallery_layout.dart';
import 'package:fastphoto/gallery/gallery_viewport.dart';
import 'package:fastphoto/gallery/selection_state.dart';
import 'package:fastphoto/models/media_models.dart';
import 'package:fastphoto/shared/interaction_tuning.dart';

class GalleryInteractionController extends ChangeNotifier {
  GalleryInteractionController({
    required this.gallery,
    required this.photoScroll,
    required this.albumScroll,
    required this.photoIndexAt,
    required this.albumAt,
    required this.viewport,
    required this.photoLayout,
    required this.trayPanelBounds,
    required this.trayGridBounds,
    required this.onTransfer,
  });

  final GalleryController gallery;
  final ScrollController photoScroll, albumScroll;
  final int? Function(Offset position) photoIndexAt;
  final Album? Function(Offset position) albumAt;
  final GalleryViewport? Function() viewport;
  final GalleryLayout? Function() photoLayout;
  final Rect? Function() trayPanelBounds;
  final Rect? Function() trayGridBounds;
  final void Function(Album album) onTransfer;

  final hoverState = PhotoSelection();
  final dragPosition = ValueNotifier<Offset>(Offset.zero);
  final expandedTray = ValueNotifier<bool>(false);
  bool isBrowsingAlbums = false;
  bool isSelecting = false;
  bool isTrayOpen = false;
  SweepSelection? sweepSelection;
  Offset gesturePosition = Offset.zero;
  List<Photo> dragPhotos = [];
  List<Offset> dragOrigins = [];
  Timer? edgeTimer;
  bool _disposed = false;

  bool get isDragging => gallery.interaction == GalleryInteraction.dragging;
  bool get isSweeping => gallery.interaction == GalleryInteraction.sweeping;
  List<Album> get trayAlbums =>
      isBrowsingAlbums ? gallery.browseAlbums : gallery.destinationAlbums;

  void openTray({bool browse = false}) {
    isBrowsingAlbums = browse;
    isTrayOpen = true;
    notifyListeners();
  }

  void closeTray() {
    isTrayOpen = false;
    notifyListeners();
  }

  void beginSelection() {
    if (isSelecting) return;
    isSelecting = true;
    notifyListeners();
  }

  void clearSelection() {
    gallery.selection.clear();
    isSelecting = false;
    isTrayOpen = false;
    notifyListeners();
  }

  void start(int id, Offset position) {
    final index = photoIndexAt(position);
    if (index == null || gallery.isTransferring || isTrayOpen) return;
    InteractionTuning.pickedUp();
    gesturePosition = position;
    dragPosition.value = position;
    expandedTray.value = false;
    isSelecting = true;
    if (gallery.selection.contains(gallery.visiblePhotos[index].id)) {
      gallery.setInteraction(GalleryInteraction.dragging);
      isBrowsingAlbums = false;
      isTrayOpen = true;
      dragPhotos = [
        gallery.visiblePhotos[index],
        ...gallery.selection
            .where((id) => id != gallery.visiblePhotos[index].id)
            .take(2)
            .map((id) => gallery.photosById[id]!),
      ];
      final visibleViewport = viewport();
      final layout = photoLayout();
      dragOrigins = dragPhotos.map((photo) {
        final photoIndex = gallery.visibleIndices[photo.id] ?? -1;
        if (photoIndex < 0 || visibleViewport == null || layout == null) {
          return Offset.zero;
        }
        final center = visibleViewport.toGlobal(layout.centerOf(photoIndex));
        return visibleViewport.visibleBounds.contains(center)
            ? center - (position + const Offset(-4, -78))
            : Offset.zero;
      }).toList();
    } else {
      gallery.setInteraction(GalleryInteraction.sweeping);
      sweepSelection = SweepSelection(
        gallery.visiblePhotos,
        gallery.selection,
        index,
      );
    }
    notifyListeners();
    edgeTimer?.cancel();
    edgeTimer = Timer.periodic(
      const Duration(milliseconds: 25),
      (_) => _scrollAtEdge(),
    );
  }

  void update(Offset position) {
    gesturePosition = position;
    if (isDragging) {
      dragPosition.value = position;
      _setHoveredAlbum(albumAt(gesturePosition)?.key);
      if (!expandedTray.value &&
          (trayPanelBounds()?.contains(position) ?? false)) {
        expandedTray.value = true;
      }
    }
    if (isSweeping) _updateSweepSelection();
  }

  void _updateSweepSelection() {
    final index = photoIndexAt(gesturePosition);
    if (index == null) return;
    sweepSelection?.move(index);
  }

  void _setHoveredAlbum(String? key) {
    if (key == hoveredAlbum) return;
    if (hoveredAlbum != null) hoverState.remove(hoveredAlbum);
    hoveredAlbum = key;
    if (key != null) {
      hoverState.add(key);
      InteractionTuning.targetChanged();
    }
  }

  String? hoveredAlbum;

  void onAlbumScrolled() {
    if (!isDragging) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_disposed && isDragging) {
        _setHoveredAlbum(albumAt(gesturePosition)?.key);
      }
    });
  }

  void _scrollAtEdge() {
    if (_disposed || (!isDragging && !isSweeping)) return;
    if (isDragging) _setHoveredAlbum(albumAt(gesturePosition)?.key);
    final activeScroll = isDragging ? albumScroll : photoScroll;
    final activeRect = isDragging
        ? trayGridBounds()
        : viewport()?.visibleBounds;
    if (activeRect == null ||
        !activeScroll.hasClients ||
        gesturePosition.dx < activeRect.left ||
        gesturePosition.dx > activeRect.right ||
        gesturePosition.dy < activeRect.top - 22 ||
        gesturePosition.dy > activeRect.bottom + 22) {
      return;
    }
    const zone = 52.0;
    var delta = 0.0;
    if (gesturePosition.dy < activeRect.top + zone) {
      delta =
          -14 *
          ((activeRect.top + zone - gesturePosition.dy) / zone).clamp(0, 1);
    }
    if (gesturePosition.dy > activeRect.bottom - zone) {
      delta =
          14 *
          ((gesturePosition.dy - activeRect.bottom + zone) / zone).clamp(0, 1);
    }
    if (delta == 0) return;
    final next = (activeScroll.offset + delta).clamp(
      0.0,
      activeScroll.position.maxScrollExtent,
    );
    if (next == activeScroll.offset) return;
    activeScroll.jumpTo(next);
    if (isSweeping) _updateSweepSelection();
  }

  void finish(bool cancelled) {
    edgeTimer?.cancel();
    final wasDragging = isDragging;
    final target = wasDragging && !cancelled ? albumAt(gesturePosition) : null;
    _setHoveredAlbum(null);
    expandedTray.value = false;
    sweepSelection = null;
    if (wasDragging) isTrayOpen = false;
    notifyListeners();
    if (target != null) onTransfer(target);
    gallery.setInteraction(GalleryInteraction.idle);
  }

  @override
  void dispose() {
    _disposed = true;
    edgeTimer?.cancel();
    hoverState.dispose();
    dragPosition.dispose();
    expandedTray.dispose();
    super.dispose();
  }
}
