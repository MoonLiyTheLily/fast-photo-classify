import 'package:flutter/material.dart';
import 'package:fastphoto/data/thumbnail_cache.dart';
import 'package:fastphoto/gallery/gallery_controller.dart';
import 'package:fastphoto/gallery/gallery_interaction_controller.dart';
import 'package:fastphoto/gallery/gallery_layout.dart';
import 'package:fastphoto/gallery/gallery_viewport.dart';
import 'package:fastphoto/gallery/photo_tile.dart';
import 'package:fastphoto/l10n/localization.dart';
import 'package:fastphoto/models/app_settings.dart';
import 'package:fastphoto/models/media_models.dart';

Widget buildGalleryContent(
  BuildContext context, {
  required GalleryController gallery,
  required GalleryInteractionController interaction,
  required ThumbnailCache cache,
  required double width,
  required GlobalKey rowsKey,
  required GalleryLayout Function() resolveLayout,
  required ValueChanged<Photo> onToggle,
  required ValueChanged<int> onPreview,
  required VoidCallback onRequestPermission,
  required VoidCallback onOpenSystemSettings,
}) {
  if (gallery.isLoading) {
    return const SliverFillRemaining(
      hasScrollBody: false,
      child: Center(child: CircularProgressIndicator()),
    );
  }
  if (gallery.loadError != null) {
    return SliverFillRemaining(
      hasScrollBody: false,
      child: GalleryEmptyState(
        icon: Icons.cloud_off_outlined,
        title: context.l10n.photosLoadIncomplete,
        subtitle: localizedMessage(context.l10n, gallery.loadError!),
        button: context.l10n.retry,
        action: gallery.requestReload,
      ),
    );
  }
  if (!gallery.snapshot.accessible) {
    return SliverFillRemaining(
      hasScrollBody: false,
      child: GalleryEmptyState(
        icon: Icons.photo_library_outlined,
        title: context.l10n.permissionWelcome,
        subtitle: context.l10n.permissionDescription,
        button: context.l10n.allowPhotoAccess,
        action: onRequestPermission,
        secondary: TextButton(
          onPressed: onOpenSystemSettings,
          child: Text(context.l10n.grantInSettings),
        ),
      ),
    );
  }
  if (gallery.visiblePhotos.isEmpty) {
    return SliverFillRemaining(
      hasScrollBody: false,
      child: GalleryEmptyState(
        icon: Icons.check_circle_outline,
        title: gallery.filter == PhotoFilter.unorganized
            ? context.l10n.allOrganized
            : context.l10n.noPhotos,
        subtitle: gallery.snapshot.photos.isEmpty
            ? context.l10n.noPhotosHint
            : context.l10n.filterEmptyHint,
        button: context.l10n.refreshPhotos,
        action: gallery.requestReload,
      ),
    );
  }

  final geometry = resolveLayout();
  return SliverPadding(
    padding: const EdgeInsets.fromLTRB(
      GalleryViewport.horizontalPadding,
      0,
      GalleryViewport.horizontalPadding,
      16,
    ),
    sliver: SliverList.builder(
      key: rowsKey,
      addRepaintBoundaries: false,
      itemCount: geometry.rows.length,
      itemBuilder: (context, rowIndex) {
        final row = geometry.rows[rowIndex];
        if (row.header) {
          return _DateHeader(
            row: row,
            gallery: gallery,
            interaction: interaction,
          );
        }
        return SizedBox(
          height: row.height,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = row.start; i < row.end; i++) ...[
                if (i != row.start) const SizedBox(width: GalleryLayout.gap),
                SizedBox(
                  width: geometry.cell,
                  height: geometry.cell,
                  child: ValueListenableBuilder<bool>(
                    valueListenable: gallery.selection.watch(
                      gallery.visiblePhotos[i].id,
                    ),
                    builder: (_, checked, _) => PhotoTile(
                      key: ValueKey('photo-${gallery.visiblePhotos[i].id}'),
                      photo: gallery.visiblePhotos[i],
                      cache: cache,
                      selected: checked,
                      selecting: interaction.isSelecting,
                      organized: gallery.organizedIds.contains(
                        gallery.visiblePhotos[i].id,
                      ),
                      onToggle: () => onToggle(gallery.visiblePhotos[i]),
                      onPreview: () => onPreview(i),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    ),
  );
}

class _DateHeader extends StatelessWidget {
  const _DateHeader({
    required this.row,
    required this.gallery,
    required this.interaction,
  });

  final GalleryRow row;
  final GalleryController gallery;
  final GalleryInteractionController interaction;

  @override
  Widget build(BuildContext context) {
    final date = row.date!;
    return SizedBox(
      height: row.height,
      child: Row(
        children: [
          Text(
            photoDate(context, date, hideCurrentYear: true),
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
          ),
          const SizedBox(width: 8),
          Text(
            photoWeekday(context, date),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const Spacer(),
          TextButton(
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 36),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            onPressed: () {
              interaction.beginSelection();
              final ids = gallery.visiblePhotos
                  .sublist(row.start, row.end)
                  .map((p) => p.id);
              if (ids.every(gallery.selection.contains)) {
                gallery.selection.removeAll(ids);
              } else {
                gallery.selection.addAll(ids);
              }
            },
            child: Text(
              context.l10n.photoCount(row.end - row.start),
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class GalleryEmptyState extends StatelessWidget {
  const GalleryEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.button,
    required this.action,
    this.secondary,
  });

  final IconData icon;
  final String title, subtitle, button;
  final VoidCallback action;
  final Widget? secondary;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(30),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Icon(
              icon,
              size: 34,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 10),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: Text(
              subtitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                height: 1.5,
              ),
            ),
          ),
          const SizedBox(height: 24),
          FilledButton(onPressed: action, child: Text(button)),
          ?secondary,
        ],
      ),
    ),
  );
}
