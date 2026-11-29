import 'package:flutter/material.dart';
import 'package:fastphoto/gallery/gallery_interaction_controller.dart';
import 'package:fastphoto/l10n/localization.dart';

class GallerySelectionBar extends StatelessWidget {
  const GallerySelectionBar({
    super.key,
    required this.interaction,
    required this.onClear,
    required this.onOpenTray,
  });

  final GalleryInteractionController interaction;
  final VoidCallback onClear, onOpenTray;

  @override
  Widget build(BuildContext context) {
    final gallery = interaction.gallery;
    return Container(
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainer,
        border: Border(
          top: BorderSide(
            color: Theme.of(context).dividerColor.withValues(alpha: .13),
          ),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: context.l10n.exitSelection,
            onPressed: gallery.isTransferring ? null : onClear,
            icon: const Icon(Icons.close),
          ),
          Expanded(
            child: Text(
              context.l10n.selectedPhotoCount(gallery.selection.length),
              key: const ValueKey('selection-count'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
          ),
          Flexible(
            child: TextButton(
              onPressed: gallery.isTransferring
                  ? null
                  : () {
                      final ids = gallery.visiblePhotos.map((p) => p.id);
                      if (ids.every(gallery.selection.contains)) {
                        gallery.selection.removeAll(ids);
                      } else {
                        gallery.selection.addAll(ids);
                      }
                    },
              child: Text(
                context.l10n.selectAll,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          Flexible(
            child: FilledButton.tonal(
              onPressed: gallery.selection.isEmpty || gallery.isTransferring
                  ? null
                  : onOpenTray,
              child: Text(
                context.l10n.addToAlbum,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class GalleryTransferOverlay extends StatelessWidget {
  const GalleryTransferOverlay({
    super.key,
    required this.copy,
    required this.count,
  });

  final bool copy;
  final int count;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Theme.of(context).colorScheme.surface.withValues(alpha: .85),
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 20),
          Text(
            copy
                ? context.l10n.copyingPhotos(count)
                : context.l10n.movingPhotos(count),
          ),
          const SizedBox(height: 8),
          Text(context.l10n.confirmSystemPrompt),
        ],
      ),
    ),
  );
}
