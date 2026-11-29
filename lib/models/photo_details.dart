enum PhotoLocationStatus { permissionRequired, unavailable, readFailed }

class PhotoDetails {
  const PhotoDetails({this.latitude, this.longitude, this.locationStatus});

  factory PhotoDetails.fromMap(Map<Object?, Object?> data) => PhotoDetails(
    latitude: (data['latitude'] as num?)?.toDouble(),
    longitude: (data['longitude'] as num?)?.toDouble(),
    locationStatus: switch (data['locationStatus']) {
      'locationPermissionRequired' => PhotoLocationStatus.permissionRequired,
      'photoLocationReadFailed' => PhotoLocationStatus.readFailed,
      'noPhotoLocation' => PhotoLocationStatus.unavailable,
      _ => null,
    },
  );

  final double? latitude, longitude;
  final PhotoLocationStatus? locationStatus;
  bool get hasLocation => latitude != null && longitude != null;
}
