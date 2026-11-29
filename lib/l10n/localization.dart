import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:fastphoto/l10n/generated/app_localizations.dart';
import 'package:fastphoto/models/media_models.dart';
import 'package:fastphoto/models/app_settings.dart';
import 'package:fastphoto/models/media_error.dart';

extension LocalizedContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

extension LocalizedAlbum on Album {
  String displayName(AppLocalizations strings) =>
      name.isEmpty ? strings.unnamedAlbum : name;
}

extension LocalizedPhoto on Photo {
  String displayAlbumName(AppLocalizations strings) =>
      albumName.isEmpty ? strings.otherPhotos : albumName;
}

extension LocalizedPlan on SortPlan {
  String displayName(AppLocalizations strings) => builtin
      ? strings.defaultPlan
      : (name.isEmpty ? strings.unnamedPlan : name);
}

String localizedMessage(AppLocalizations strings, MediaError error) =>
    switch (error.code) {
      MediaErrorCode.photoPermissionBusy => strings.photoPermissionBusy,
      MediaErrorCode.locationPermissionBusy => strings.locationPermissionBusy,
      MediaErrorCode.nativeInvalidAlbumName => strings.nativeInvalidAlbumName,
      MediaErrorCode.mediaOperationFailed => strings.mediaOperationFailed,
      MediaErrorCode.photoReadFailed => strings.photoReadFailed,
      MediaErrorCode.invalidPhotoUri => strings.invalidPhotoUri,
      MediaErrorCode.locationPermissionRequired =>
        strings.locationPermissionRequired,
      MediaErrorCode.photoLocationReadFailed => strings.photoLocationReadFailed,
      MediaErrorCode.photoUnavailable => strings.photoUnavailable,
      MediaErrorCode.cannotReadPhoto => strings.cannotReadPhoto,
      MediaErrorCode.transferBusy => strings.transferBusy,
      MediaErrorCode.selectPhotosFirst => strings.selectPhotosFirst,
      MediaErrorCode.unsupportedDestination => strings.unsupportedDestination,
      MediaErrorCode.storageDisconnected => strings.storageDisconnected,
      MediaErrorCode.crossVolumeMoveUnsupported =>
        strings.crossVolumeMoveUnsupported,
      MediaErrorCode.readFailed => strings.readFailed,
      MediaErrorCode.copyFailed => strings.copyFailed,
      MediaErrorCode.createDestinationFailed => strings.createDestinationFailed,
      MediaErrorCode.writeDestinationFailed => strings.writeDestinationFailed,
      MediaErrorCode.readOriginalFailed => strings.readOriginalFailed,
      MediaErrorCode.finishCopyFailed => strings.finishCopyFailed,
      MediaErrorCode.movePermissionFailed => strings.movePermissionFailed,
      MediaErrorCode.systemMoveFailed => strings.systemMoveFailed,
      MediaErrorCode.moveFailed => strings.moveFailed,
      MediaErrorCode.operationIncomplete => strings.operationIncomplete,
      MediaErrorCode.settingsSaveFailed => strings.settingsSaveFailed,
      MediaErrorCode.settingsLoadFailed => strings.settingsLoadFailed,
      MediaErrorCode.unspecifiedReason => strings.unspecifiedReason,
      MediaErrorCode.noPhotoLocation => strings.noPhotoLocation,
      MediaErrorCode.operationRetry ||
      MediaErrorCode.unknown => strings.operationRetry,
    };

String photoDate(
  BuildContext context,
  DateTime date, {
  bool hideCurrentYear = false,
  bool includeTime = false,
}) {
  final locale = context.l10n.localeName;
  final format = hideCurrentYear && date.year == DateTime.now().year
      ? DateFormat.MMMd(locale)
      : DateFormat.yMMMd(locale);
  if (includeTime) format.add_Hm();
  return format.format(date);
}

String photoWeekday(BuildContext context, DateTime date) =>
    DateFormat.E(context.l10n.localeName).format(date);
