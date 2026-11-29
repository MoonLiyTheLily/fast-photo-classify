import 'package:flutter/material.dart';
import 'package:fastphoto/gallery/gallery_page.dart';
import 'package:fastphoto/data/media_library.dart';
import 'package:fastphoto/app/app_theme.dart';
import 'package:fastphoto/app/app_name.dart';
import 'package:fastphoto/l10n/generated/app_localizations.dart';
import 'package:fastphoto/settings/settings_controller.dart';
import 'package:fastphoto/models/media_error.dart';

final _lightTheme = photoTheme(Brightness.light);
final _darkTheme = photoTheme(Brightness.dark);

class FastPhotoApp extends StatefulWidget {
  const FastPhotoApp({super.key, required this.library});
  final MediaLibrary library;
  @override
  State<FastPhotoApp> createState() => _FastPhotoAppState();
}

class _FastPhotoAppState extends State<FastPhotoApp> {
  late final settingsController = SettingsController(widget.library);
  bool ready = false;
  MediaError? startupError;

  @override
  void initState() {
    super.initState();
    settingsController.addListener(_settingsChanged);
    _load();
  }

  Future<void> _load() async {
    try {
      await settingsController.load();
    } catch (_) {
      startupError = const MediaError(MediaErrorCode.settingsLoadFailed);
    }
    if (mounted) setState(() => ready = true);
  }

  void _settingsChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    settingsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = settingsController.value;
    return MaterialApp(
      onGenerateTitle: appDisplayName,
      debugShowCheckedModeBanner: false,
      theme: _lightTheme,
      darkTheme: _darkTheme,
      themeMode: settings.theme,
      locale: settings.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: ready
          ? GalleryPage(
              library: widget.library,
              settingsController: settingsController,
              startupError: startupError,
            )
          : const Scaffold(body: Center(child: CircularProgressIndicator())),
    );
  }
}
