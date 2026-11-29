import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:fastphoto/data/thumbnail_cache.dart';
import 'package:fastphoto/gallery/gallery_controller.dart';
import 'package:fastphoto/gallery/gallery_interaction_controller.dart';
import 'package:fastphoto/l10n/localization.dart';
import 'package:fastphoto/models/app_settings.dart';
import 'package:fastphoto/models/media_models.dart';
import 'package:fastphoto/organizer/album_sort_control.dart';
import 'package:fastphoto/organizer/album_tray_layout.dart';
import 'package:fastphoto/shared/interaction_tuning.dart';
import 'package:fastphoto/shared/photo_image.dart';

class AlbumTray extends StatelessWidget {
  const AlbumTray({
    super.key,
    required this.gallery,
    required this.interaction,
    required this.settings,
    required this.cache,
    required this.scrollController,
    required this.gridKey,
    required this.panelKey,
    required this.rootSize,
    required this.onTransfer,
    required this.onNewAlbum,
    required this.onOpenTargets,
    required this.onSortChanged,
  });

  final GalleryController gallery;
  final GalleryInteractionController interaction;
  final AppSettings settings;
  final ThumbnailCache cache;
  final ScrollController scrollController;
  final GlobalKey gridKey, panelKey;
  final Size rootSize;
  final void Function(Album album) onTransfer;
  final VoidCallback onNewAlbum, onOpenTargets;
  final ValueChanged<AlbumSort> onSortChanged;

