import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:fastphoto/l10n/localization.dart';
import 'package:flutter/rendering.dart' show RenderSliver, ScrollCacheExtent;

import 'package:fastphoto/gallery/gallery_gesture.dart';
import 'package:fastphoto/gallery/gallery_layout.dart';
import 'package:fastphoto/gallery/gallery_viewport.dart';
import 'package:fastphoto/data/media_library.dart';
import 'package:fastphoto/data/thumbnail_cache.dart';
import 'package:fastphoto/models/media_models.dart';
import 'package:fastphoto/models/app_settings.dart';
import 'package:fastphoto/preview/photo_preview.dart';
import 'package:fastphoto/preview/photo_preview_route.dart';
import 'package:fastphoto/gallery/photo_stack.dart';
import 'package:fastphoto/settings/settings_sheet.dart';
import 'package:fastphoto/organizer/organizer_sheet.dart';
import 'package:fastphoto/shared/interaction_tuning.dart';

import 'package:fastphoto/gallery/gallery_controller.dart';
import 'package:fastphoto/organizer/album_tray_layout.dart';
import 'package:fastphoto/settings/settings_controller.dart';
import 'package:fastphoto/gallery/gallery_interaction_controller.dart';
import 'package:fastphoto/gallery/album_tray.dart';
import 'package:fastphoto/gallery/gallery_header.dart';
import 'package:fastphoto/gallery/gallery_controls.dart';
import 'package:fastphoto/gallery/gallery_dialogs.dart';
import 'package:fastphoto/gallery/gallery_content.dart';
import 'package:fastphoto/models/media_error.dart';

class GalleryPage extends StatefulWidget {
  const GalleryPage({
    super.key,
    required this.library,
    required this.settingsController,
    this.startupError,
  });
  final MediaLibrary library;
  final SettingsController settingsController;
  final MediaError? startupError;
  @override
  State<GalleryPage> createState() => _GalleryPageState();
}

