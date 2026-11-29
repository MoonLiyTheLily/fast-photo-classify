import 'package:flutter/material.dart';
import 'package:fastphoto/app/app_name.dart';
import 'package:fastphoto/gallery/gallery_controller.dart';
import 'package:fastphoto/l10n/localization.dart';
import 'package:fastphoto/models/app_settings.dart';
import 'package:fastphoto/models/media_models.dart';
import 'package:fastphoto/organizer/organizer_sheet.dart';

SliverAppBar buildGalleryAppBar(
  BuildContext context, {
  required GalleryController gallery,
  required VoidCallback onNewAlbum,
  required VoidCallback onOpenSettings,
}) => SliverAppBar(
  primary: false,
  floating: true,
  snap: true,
  automaticallyImplyLeading: false,
  centerTitle: false,
  titleSpacing: 16,
  elevation: 0,
  scrolledUnderElevation: 0,
  backgroundColor: Theme.of(context).scaffoldBackgroundColor,
  title: Text(
    appDisplayName(context),
    style: Theme.of(context).textTheme.headlineMedium,
  ),
  actionsPadding: const EdgeInsets.only(right: 8),
  actions: [
    IconButton(
      tooltip: context.l10n.refreshPhotos,
      onPressed: gallery.isTransferring || gallery.isRefreshing
          ? null
          : gallery.refreshFromStorage,
      icon: gallery.isRefreshing
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.refresh, size: 22),
    ),
    IconButton(
      tooltip: context.l10n.newAlbum,
      onPressed: gallery.isTransferring ? null : onNewAlbum,
      icon: const Icon(Icons.create_new_folder_outlined, size: 23),
    ),
    IconButton(
      tooltip: context.l10n.settings,
      onPressed: gallery.isTransferring ? null : onOpenSettings,
      icon: const Icon(Icons.tune, size: 23),
    ),
  ],
  bottom: PreferredSize(
    preferredSize: Size.fromHeight(
      MediaQuery.textScalerOf(context).scale(14) + 14,
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          context.l10n.photoSummary(
            gallery.snapshot.photos.length,
            gallery.unorganizedCount,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
    ),
  ),
);

class GalleryFilters extends StatelessWidget {
  const GalleryFilters({
    super.key,
    required this.gallery,
    required this.settings,
    required this.photoScroll,
    required this.onOrganizer,
    required this.onBrowseAlbums,
    required this.onRequestPermission,
  });

  final GalleryController gallery;
  final AppSettings settings;
  final ScrollController photoScroll;
  final void Function(OrganizerTab tab) onOrganizer;
  final VoidCallback onBrowseAlbums, onRequestPermission;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 12, 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final entry in [
                (PhotoFilter.all, context.l10n.allPhotos),
                (PhotoFilter.unorganized, context.l10n.pending),
                (PhotoFilter.organized, context.l10n.organized),
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onLongPress: gallery.isTransferring
                        ? null
                        : () => onOrganizer(
                            entry.$1 == PhotoFilter.organized
                                ? OrganizerTab.target
                                : OrganizerTab.source,
                          ),
                    child: ChoiceChip(
                      label: Text(entry.$2),
                      selected:
                          gallery.browsedAlbumKey == null &&
                          gallery.filter == entry.$1,
                      showCheckmark: false,
                      onSelected: gallery.isTransferring
                          ? null
                          : (_) {
                              gallery.showFilter(entry.$1);
                              if (photoScroll.hasClients) {
                                photoScroll.jumpTo(0);
                              }
                            },
                    ),
                  ),
                ),
              ActionChip(
                avatar: const Icon(Icons.folder_outlined, size: 16),
                label: Text(context.l10n.album),
                onPressed: gallery.isTransferring ? null : onBrowseAlbums,
              ),
              IconButton(
                tooltip: context.l10n.organizerTitle,
                onPressed: gallery.isTransferring
                    ? null
                    : () => onOrganizer(OrganizerTab.source),
                icon: const Icon(Icons.rule_folder_outlined, size: 21),
              ),
            ],
          ),
        ),
        if (gallery.browsedAlbumKey != null) _buildBrowseChip(context),
        if (!settings.sourceAll || !settings.targetAll)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              context.l10n.scopeHint(
                settings.sourceAll
                    ? context.l10n.allSources
                    : context.l10n.sourceCount(settings.sourceKeys.length),
                settings.targetAll
                    ? context.l10n.allTargets
                    : context.l10n.targetCount(settings.targetKeys.length),
              ),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        if (gallery.snapshot.permission == PhotoPermission.limited)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              children: [
                const Icon(Icons.photo_library_outlined, size: 15),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    context.l10n.limitedPhotos,
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
                TextButton(
                  onPressed: onRequestPermission,
                  child: Text(context.l10n.adjustScope),
                ),
              ],
            ),
          ),
      ],
    ),
  );

  Widget _buildBrowseChip(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: InputChip(
      key: const ValueKey('browsing-album'),
      avatar: const Icon(Icons.folder_open, size: 18),
      label: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width - 150,
        ),
        child: Text(
          gallery.albums
              .firstWhere((a) => a.key == gallery.browsedAlbumKey)
              .displayName(context.l10n),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      selected: true,
      showCheckmark: false,
      deleteIcon: const Icon(Icons.cancel, size: 24),
      deleteButtonTooltipMessage: context.l10n.exitAlbumBrowsing,
      onPressed: onBrowseAlbums,
      onDeleted: () {
        gallery.closeAlbum();
        if (photoScroll.hasClients) photoScroll.jumpTo(0);
      },
    ),
  );
}
