class GeoLocation {
  const GeoLocation({required this.latitude, required this.longitude});

  final double latitude;
  final double longitude;
}

class GeoPlacemark {
  const GeoPlacemark({
    this.street,
    this.thoroughfare,
    this.subLocality,
    this.subAdministrativeArea,
    this.locality,
    this.administrativeArea,
    this.postalCode,
  });

  final String? street;
  final String? thoroughfare;
  final String? subLocality;
  final String? subAdministrativeArea;
  final String? locality;
  final String? administrativeArea;
  final String? postalCode;
}