class _GalleryPageState extends State<GalleryPage> with WidgetsBindingObserver {
  late final ThumbnailCache cache = ThumbnailCache(widget.library);
  final photoScroll = ScrollController();
  final albumScroll = ScrollController();
  final gridKey = GlobalKey();
  final photoRowsKey = GlobalKey();
  final filtersKey = GlobalKey();
  final trayGridKey = GlobalKey();
  final trayPanelKey = GlobalKey();
  final rootKey = GlobalKey();
  late final gallery = GalleryController(
    library: widget.library,
    settingsController: widget.settingsController,
    onNotice: _showError,
  );
  late final interaction = GalleryInteractionController(
    gallery: gallery,
    photoScroll: photoScroll,
    albumScroll: albumScroll,
    photoIndexAt: _photoIndexAt,
    albumAt: _albumAtPosition,
    viewport: () => _galleryViewport,
    photoLayout: () => photoLayout,
    trayPanelBounds: () => _globalBoundsOf(trayPanelKey),
    trayGridBounds: () => _globalBoundsOf(trayGridKey),
    onTransfer: _transferSelection,
  );
  bool get isSelecting => interaction.isSelecting;
  bool get isTrayOpen => interaction.isTrayOpen;
  bool get isDragging => interaction.isDragging;
  bool get isSweeping => interaction.isSweeping;
  bool get isTransferring => gallery.isTransferring;
  List<Album> get trayAlbums => interaction.trayAlbums;
  ValueNotifier<Offset> get dragPosition => interaction.dragPosition;
  ValueNotifier<bool> get expandedTray => interaction.expandedTray;
  List<Photo> get dragPhotos => interaction.dragPhotos;
  List<Offset> get dragOrigins => interaction.dragOrigins;
  AlbumTrayLayout get albumTrayLayout =>
      AlbumTrayLayout(columns: settings.albumColumns);
  GalleryLayout? photoLayout;
  int pinchColumns = 3;
  AppSettings get settings => widget.settingsController.value;
  void _openAlbumTray({bool browse = false}) =>
      interaction.openTray(browse: browse);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    gallery.addListener(_onGalleryChanged);
    interaction.addListener(_onInteractionChanged);
    albumScroll.addListener(interaction.onAlbumScrolled);
    gallery.initialize();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !settings.tutorialSeen) _showTutorial();
    });
    if (widget.startupError != null) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _showError(widget.startupError!),
      );
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) gallery.requestReload();
    if (state == AppLifecycleState.inactive && (isDragging || isSweeping)) {
      interaction.finish(true);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    gallery.removeListener(_onGalleryChanged);
    interaction.dispose();
    gallery.dispose();
    photoScroll.dispose();
    albumScroll.dispose();
    super.dispose();
  }

  void _showError(MediaError error) =>
      _showMessage(localizedMessage(context.l10n, error));

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  void _onGalleryChanged() {
    if (!mounted) return;
    setState(() => photoLayout = null);
  }

  void _onInteractionChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _openOrganizer([OrganizerTab tab = OrganizerTab.source]) async {
    if (isTransferring || isDragging || isSweeping) return;
    final draft = await showModalBottomSheet<AppSettings>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: BoxConstraints.tightFor(
        width: MediaQuery.sizeOf(context).width,
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: FractionallySizedBox(
          heightFactor: .94,
          child: OrganizerSheet(
            settings: settings,
            albums: gallery.albums,
            cache: cache,
            initialTab: tab,
          ),
        ),
      ),
    );
    if (draft == null || !mounted) return;
    interaction.clearSelection();
    try {
      await gallery.applyOrganizerSettings(draft);
    } catch (_) {
      _showError(const MediaError(MediaErrorCode.settingsSaveFailed));
    }
    if (photoScroll.hasClients) photoScroll.jumpTo(0);
  }

  Future<void> _requestPhotoPermission() async {
    try {
      await gallery.requestPermission();
    } catch (e) {
      _showError(describeGalleryError(e));
    }
  }

  Future<void> _showTutorial() =>
      showGalleryTutorial(context, widget.settingsController);

  Future<void> _updateSettings(
    AppSettings Function(AppSettings current) update,
  ) async {
    try {
      await widget.settingsController.update(update);
    } catch (_) {
      _showError(const MediaError(MediaErrorCode.settingsSaveFailed));
    }
  }

  void _openSettings() => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => FractionallySizedBox(
      heightFactor: .92,
      child: SettingsSheet(
        controller: widget.settingsController,
        library: widget.library,
        onTutorial: () {
          Navigator.pop(context);
          _showTutorial();
        },
        onOrganize: () {
          Navigator.pop(context);
          _openOrganizer();
        },
      ),
    ),
  );
  Future<void> _createAlbum() async {
    final name = await promptForAlbumName(context);
    if (name == null || !mounted) return;
    try {
      await gallery.createAlbum(name);
      if (!mounted) return;
      _showMessage(context.l10n.albumCreated(name));
    } catch (e) {
      _showError(describeGalleryError(e));
    }
  }

  void _togglePhotoSelection(Photo photo) {
    interaction.beginSelection();
    if (!gallery.selection.remove(photo.id)) {
      gallery.selection.add(photo.id);
    }
    if (gallery.isPreviewOpen) {
      // Selection can reveal a bottom toolbar and shrink the grid viewport.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && gallery.isPreviewOpen) {
          _positionPreviewReturnTarget(photo);
        }
      });
    }
  }

  void _clearSelection() => interaction.clearSelection();
  Future<void> _openPreview(int index) async {
    if (isTransferring || isDragging || isSweeping || gallery.isPreviewOpen) {
      return;
    }
    final route = PhotoPreviewRoute(
      reduceMotion: MediaQuery.disableAnimationsOf(context),
      builder: (_) => PhotoPreview(
        photos: List.of(gallery.visiblePhotos),
        initialIndex: index,
        cache: cache,
        library: widget.library,
        settings: settings,
        selected: gallery.selection,
        onToggle: _togglePhotoSelection,
        onPhotoChanged: _positionPreviewReturnTarget,
      ),
    );
    gallery.setPreviewOpen(true);
    try {
      await Navigator.of(context).push(route);
      // pop() completes when the return starts. Keep the grid stable until
      // the Hero has actually landed and the route overlay is removed.
      await route.completed;
    } finally {
      gallery.setPreviewOpen(false);
      if (mounted) setState(() {});
    }
  }

  void _positionPreviewReturnTarget(Photo photo) {
    final index = gallery.visibleIndices[photo.id];
    final layout = photoLayout;
    if (index == null || layout == null || !photoScroll.hasClients) return;
    final viewport = _galleryViewport;
    if (viewport == null) return;
    final position = photoScroll.position;
    photoScroll.jumpTo(
      viewport
          .offsetToReveal(photoTop: layout.topOf(index), photoSize: layout.cell)
          .clamp(position.minScrollExtent, position.maxScrollExtent),
    );
  }

  GalleryViewport? get _galleryViewport {
    final bounds = _globalBoundsOf(gridKey);
    final filters = _globalBoundsOf(filtersKey);
    final rows = photoRowsKey.currentContext?.findRenderObject();
    if (bounds == null ||
        filters == null ||
        rows is! RenderSliver ||
        !photoScroll.hasClients ||
        rows.geometry == null) {
      return null;
    }
    return GalleryViewport(
      scrollBounds: bounds,
      filtersBottom: filters.bottom,
      contentStart: rows.constraints.precedingScrollExtent,
      scrollOffset: photoScroll.offset,
    );
  }

  Rect? _globalBoundsOf(GlobalKey key) {
    final object = key.currentContext?.findRenderObject();
    return object is RenderBox && object.hasSize
        ? object.localToGlobal(Offset.zero) & object.size
        : null;
  }

  int? _photoIndexAt(Offset position) {
    final viewport = _galleryViewport;
    if (viewport == null || !viewport.visibleBounds.contains(position)) {
      return null;
    }
    return photoLayout?.indexAt(viewport.toContent(position));
  }

  Album? _albumAtPosition(Offset position) {
    final viewport = _globalBoundsOf(trayGridKey);
    if (viewport == null || !viewport.contains(position)) return null;
    if (!albumScroll.hasClients) return null;
    final index = albumTrayLayout.indexAt(
      position: position - viewport.topLeft,
      viewportSize: viewport.size,
      scrollOffset: albumScroll.offset,
      albumCount: trayAlbums.length,
    );
    return index == null ? null : trayAlbums[index];
  }

  void _resizePhotoGrid(double scale) {
    if (isTransferring || isDragging || isTrayOpen) return;
    if (scale == 1) {
      pinchColumns = settings.photoColumns;
      return;
    }
    final columns = (pinchColumns / scale).round().clamp(2, 6);
    if (columns == settings.photoColumns) return;
    final rect = _galleryViewport?.visibleBounds;
    final oldIndex = rect == null ? null : _photoIndexAt(rect.center);
    unawaited(
      _updateSettings((current) => current.copyWith(photoColumns: columns)),
    );
    setState(() => photoLayout = null);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          photoScroll.hasClients &&
          oldIndex != null &&
          photoLayout != null &&
          _galleryViewport != null) {
        photoScroll.jumpTo(
          _galleryViewport!
              .offsetToCenter(
                photoLayout!.topOf(oldIndex) + photoLayout!.cell / 2,
              )
              .clamp(0.0, photoScroll.position.maxScrollExtent),
        );
      }
    });
  }

  Future<void> _transferSelection(Album album) async {
    if (gallery.selection.isEmpty || isTransferring) return;
    final copy = settings.copy;
    interaction.closeTray();
    try {
      final result = await gallery.transferSelectionTo(album);
      if (!mounted || result == null) return;
      interaction.isSelecting = gallery.selection.isNotEmpty;
      setState(() {});
      if (result.successfulIds.isNotEmpty) InteractionTuning.completed();
      final parts = <String>[
        if (result.successfulIds.isNotEmpty)
          (copy
              ? context.l10n.copiedPhotos(
                  result.successfulIds.length,
                  album.displayName(context.l10n),
                )
              : context.l10n.movedPhotos(
                  result.successfulIds.length,
                  album.displayName(context.l10n),
                )),
        if (result.skippedIds.isNotEmpty)
          context.l10n.skippedPhotos(result.skippedIds.length),
        if (result.cancelled) context.l10n.transferCancelled,
        if (result.failures.isNotEmpty)
          context.l10n.failedPhotos(
            result.failures.length,
            localizedMessage(context.l10n, result.failures.first.reason),
          ),
      ];
      _showMessage(
        parts.isEmpty
            ? context.l10n.noPhotosChanged
            : parts.join(context.l10n.messageSeparator),
      );
    } catch (error) {
      _showError(describeGalleryError(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !isTrayOpen && !isSelecting && !isTransferring,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || isTransferring) return;
        if (isDragging || isSweeping) {
          interaction.finish(true);
        } else if (isTrayOpen) {
          interaction.closeTray();
        } else {
          _clearSelection();
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: Stack(
            key: rootKey,
            children: [
              ValueListenableBuilder<bool>(
                valueListenable: expandedTray,
                builder: (context, expanded, child) => ImageFiltered(
                  imageFilter: ImageFilter.blur(
                    sigmaX: InteractionTuning.backgroundBlur,
                    sigmaY: InteractionTuning.backgroundBlur,
                  ),
                  enabled: expanded && isDragging,
                  child: child,
                ),
                child: RepaintBoundary(
                  child: Column(
                    children: [
                      Expanded(child: _buildGalleryScrollView()),
                      if (isSelecting)
                        ValueListenableBuilder<int>(
                          valueListenable: gallery.selection.count,
                          builder: (_, _, _) => GallerySelectionBar(
                            interaction: interaction,
                            onClear: _clearSelection,
                            onOpenTray: _openAlbumTray,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (isTrayOpen) ...[
                Positioned.fill(
                  child: GestureDetector(
                    onTap: isDragging ? null : () => interaction.closeTray(),
                    child: ColoredBox(
                      color: Colors.black.withValues(alpha: .32),
                    ),
                  ),
                ),
                AlbumTray(
                  gallery: gallery,
                  interaction: interaction,
                  settings: settings,
                  cache: cache,
                  scrollController: albumScroll,
                  gridKey: trayGridKey,
                  panelKey: trayPanelKey,
                  rootSize:
                      _globalBoundsOf(rootKey)?.size ??
                      MediaQuery.sizeOf(context),
                  onTransfer: _transferSelection,
                  onNewAlbum: _createAlbum,
                  onOpenTargets: () => _openOrganizer(OrganizerTab.target),
                  onSortChanged: (value) => unawaited(
                    _updateSettings(
                      (current) => current.copyWith(albumSort: value),
                    ),
                  ),
                ),
              ],
              if (isDragging)
                ValueListenableBuilder<Offset>(
                  valueListenable: dragPosition,
                  builder: (_, position, child) => Positioned(
                    left:
                        position.dx -
                        (_globalBoundsOf(rootKey)?.left ?? 0) -
                        50,
                    top:
                        position.dy -
                        (_globalBoundsOf(rootKey)?.top ?? 0) -
                        130,
                    child: child!,
                  ),
                  child: IgnorePointer(
                    child: PhotoStack(
                      photos: dragPhotos,
                      origins: dragOrigins,
                      cache: cache,
                      count: gallery.selection.length,
                    ),
                  ),
                ),
              if (isTransferring)
                Positioned.fill(
                  child: GalleryTransferOverlay(
                    copy: settings.copy,
                    count: gallery.selection.length,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGalleryScrollView() => LayoutBuilder(
    builder: (context, constraints) => RawGestureDetector(
      gestures: {
        GalleryGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<GalleryGestureRecognizer>(
              GalleryGestureRecognizer.new,
              (instance) => instance
                ..canStart = ((position) =>
                    !isTransferring &&
                    !isTrayOpen &&
                    _photoIndexAt(position) != null)
                ..onHold = interaction.start
                ..onMove = interaction.update
                ..onEnd = interaction.finish
                ..onPinch = _resizePhotoGrid,
            ),
      },
      child: CustomScrollView(
        key: gridKey,
        controller: photoScroll,
        scrollCacheExtent: ScrollCacheExtent.pixels(450),
        slivers: [
          buildGalleryAppBar(
            context,
            gallery: gallery,
            onNewAlbum: _createAlbum,
            onOpenSettings: _openSettings,
          ),
          PinnedHeaderSliver(
            child: DecoratedBox(
              key: filtersKey,
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                border: Border(
                  bottom: BorderSide(
                    color: Theme.of(context).colorScheme.outlineVariant,
                  ),
                ),
              ),
              child: GalleryFilters(
                gallery: gallery,
                settings: settings,
                photoScroll: photoScroll,
                onOrganizer: _openOrganizer,
                onBrowseAlbums: () => _openAlbumTray(browse: true),
                onRequestPermission: _requestPhotoPermission,
              ),
            ),
          ),
          _buildPhotoSliver(
            constraints.maxWidth - 2 * GalleryViewport.horizontalPadding,
          ),
        ],
      ),
    ),
  );

  Widget _buildPhotoSliver(double width) => buildGalleryContent(
    context,
    gallery: gallery,
    interaction: interaction,
    cache: cache,
    width: width,
    rowsKey: photoRowsKey,
    resolveLayout: () => _resolvePhotoLayout(width),
    onToggle: _togglePhotoSelection,
    onPreview: _openPreview,
    onRequestPermission: _requestPhotoPermission,
    onOpenSystemSettings: _openSystemSettings,
  );

  GalleryLayout _resolvePhotoLayout(double width) {
    final current = photoLayout;
    if (current != null &&
        current.width == width &&
        current.columns == settings.photoColumns) {
      return current;
    }
    return photoLayout = GalleryLayout(
      gallery.visiblePhotos,
      settings.photoColumns,
      width,
      settings.groupByDate,
    );
  }

  Future<void> _openSystemSettings() async {
    try {
      await widget.library.openSettings();
    } catch (e) {
      _showError(describeGalleryError(e));
    }
  }
}