  @override
  Widget build(BuildContext context) {
    final side =
        settings.edge == TrayEdge.left || settings.edge == TrayEdge.right;
    final alignment = switch (settings.edge) {
      TrayEdge.bottom => Alignment.bottomCenter,
      TrayEdge.top => Alignment.topCenter,
      TrayEdge.left => Alignment.centerLeft,
      TrayEdge.right => Alignment.centerRight,
    };
    final offset = switch (settings.edge) {
      TrayEdge.bottom => const Offset(0, 1),
      TrayEdge.top => const Offset(0, -1),
      TrayEdge.left => const Offset(-1, 0),
      TrayEdge.right => const Offset(1, 0),
    };
    return ValueListenableBuilder<bool>(
      valueListenable: interaction.expandedTray,
      builder: (context, expanded, _) => Align(
        alignment: alignment,
        child: TweenAnimationBuilder<Offset>(
          tween: Tween(begin: offset, end: Offset.zero),
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          builder: (context, value, child) =>
              FractionalTranslation(translation: value, child: child),
          child: Material(
            key: panelKey,
            elevation: 16,
            shadowColor: Colors.black54,
            surfaceTintColor: Colors.transparent,
            color: Theme.of(context).colorScheme.surfaceContainer,
            borderRadius: BorderRadius.circular(28),
            clipBehavior: Clip.antiAlias,
            child: AnimatedContainer(
              key: const ValueKey('album-tray'),
              duration: InteractionTuning.tray,
              curve: Curves.easeOutCubic,
              width: side
                  ? rootSize.width * (expanded ? .96 : .84)
                  : rootSize.width,
              height: side
                  ? rootSize.height
                  : math.max(230, rootSize.height * (expanded ? .88 : .54)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(context),
                  _buildHint(context),
                  if (!interaction.isDragging)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                      child: AlbumSortControl(
                        value: settings.albumSort,
                        onChanged: onSortChanged,
                      ),
                    ),
                  Expanded(child: _buildGrid(context)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 14, 8, 0),
    child: Row(
      children: [
        Expanded(
          child: Text(
            interaction.isDragging
                ? context.l10n.releaseToAdd
                : (interaction.isBrowsingAlbums
                      ? context.l10n.browseAlbums
                      : context.l10n.addToAlbum),
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
        ),
        if (!interaction.isDragging && !interaction.isBrowsingAlbums)
          IconButton(
            tooltip: context.l10n.targetAlbumsAndSort,
            icon: const Icon(Icons.filter_list),
            onPressed: onOpenTargets,
          ),
        if (!interaction.isDragging)
          IconButton(
            tooltip: context.l10n.newAlbum,
            icon: const Icon(Icons.create_new_folder_outlined),
            onPressed: onNewAlbum,
          ),
        if (!interaction.isDragging)
          IconButton(
            tooltip: context.l10n.closeAlbums,
            icon: const Icon(Icons.close),
            onPressed: interaction.closeTray,
          ),
      ],
    ),
  );

  Widget _buildHint(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 4, 20, 13),
    child: Text(
      interaction.isDragging
          ? context.l10n.dragScrollHint
          : interaction.isBrowsingAlbums
          ? context.l10n.browseDragHint
          : (settings.copy
                ? context.l10n.selectedCopyHint(gallery.selection.length)
                : context.l10n.selectedMoveHint(gallery.selection.length)),
      style: Theme.of(context).textTheme.bodySmall,
    ),
  );

  Widget _buildGrid(BuildContext context) {
    final albums = interaction.trayAlbums;
    if (albums.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(context.l10n.noTargets),
            const SizedBox(height: 10),
            if (!interaction.isDragging)
              TextButton(
                onPressed: onOpenTargets,
                child: Text(context.l10n.adjustTargets),
              ),
            if (!interaction.isDragging)
              FilledButton.tonal(
                onPressed: onNewAlbum,
                child: Text(context.l10n.newAlbum),
              )
            else
              Text(context.l10n.newAlbumAfterRelease),
          ],
        ),
      );
    }
    return ClipRect(
      child: GridView.builder(
        key: gridKey,
        controller: scrollController,
        padding: AlbumTrayLayout.padding,
        gridDelegate: AlbumTrayLayout(columns: settings.albumColumns)
            .gridDelegate,
        itemCount: albums.length,
        itemBuilder: (context, i) => ValueListenableBuilder<bool>(
          valueListenable: interaction.hoverState.watch(albums[i].key),
          builder: (_, hovered, _) => _AlbumTile(
            album: albums[i],
            hovered: hovered,
            cache: cache,
            onTap: interaction.isDragging
                ? null
                : () => _selectAlbum(albums[i]),
          ),
        ),
      ),
    );
  }

  void _selectAlbum(Album album) {
    if (!interaction.isBrowsingAlbums && gallery.selection.isNotEmpty) {
      onTransfer(album);
    } else {
      gallery.browseAlbum(album);
      interaction.closeTray();
    }
  }
}

class _AlbumTile extends StatelessWidget {
  const _AlbumTile({
    required this.album,
    required this.hovered,
    required this.cache,
    required this.onTap,
  });

  final Album album;
  final bool hovered;
  final ThumbnailCache cache;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: context.l10n.albumSemantics(
        album.displayName(context.l10n),
        album.count,
      ),
      child: InkWell(
        key: ValueKey('album-${album.key}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 100),
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: hovered
                ? colors.primary.withValues(alpha: .14)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: hovered ? colors.primary : Colors.transparent,
              width: 2,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (album.cover != null)
                        PhotoImage(photo: album.cover!, cache: cache)
                      else
                        ColoredBox(
                          color: colors.surfaceContainerHighest,
                          child: Icon(
                            Icons.folder_outlined,
                            color: colors.onSurfaceVariant,
                            size: 30,
                          ),
                        ),
                      if (hovered)
                        ColoredBox(
                          color: colors.primary.withValues(alpha: .45),
                          child: const Center(
                            child: Icon(
                              Icons.add_photo_alternate_outlined,
                              color: Colors.white,
                              size: 32,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                album.displayName(context.l10n),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '${context.l10n.photoCount(album.count)}${album.volume != 'external_primary' ? ' · SD' : ''}',
                maxLines: 1,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(fontSize: 10),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
