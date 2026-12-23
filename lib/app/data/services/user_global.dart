import 'package:shopfinder/app/utils/document_id.dart';
// user_global.dart
import '../models/user_model.dart';

class UserGlobal {
  // Private constructor
  UserGlobal._privateConstructor();

  // Single instance
  static final UserGlobal _instance = UserGlobal._privateConstructor();

  // Public accessor
  static UserGlobal get instance => _instance;

  // Private variables to hold user data
  String _userId = '';
  String? _referredBy;
  String? _referredByUserId;
  String? _referralCode;
  String? _fullName;
  String? _username;
  String? _email;
  String? _phone;
  String? _dob;
  String? _fcmToken;
  String? _role;
  String? _profileImage;
  Map<String, dynamic>? _address;
  String? _shopId;
  bool _isVerified = false;
  bool _isDeleted = false;
  dynamic _createdAt;
  dynamic _updatedAt;
  UserModel? _currentUser;

  // Getter for full user model
  UserModel? get currentUser => _currentUser;

  // ========================
  // Individual Getters
  // ========================
  String get userId => _userId;

  String? get referredBy => _referredBy;

  String? get referredByUserId => _referredByUserId;

  String? get referralCode => _referralCode;

  String? get fullName => _fullName;

  String? get username => _username;

  String? get email => _email;

  String? get phone => _phone;

  String? get dob => _dob;

  String? get fcmToken => _fcmToken;

  String? get role => _role;

  String? get profileImage => _profileImage;

  Map<String, dynamic>? get address => _address;

  String? get shopId => _shopId;

  bool get isVerified => _isVerified;

  bool get isDeleted => _isDeleted;

  dynamic get createdAt => _createdAt;

  dynamic get updatedAt => _updatedAt;

  // ========================
  // Set Full User
  // ========================
  void setUser(UserModel user) {
    _currentUser = user;

    _userId = user.userId;
    _referredBy = user.referredBy;
    _referralCode = user.referralCode;
    _referredByUserId = user.referredByUserId;
    _fullName = user.fullName;
    _username = user.username;
    _email = user.email;
    _phone = user.phone;
    _dob = user.dob;
    _fcmToken = user.fcmToken;
    _role = user.role;
    _profileImage = user.profileImage;
    _address = user.address;
    updateShopId(user.shopId);
    _isVerified = user.isVerified ?? true;
    _isDeleted = user.isDeleted ?? false;
    _createdAt = user.createdAt;
    _updatedAt = user.updatedAt;
  }

  // ========================
  // Update Individual Fields
  // ========================
  void updateFullName(String? value) => _fullName = value;

  void updateUsername(String? value) => _username = value;

  void updateEmail(String? value) => _email = value;

  void updatePhone(String? value) => _phone = value;

  void updateDob(String? value) => _dob = value;

  void updateFcmToken(String? value) => _fcmToken = value;

  void updateRole(String? value) => _role = value;

  void updateProfileImage(String? value) => _profileImage = value;

  void updateAddress(Map<String, dynamic>? value) => _address = value;

  void updateShopId(String? value) => _shopId = validDocumentId(value) ? value : null;

  void updateIsVerified(bool value) => _isVerified = value;

  void updateIsDeleted(bool value) => _isDeleted = value;

  // Optional: Rebuild currentUser after individual updates
  void refreshCurrentUser() {
    _currentUser = UserModel(
      userId: _userId,
      referredBy: _referredBy,
      referredByUserId: _referredByUserId,
      referralCode: _referralCode,
      fullName: _fullName,
      username: _username,
      email: _email,
      phone: _phone,
      dob: _dob,
      fcmToken: _fcmToken,
      role: _role,
      profileImage: _profileImage,
      address: _address,
      shopId: _shopId,
      isVerified: _isVerified,
      isDeleted: _isDeleted,
      createdAt: _createdAt,
      updatedAt: _updatedAt,
    );
  }

  // ========================
  // Clear / Logout
  // ========================
  void clear() {
    _userId = '';
    _referredBy = null;
    _referredByUserId = null;
    _referralCode = null;
    _fullName = null;
    _username = null;
    _email = null;
    _phone = null;
    _dob = null;
    _fcmToken = null;
    _role = null;
    _profileImage = null;
    _address = null;
    _shopId = null;
    _isVerified = false;
    _isDeleted = false;
    _createdAt = null;
    _updatedAt = null;
    _currentUser = null;
  }

  // ========================
  // Check if user is logged in
  // ========================
  bool get isLoggedIn => _userId.isNotEmpty;
}
