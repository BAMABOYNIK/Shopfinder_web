import 'dart:ui';

import 'package:flutter/material.dart';

String formatShopAddressCompact(Map<String, dynamic>? addressMap) {
  if (addressMap == null || addressMap.isEmpty) {
    return "No address";
  }

  final buffer = StringBuffer();

  // ShopNo (plus code)
  if (addressMap['shopNo']?.toString().isNotEmpty == true) {
    buffer.write(addressMap['shopNo']);
    buffer.write(", ");
  }

  // Street
  if (addressMap['street']?.toString().isNotEmpty == true) {
    buffer.write(addressMap['street']);
    buffer.write(", ");
  }

  // Area (only if useful)
  final area = addressMap['area']?.toString().trim();
  final city = addressMap['city']?.toString().trim();
  if (area != null &&
      area.isNotEmpty &&
      area.toLowerCase() != city?.toLowerCase()) {
    buffer.write("$area, ");
  }

  // City
  if (city != null && city.isNotEmpty) {
    buffer.write(city);
  }

  // Pincode at the end
  final pin = addressMap['pincode']?.toString().trim();
  if (pin != null && pin.isNotEmpty && pin != "0") {
    if (buffer.isNotEmpty) buffer.write(" - ");
    buffer.write(pin);
  }

  final result = buffer.toString().trim();
  return result.isEmpty ? "Address not provided" : result;
}

Color getStatusColor(String status) {
  switch (status.toLowerCase()) {
    case 'credited':
    case 'completed':
      return Colors.green;
    case 'confirmed':
    case 'approved':
      return Colors.blue;
    case 'in review':
    case 'payout_manual_review':
    case 'payout_uncertain':
    case 'payout_configuration_error':
      return Colors.orange;
    case 'rejected':
    case 'failed':
    case 'security_failed':
      return Colors.red;
    case 'pending':
      return Colors.amber;
    case 'payout_initiating':
    case 'payout_processing':
      return Colors.purple;
    default:
      return Colors.grey;
  }
}
