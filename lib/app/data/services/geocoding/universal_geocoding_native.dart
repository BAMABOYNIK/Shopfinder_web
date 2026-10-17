import 'package:geocoding/geocoding.dart' as native;

import 'geocoding_models.dart';

Future<List<GeoLocation>> locationFromAddress(String address) async {
  final results = await native.locationFromAddress(address);
  return results
      .map((item) => GeoLocation(
            latitude: item.latitude,
            longitude: item.longitude,
          ))
      .toList(growable: false);
}

Future<List<GeoPlacemark>> placemarkFromCoordinates(
  double latitude,
  double longitude,
) async {
  final results = await native.placemarkFromCoordinates(latitude, longitude);
  return results
      .map((item) => GeoPlacemark(
            street: item.street,
            thoroughfare: item.thoroughfare,
            subLocality: item.subLocality,
            subAdministrativeArea: item.subAdministrativeArea,
            locality: item.locality,
            administrativeArea: item.administrativeArea,
            postalCode: item.postalCode,
          ))
      .toList(growable: false);
}
