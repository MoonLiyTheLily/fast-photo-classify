import 'package:flutter/material.dart';
import 'package:fastphoto/l10n/localization.dart';

import 'package:fastphoto/models/app_settings.dart';

class AlbumSortControl extends StatelessWidget {
  const AlbumSortControl({
    super.key,
    required this.value,
    required this.onChanged,
  });
  final AlbumSort value;
  final ValueChanged<AlbumSort> onChanged;
  @override
  Widget build(BuildContext context) => DropdownMenu<AlbumSort>(
    key: const ValueKey('album-sort'),
    initialSelection: value,
    expandedInsets: EdgeInsets.zero,
    requestFocusOnTap: false,
    enableSearch: false,
    textStyle: const TextStyle(fontSize: 14),
    inputDecorationTheme: const InputDecorationThemeData(
      isDense: true,
      filled: false,
      border: InputBorder.none,
      enabledBorder: InputBorder.none,
      focusedBorder: InputBorder.none,
      contentPadding: EdgeInsets.zero,
    ),
    dropdownMenuEntries: [
      DropdownMenuEntry(value: AlbumSort.smart, label: context.l10n.sortSmart),
      DropdownMenuEntry(
        value: AlbumSort.recent,
        label: context.l10n.sortRecent,
      ),
    ],
    onSelected: (value) {
      if (value != null) onChanged(value);
    },
  );
}
