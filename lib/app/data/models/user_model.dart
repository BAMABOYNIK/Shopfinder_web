import 'package:shopfinder/app/utils/document_id.dart';
class UserModel {
  final String userId;
  final String? fullName;
  final String? username;
  final String? referralCode;
  final String? referredBy;
  final String? referredByUserId;
  final String? email;
  final String? phone;
  final String? dob;
  final String? fcmToken;
  final String? role;
  final String? profileImage;
  final Map<String, dynamic>? address;
  final String? shopId;
  final bool? isVerified;
  final bool? isDeleted;
  final dynamic createdAt;
  final dynamic updatedAt;

  UserModel({
    required this.userId,
    this.fullName,
    this.username,
    this.referralCode,
    this.referredBy,
    this.referredByUserId,
    this.email,
    this.phone,
    this.dob,
    this.fcmToken,
    this.role,
    this.profileImage,
    this.address,
    this.shopId,
    this.isVerified,
    this.isDeleted,
    this.createdAt,
    this.updatedAt,
  });

  factory UserModel.fromMap(Map<String, dynamic> map) => UserModel(
    userId: map['userId'] ?? '',
    fullName: map['fullName'],
    username: map['username'],
    referralCode: map['referralCode'],
    referredBy: map['referredBy'],
    referredByUserId: map['referredByUserId'],
    email: map['email'],
    phone: map['phone'],
    dob: map['dob'],
    fcmToken: map['fcmToken'],
    role: map['role'],
    profileImage: map['profileImage'],
    address: map['address'],
    shopId: map['shopId'] is String && validDocumentId(map['shopId'])
        ? map['shopId'] as String
        : null,
    isVerified: map['isVerified'],
    isDeleted: map['is_deleted'],
    createdAt: map['createdAt'],
    updatedAt: map['updatedAt'],
  );

  Map<String, dynamic> toMap() => {
    'userId': userId,
    'fullName': fullName,
    'username': username,
    'referralCode': referralCode,
    'referredByUserId': referredByUserId,
    'referredBy': referredBy,
    'email': email,
    'phone': phone,
    'dob': dob,
    'fcmToken': fcmToken,
    'role': role,
    'profileImage': profileImage,
    'address': address,
    'shopId': shopId,
    'isVerified': isVerified,
    'is_deleted': isDeleted,
    'createdAt': createdAt,
    'updatedAt': updatedAt,
  };
}
