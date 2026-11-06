import 'dart:convert';
import 'dart:js_interop';

import 'geocoding_models.dart';

@JS('shopfinderGeocodeAddress')
external JSPromise<JSString> _shopfinderGeocodeAddress(JSString address);

@JS('shopfinderReverseGeocode')
external JSPromise<JSString> _shopfinderReverseGeocode(
  JSNumber latitude,
  JSNumber longitude,
);

Future<List<GeoLocation>> locationFromAddress(String address) async {
  final jsonText = (await _shopfinderGeocodeAddress(address.toJS).toDart).toDart;
  final decoded = jsonDecode(jsonText) as List<dynamic>;
  return decoded
      .map((item) {
        final map = Map<String, dynamic>.from(item as Map);
        return GeoLocation(
          latitude: (map['latitude'] as num).toDouble(),
          longitude: (map['longitude'] as num).toDouble(),
        );
      })
      .toList(growable: false);
}

Future<List<GeoPlacemark>> placemarkFromCoordinates(
  double latitude,
  double longitude,
) async {
  final jsonText = (await _shopfinderReverseGeocode(
    latitude.toJS,
    longitude.toJS,
  ).toDart).toDart;
  final decoded = jsonDecode(jsonText) as List<dynamic>;
  return decoded
      .map((item) {
        final map = Map<String, dynamic>.from(item as Map);
        return GeoPlacemark(
          street: map['street']?.toString(),
          thoroughfare: map['thoroughfare']?.toString(),
          subLocality: map['subLocality']?.toString(),
          subAdministrativeArea: map['subAdministrativeArea']?.toString(),
          locality: map['locality']?.toString(),
          administrativeArea: map['administrativeArea']?.toString(),
          postalCode: map['postalCode']?.toString(),
        );
      })
      .toList(growable: false);
}
