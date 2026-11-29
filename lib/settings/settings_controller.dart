import 'package:flutter/foundation.dart';
import 'package:fastphoto/data/media_library.dart';
import 'package:fastphoto/models/app_settings.dart';

class SettingsController extends ChangeNotifier {
  SettingsController(this._library, {AppSettings? initial})
    : _value = initial ?? AppSettings();

  final MediaLibrary _library;
  AppSettings _value;
  Future<void> _pendingSave = Future.value();

  AppSettings get value => _value;

  Future<void> load() async {
    _value = await _library.loadSettings();
    notifyListeners();
  }

  Future<void> update(AppSettings Function(AppSettings current) change) {
    final next = change(_value);
    _value = next;
    notifyListeners();
    final save = _pendingSave.then((_) => _library.saveSettings(next));
    _pendingSave = save.catchError((Object _) {});
    return save;
  }

  Future<void> replace(AppSettings settings) => update((_) => settings);
}
