import 'package:cloud_firestore/cloud_firestore.dart';

class PackageModel {
  final String id;
  final String name;
  final int price;
  final int videoLimit;
  final int durationDays;
  final Map<String, dynamic> limitations;

  PackageModel({
    required this.id,
    required this.name,
    required this.price,
    required this.videoLimit,
    required this.durationDays,
    required this.limitations,
  });

  factory PackageModel.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return PackageModel(
      id: doc.id,
      name: data["name"],
      price: data["price"],
      videoLimit: (data["videoLimit"] as num?)?.toInt() ?? 0,
      durationDays: data["durationDays"],
      limitations: data["limitations"] ?? {},
    );
  }
}
