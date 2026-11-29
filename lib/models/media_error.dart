enum MediaErrorCode {
  photoPermissionBusy,
  locationPermissionBusy,
  nativeInvalidAlbumName,
  mediaOperationFailed,
  photoReadFailed,
  invalidPhotoUri,
  locationPermissionRequired,
  photoLocationReadFailed,
  photoUnavailable,
  cannotReadPhoto,
  transferBusy,
  selectPhotosFirst,
  unsupportedDestination,
  storageDisconnected,
  crossVolumeMoveUnsupported,
  readFailed,
  copyFailed,
  createDestinationFailed,
  writeDestinationFailed,
  readOriginalFailed,
  finishCopyFailed,
  movePermissionFailed,
  systemMoveFailed,
  moveFailed,
  operationIncomplete,
  operationRetry,
  settingsSaveFailed,
  settingsLoadFailed,
  unspecifiedReason,
  noPhotoLocation,
  unknown,
}

class MediaError {
  const MediaError(this.code);

  factory MediaError.fromCode(String? code) => MediaError(
    MediaErrorCode.values.firstWhere(
      (value) => value.name == code,
      orElse: () => MediaErrorCode.unknown,
    ),
  );

  final MediaErrorCode code;

  @override
  bool operator ==(Object other) => other is MediaError && other.code == code;

  @override
  int get hashCode => code.hashCode;
}
