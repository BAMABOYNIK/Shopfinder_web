import 'package:shopfinder/app/utils/document_id.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../models/user_model.dart';

class AuthResponse {
  final bool success;
  final String message;
  final UserModel? user;

  AuthResponse({required this.success, required this.message, this.user});
}

class FirebaseAuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseFunctions _functions = FirebaseFunctions.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  User? get currentUser => _auth.currentUser;

  Future<AuthResponse> registerUser({
    required String email,
    required String password,
    required String fullName,
    required String phone,
    required String role,
    required String dob,
    Map<String, dynamic>? address,
    String? shopId,
    String? referralCode,
  }) async {
    UserCredential? credential;

    try {
      // The password is sent only to Firebase Authentication. It is never
      // included in UserModel, Firestore, Hive, or UserGlobal.
      credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      await _functions.httpsCallable('createUserProfile').call({
        'fullName': fullName.trim(),
        'phone': phone.trim(),
        'role': role,
        'dob': dob.trim(),
        'address': address,
        if (shopId != null && shopId.trim().isNotEmpty) 'shopId': shopId.trim(),
        if (referralCode != null && referralCode.trim().isNotEmpty)
          'referralCode': referralCode.trim().toUpperCase(),
      });

      final user = await getUserById(credential.user!.uid);
      if (user == null) {
        throw StateError('User profile was not created.');
      }

      return AuthResponse(
        success: true,
        message: 'User registered successfully!',
        user: user,
      );
    } on FirebaseAuthException catch (e) {
      return AuthResponse(success: false, message: _authErrorMessage(e));
    } on FirebaseFunctionsException catch (e) {
      await _deletePartiallyCreatedAuthUser(credential);
      return AuthResponse(
        success: false,
        message: e.message ?? 'Could not create your profile.',
      );
    } catch (e) {
      await _deletePartiallyCreatedAuthUser(credential);
      return AuthResponse(
        success: false,
        message: 'Registration failed: ${e.toString()}',
      );
    }
  }

  Future<void> _deletePartiallyCreatedAuthUser(UserCredential? credential) async {
    try {
      await credential?.user?.delete();
    } catch (_) {
      // Do not mask the original registration error if cleanup cannot run.
    }
  }

  Future<UserModel?> login(String email, String password) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = await getUserById(credential.user!.uid);
      if (user == null) await logout();
      return user;
    } on FirebaseAuthException catch (e) {
      throw Exception(_authErrorMessage(e));
    } catch (_) {
      throw Exception('Something went wrong. Please try again.');
    }
  }

  Future<AuthResponse> loginWithGoogle(
    String role, {
    String? referralCode,
    bool allowRegistration = false,
  }) async {
    try {
      late UserCredential userCredential;
      String displayName = 'Google User';

      if (kIsWeb) {
        // Firebase Auth handles the browser OAuth flow directly. This avoids
        // relying on native GoogleSignIn APIs and works in Safari/Chrome.
        final provider = GoogleAuthProvider()
          ..addScope('email')
          ..setCustomParameters({'prompt': 'select_account'});
        userCredential = await _auth.signInWithPopup(provider);
        displayName = userCredential.user?.displayName ?? 'Google User';
      } else {
        final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
        if (googleUser == null) {
          return AuthResponse(
            success: false,
            message: 'Google login cancelled.',
          );
        }

        final GoogleSignInAuthentication googleAuth =
            await googleUser.authentication;
        final oauthCredential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );
        userCredential = await _auth.signInWithCredential(oauthCredential);
        displayName = googleUser.displayName ??
            userCredential.user?.displayName ??
            'Google User';
      }

      final uid = userCredential.user!.uid;
      final existing = await _firestore.collection('users').doc(uid).get();

      if (!existing.exists && !allowRegistration) {
        // Login cannot silently register a new Google user. Only the
        // registration screen may call this method with allowRegistration.
        if (userCredential.additionalUserInfo?.isNewUser == true) {
          try {
            await userCredential.user?.delete();
          } catch (_) { /* Sign out even if cleanup fails. */ }
        }
        await logout();
        return AuthResponse(success: false,
          message: 'Account not registered. Please register first.');
      }
      if (!existing.exists && allowRegistration) {
        await _functions.httpsCallable('createUserProfile').call({
          'fullName': displayName,
          'phone': userCredential.user!.phoneNumber ?? '',
          'role': role,
          'dob': '',
          'address': null,
          if (referralCode != null && referralCode.trim().isNotEmpty)
            'referralCode': referralCode.trim().toUpperCase(),
        });
      }

      final user = await getUserById(uid);
      if (user == null) {
        await logout();
        return AuthResponse(
          success: false,
          message: 'Your account profile could not be loaded.',
        );
      }

      return AuthResponse(
        success: true,
        message: existing.exists
            ? 'Login successful!'
            : 'Google account created successfully!',
        user: user,
      );
    } on FirebaseAuthException catch (e) {
      return AuthResponse(success: false, message: _authErrorMessage(e));
    } on FirebaseFunctionsException catch (e) {
      return AuthResponse(
        success: false,
        message: e.message ?? 'Google profile setup failed.',
      );
    } catch (e) {
      return AuthResponse(success: false, message: 'Google login failed: $e');
    }
  }

  Future<UserModel?> getCurrentUserModel() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    return getUserById(user.uid);
  }

  Future<UserModel?> getUserById(String uid) async {
    if (!validDocumentId(uid)) return null;
    try {
      final snapshot = await _firestore.collection('users').doc(uid).get();
      if (!snapshot.exists) return null;

      final data = Map<String, dynamic>.from(
        snapshot.data() as Map<String, dynamic>,
      );

      // Active users upgrading from older builds automatically remove the old
      // Firestore plaintext password field through trusted server code.
      if (data.containsKey('password') && _auth.currentUser?.uid == uid) {
        try {
          await _functions.httpsCallable('cleanupMyLegacyPassword').call();
        } catch (_) {
          // Login/profile loading must not fail because cleanup was unavailable.
        }
        data.remove('password');
      }

      return UserModel.fromMap({...data, 'userId': snapshot.id});
    } catch (e) {
      throw Exception('Get user failed: $e');
    }
  }

  Future<void> logout() async {
    try {
      await _auth.signOut();
      if (await _googleSignIn.isSignedIn()) {
        await _googleSignIn.disconnect();
      }
      await _googleSignIn.signOut();
    } catch (_) {
      // Firebase sign-out is the important operation. Google cleanup should not
      // leave the UI stuck if the provider is temporarily unavailable.
    }
  }

  String _authErrorMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'This email is already registered.';
      case 'invalid-email':
        return 'The email address format is invalid.';
      case 'weak-password':
        return 'Password is too weak.';
      case 'user-not-found':
        return 'No account found with this email.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password. Please try again.';
      case 'user-disabled':
        return 'This account has been disabled. Contact support.';
      case 'too-many-requests':
        return 'Too many attempts. Try again later.';
      default:
        return e.message ?? 'Authentication failed. Please try again.';
    }
  }
}
