import 'dart:async';

import 'package:flutter/material.dart';
import 'package:fastphoto/l10n/localization.dart';
import 'package:fastphoto/settings/settings_controller.dart';

Future<void> showGalleryTutorial(
  BuildContext context,
  SettingsController settings,
) => showDialog<void>(
  context: context,
  barrierDismissible: false,
  builder: (context) => PopScope(
    canPop: false,
    child: AlertDialog(
      key: const ValueKey('first-run-tutorial'),
      title: Text(context.l10n.tutorialTitle),
      scrollable: true,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(context.l10n.tutorialStep1),
          const SizedBox(height: 16),
          Text(context.l10n.tutorialStep2),
          const SizedBox(height: 16),
          Text(context.l10n.tutorialStep3),
        ],
      ),
      actions: [
        FilledButton(
          onPressed: () async {
            final failureMessage = context.l10n.tutorialSaveFailed;
            final save = settings.update(
              (current) => current.copyWith(tutorialSeen: true),
            );
            Navigator.pop(context);
            try {
              await save;
            } catch (_) {
              if (context.mounted) {
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text(failureMessage)));
              }
            }
          },
          child: Text(context.l10n.startOrganizing),
        ),
      ],
    ),
  ),
);

Future<String?> promptForAlbumName(BuildContext context) async {
  final input = TextEditingController();
  String? validation;
  final name = await showDialog<String>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, update) => AlertDialog(
        title: Text(context.l10n.newAlbum),
        content: TextField(
          controller: input,
          autofocus: true,
          maxLength: 60,
          decoration: InputDecoration(
            labelText: context.l10n.albumName,
            hintText: context.l10n.albumNameHint,
            errorText: validation,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () {
              final value = input.text.trim();
              if (value.isEmpty ||
                  RegExp(r'[\\/:*?"<>|\x00-\x1F]').hasMatch(value) ||
                  value == '.' ||
                  value == '..') {
                update(() => validation = context.l10n.invalidAlbumName);
                return;
              }
              Navigator.pop(context, value);
            },
            child: Text(context.l10n.create),
          ),
        ],
      ),
    ),
  );
  unawaited(
    Future<void>.delayed(const Duration(milliseconds: 400), input.dispose),
  );
  return name;
}
