import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/property_enums.dart';
import '../../core/errors/app_error.dart';
import '../../core/services/firebase_service.dart';
import '../../core/services/google_auth_service.dart';
import '../../core/validation/phone_validator.dart';
import '../models/user_model.dart';
import 'community_members_repository.dart';

/// Authentication and User Session Repository using Firebase Phone Auth.
class AuthRepository extends ChangeNotifier {
  UserModel? _currentUser;
  bool _isLoading = false;
  bool _isGoogleLoading = false;
  bool _isPhoneLoading = false;
  String? _pendingPhoneNumber;
  String? _verificationId;
  int? _resendToken;
  DateTime? _lastOtpSentTime;
  int _otpAttempts = 0;

  UserModel? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  bool get isLoading => _isLoading || _isGoogleLoading || _isPhoneLoading;
  bool get isGoogleLoading => _isGoogleLoading;
  bool get isPhoneLoading => _isPhoneLoading;
  String? get pendingPhoneNumber => _pendingPhoneNumber;
  String? get verificationId => _verificationId;

  bool get canResendOtp {
    if (_lastOtpSentTime == null) return true;
    final diff = DateTime.now().difference(_lastOtpSentTime!).inSeconds;
    return diff >= AppConstants.otpResendCooldownSeconds;
  }

  int get resendCooldownRemainingSeconds {
    if (_lastOtpSentTime == null) return 0;
    final diff = DateTime.now().difference(_lastOtpSentTime!).inSeconds;
    final remain = AppConstants.otpResendCooldownSeconds - diff;
    return remain > 0 ? remain : 0;
  }

  Future<void> _persistUserLocally(UserModel user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_user_id', user.id);
    await prefs.setString('auth_provider', user.authProvider ?? 'google');
    await prefs.setBool('auth_phone_verified', user.isPhoneVerified);
    await prefs.setBool('auth_nid_verified', user.isNidVerified);
    await prefs.setStringList('auth_roles', user.roles.map((r) => r.name).toList());
    if (user.displayName != null && user.displayName!.isNotEmpty) {
      await prefs.setString('auth_display_name', user.displayName!);
    } else {
      await prefs.remove('auth_display_name');
    }
    if (user.email != null && user.email!.isNotEmpty) {
      await prefs.setString('auth_email', user.email!);
    } else {
      await prefs.remove('auth_email');
    }
    if (user.phoneNumber != null && user.phoneNumber!.isNotEmpty) {
      await prefs.setString('auth_phone', user.phoneNumber!);
    } else {
      await prefs.remove('auth_phone');
    }
    if (user.nidLast4Digits != null && user.nidLast4Digits!.isNotEmpty) {
      await prefs.setString('auth_nid_last4', user.nidLast4Digits!);
    } else {
      await prefs.remove('auth_nid_last4');
    }
    if (user.profilePhotoUrl != null && user.profilePhotoUrl!.isNotEmpty) {
      await prefs.setString('auth_profile_photo', user.profilePhotoUrl!);
    } else {
      await prefs.remove('auth_profile_photo');
    }
    if (user.coverPhotoUrl != null && user.coverPhotoUrl!.isNotEmpty) {
      await prefs.setString('auth_cover_photo', user.coverPhotoUrl!);
    } else {
      await prefs.remove('auth_cover_photo');
    }
    if (user.bio != null && user.bio!.isNotEmpty) {
      await prefs.setString('auth_bio', user.bio!);
    } else {
      await prefs.remove('auth_bio');
    }
  }

  /// Pulls the latest user profile from Cloud Firestore so all devices stay in sync.
  Future<void> syncProfileFromCloud() async {
    final uid = _currentUser?.id ?? FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid.isEmpty || !FirebaseService.isConfigured) return;
    try {
      final firestore = FirebaseService.firestore;
      if (firestore == null) return;
      final doc = await firestore
          .collection('users')
          .doc(uid)
          .get()
          .timeout(const Duration(seconds: 10));
      if (doc.exists && doc.data() != null) {
        final cloudUser = UserModel.fromJson(doc.data()!);
        final mergedProfile = (cloudUser.profilePhotoUrl != null &&
                cloudUser.profilePhotoUrl!.trim().isNotEmpty)
            ? cloudUser.profilePhotoUrl
            : _currentUser?.profilePhotoUrl;
        final mergedCover = (cloudUser.coverPhotoUrl != null &&
                cloudUser.coverPhotoUrl!.trim().isNotEmpty)
            ? cloudUser.coverPhotoUrl
            : _currentUser?.coverPhotoUrl;
        final merged = cloudUser.copyWith(
          profilePhotoUrl: mergedProfile,
          coverPhotoUrl: mergedCover,
        );
        _currentUser = merged;
        await _persistUserLocally(merged);
        notifyListeners();
        // If local had Cloudinary/photo URLs not yet saved to cloud, backfill them now
        final needsPhotoPush =
            (mergedProfile != null && mergedProfile != cloudUser.profilePhotoUrl) ||
            (mergedCover != null && mergedCover != cloudUser.coverPhotoUrl);
        if (needsPhotoPush) {
          final json = merged.toJson();
          if (mergedProfile != null && mergedProfile.startsWith('data:') && mergedProfile.length > 420000) {
            json.remove('profilePhotoUrl');
          }
          if (mergedCover != null && mergedCover.startsWith('data:') && mergedCover.length > 420000) {
            json.remove('coverPhotoUrl');
          }
          await firestore.collection('users').doc(uid).set(json, SetOptions(merge: true));
        }
      } else if (_currentUser != null && !_currentUser!.id.startsWith('admin_')) {
        // First-time backfill of existing local profile into newly created Firestore
        final json = _currentUser!.toJson();
        final p = _currentUser!.profilePhotoUrl;
        final c = _currentUser!.coverPhotoUrl;
        if (p != null && p.startsWith('data:') && p.length > 420000) {
          json.remove('profilePhotoUrl');
        }
        if (c != null && c.startsWith('data:') && c.length > 420000) {
          json.remove('coverPhotoUrl');
        }
        await firestore.collection('users').doc(uid).set(json, SetOptions(merge: true));
      }
    } catch (e) {
      debugPrint('[AuthRepository] Cloud profile refresh notice: $e');
    }
  }

  /// Restores session on app startup (from SharedPreferences + FirebaseAuth + Firestore cloud sync).
  Future<void> restoreSession() async {
    _isLoading = true;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('auth_user_id') ??
          (FirebaseService.isConfigured ? FirebaseAuth.instance.currentUser?.uid : null);
      if (userId != null) {
        final displayName = prefs.getString('auth_display_name') ??
            FirebaseAuth.instance.currentUser?.displayName;
        final email = prefs.getString('auth_email') ??
            FirebaseAuth.instance.currentUser?.email;
        final phone = prefs.getString('auth_phone') ??
            FirebaseAuth.instance.currentUser?.phoneNumber;
        final isVerified = prefs.getBool('auth_phone_verified') ?? false;
        final isNidVerified = prefs.getBool('auth_nid_verified') ?? false;
        final nidLast4 = prefs.getString('auth_nid_last4');
        final authProvider = prefs.getString('auth_provider') ?? 'google';
        final profilePhoto = prefs.getString('auth_profile_photo') ??
            FirebaseAuth.instance.currentUser?.photoURL;
        final coverPhoto = prefs.getString('auth_cover_photo');
        final bio = prefs.getString('auth_bio');
        final savedRoles = prefs.getStringList('auth_roles');
        final parsedRoles = (savedRoles != null && savedRoles.isNotEmpty)
            ? savedRoles
                .map((r) => UserRole.values.firstWhere(
                      (e) => e.name == r,
                      orElse: () => UserRole.tenant,
                    ))
                .toList()
            : const [UserRole.tenant];
        final adminRoleStr = prefs.getString('auth_admin_role');
        final isAuthorizedAdminAccount = userId.startsWith('admin_');

        if (!isAuthorizedAdminAccount && adminRoleStr != null) {
          await prefs.remove('auth_admin_role');
        }

        _currentUser = UserModel(
          id: userId,
          displayName: isAuthorizedAdminAccount ? 'সুপার এডমিন (System)' : displayName,
          email: isAuthorizedAdminAccount ? 'admin@tolate.bd' : email,
          phoneNumber: phone,
          isPhoneVerified: isVerified,
          isNidVerified: isNidVerified,
          nidLast4Digits: nidLast4,
          authProvider: authProvider,
          profilePhotoUrl: profilePhoto,
          coverPhotoUrl: coverPhoto,
          bio: bio,
          roles: parsedRoles,
          adminRole: (isAuthorizedAdminAccount && adminRoleStr != null)
              ? AdminRole.values.firstWhere(
                  (r) => r.name == adminRoleStr,
                  orElse: () => AdminRole.listingModerator,
                )
              : null,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );

        // Refresh latest profile from Firestore in background so cross-device updates appear immediately
        if (!isAuthorizedAdminAccount) {
          unawaited(syncProfileFromCloud());
        }
      }
    } catch (_) {
      // Clean fallback
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Standard Email & Password Sign Up (creates account in Firebase Auth + Firestore).
  Future<UserModel> signUpWithEmail({
    required String displayName,
    required String email,
    required String password,
    bool isEnglish = false,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final cleanName = displayName.trim();
    if (cleanName.length < 2) {
      throw const ValidationError('অনুগ্রহ করে আপনার পূর্ণ নাম লিখুন।');
    }
    if (!cleanEmail.contains('@') || !cleanEmail.contains('.')) {
      throw const ValidationError('সঠিক ইমেইল ঠিকানা দিন।');
    }
    if (password.length < 6) {
      throw const ValidationError('পাসওয়ার্ড কমপক্ষে ৬ অক্ষরের হতে হবে।');
    }

    _isLoading = true;
    notifyListeners();
    try {
      final auth = FirebaseService.auth ?? FirebaseAuth.instance;
      final cred = await auth.createUserWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
      final fbUser = cred.user!;
      await fbUser.updateDisplayName(cleanName);
      try {
        await fbUser.sendEmailVerification();
      } catch (_) {}

      final user = UserModel(
        id: fbUser.uid,
        displayName: cleanName,
        email: cleanEmail,
        authProvider: 'email',
        isPhoneVerified: false,
        roles: const [UserRole.tenant],
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      _currentUser = user;
      await _persistUserLocally(user);

      final firestore = FirebaseService.firestore;
      if (firestore != null && FirebaseService.isConfigured) {
        try {
          await firestore
              .collection('users')
              .doc(user.id)
              .set(user.toJson(), SetOptions(merge: true))
              .timeout(const Duration(seconds: 8));
        } catch (_) {}
      }
      unawaited(CommunityMembersRepository.publishNewMemberEvent(user));

      notifyListeners();
      return user;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        throw AuthError(
          isEnglish
              ? 'An account already exists with this email. Please sign in.'
              : 'এই ইমেইল দিয়ে আগেই অ্যাকাউন্ট খোলা আছে। অনুগ্রহ করে সাইন ইন করুন।',
        );
      } else if (e.code == 'weak-password') {
        throw AuthError(
          isEnglish
              ? 'Password is too weak. Use at least 6 characters.'
              : 'পাসওয়ার্ডটি দুর্বল। কমপক্ষে ৬ অক্ষরের পাসওয়ার্ড দিন।',
        );
      } else if (e.code == 'invalid-email') {
        throw AuthError(
          isEnglish
              ? 'Please enter a valid email address.'
              : 'ইমেইল ঠিকানাটি সঠিক নয়।',
        );
      }
      throw AuthError(
        isEnglish
            ? 'Sign up failed. Please try again.'
            : 'সাইন আপ ব্যর্থ হয়েছে। আবার চেষ্টা করুন।',
      );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Standard Email & Password Sign In (restores full profile from Firestore across devices).
  Future<UserModel> signInWithEmail({
    required String email,
    required String password,
    bool isEnglish = false,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    if (!cleanEmail.contains('@') || password.isEmpty) {
      throw ValidationError(
        isEnglish
            ? 'Please enter a valid email and password.'
            : 'সঠিক ইমেইল ও পাসওয়ার্ড দিন।',
      );
    }

    _isLoading = true;
    notifyListeners();
    try {
      final auth = FirebaseService.auth ?? FirebaseAuth.instance;
      final cred = await auth.signInWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
      final fbUser = cred.user!;

      UserModel? user;
      final firestore = FirebaseService.firestore;
      if (firestore != null && FirebaseService.isConfigured) {
        try {
          final doc = await firestore
              .collection('users')
              .doc(fbUser.uid)
              .get()
              .timeout(const Duration(seconds: 10));
          if (doc.exists && doc.data() != null) {
            user = UserModel.fromJson(doc.data()!);
          }
        } catch (_) {}
      }

      user ??= UserModel(
        id: fbUser.uid,
        displayName: fbUser.displayName ?? cleanEmail.split('@').first,
        email: cleanEmail,
        authProvider: 'email',
        isPhoneVerified: false,
        roles: const [UserRole.tenant],
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      _currentUser = user;
      await _persistUserLocally(user);
      notifyListeners();
      return user;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found' ||
          e.code == 'invalid-credential' ||
          e.code == 'wrong-password') {
        // Check if this email was registered via Google Sign-In
        bool isGoogleAccount = false;
        try {
          final firestore = FirebaseService.firestore;
          if (firestore != null && FirebaseService.isConfigured) {
            final q = await firestore
                .collection('users')
                .where('email', isEqualTo: cleanEmail)
                .limit(1)
                .get()
                .timeout(const Duration(seconds: 3));
            if (q.docs.isNotEmpty) {
              final provider = (q.docs.first.data()['authProvider'] ?? '').toString();
              if (provider == 'google') {
                isGoogleAccount = true;
              }
            }
          }
        } catch (_) {}

        if (isGoogleAccount) {
          throw AuthError(
            isEnglish
                ? 'This account uses Google Sign-In, so your Gmail password won\'t work here. Tap "Forgot Password?" below and set a password via the link sent to your Inbox or Spam.'
                : 'এটি গুগল দিয়ে খোলা অ্যাকাউন্ট — জিমেইলের পাসওয়ার্ড দিয়ে লগইন হবে না। ইমেইল ও পাসওয়ার্ডে ঢুকতে "পাসওয়ার্ড ভুলে গেছেন?"-এ জিমেইল দিন; ইনবক্স বা স্প্যামে যাওয়া লিংক থেকে পাসওয়ার্ড সেট করুন।',
          );
        }

        throw AuthError(
          isEnglish
              ? 'Incorrect email or password. New user? Tap "Sign Up".'
              : 'ইমেইল বা পাসওয়ার্ড ভুল। নতুন ইউজার হলে "সাইন আপ" করুন।',
        );
      }
      throw AuthError(
        isEnglish
            ? 'Sign in failed. Please check your details and try again.'
            : 'সাইন ইন ব্যর্থ হয়েছে। তথ্য যাচাই করে আবার চেষ্টা করুন।',
      );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Whether the active Firebase email user has verified their Gmail address.
  bool get isCurrentEmailVerified {
    try {
      final fbUser = (FirebaseService.auth ?? FirebaseAuth.instance).currentUser;
      if (fbUser == null) return false;
      if (fbUser.providerData.any((p) => p.providerId == 'google.com' || p.providerId == 'phone')) {
        return true;
      }
      return fbUser.emailVerified;
    } catch (_) {
      return false;
    }
  }

  /// Reloads Firebase user to check if the Gmail verification link has been clicked.
  Future<bool> checkEmailVerified() async {
    try {
      final auth = FirebaseService.auth ?? FirebaseAuth.instance;
      final fbUser = auth.currentUser;
      if (fbUser == null) return false;
      await fbUser.reload();
      final refreshed = auth.currentUser;
      if (refreshed != null && refreshed.emailVerified) {
        if (_currentUser != null) {
          unawaited(CommunityMembersRepository.publishNewMemberEvent(_currentUser!));
        }
        notifyListeners();
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Resends the Firebase Gmail verification link.
  Future<void> resendEmailVerification() async {
    try {
      final auth = FirebaseService.auth ?? FirebaseAuth.instance;
      final fbUser = auth.currentUser;
      if (fbUser == null) {
        throw const AuthError('দয়া করে আবার সাইন ইন করুন।');
      }
      await fbUser.sendEmailVerification();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'too-many-requests') {
        throw const AuthError('অনেকবার চেষ্টা করা হয়েছে। ১ মিনিট পর আবার চেষ্টা করুন।');
      }
      throw AuthError(e.message ?? 'ভেরিফিকেশন ইমেইল পাঠানো যায়নি।');
    }
  }

  /// Whether the signed-in user already has an Email+Password login configured.
  bool get hasPasswordProvider {
    try {
      final fbUser = (FirebaseService.auth ?? FirebaseAuth.instance).currentUser;
      if (fbUser == null) return false;
      return fbUser.providerData.any((p) => p.providerId == 'password');
    } catch (_) {
      return false;
    }
  }

  /// Sets a new password for Google-signed-in users OR changes password for existing password users.
  Future<String> setOrChangePassword({
    String? currentPassword,
    required String newPassword,
    bool isEnglish = false,
  }) async {
    final trimmedNew = newPassword.trim();
    if (trimmedNew.length < 6) {
      throw ValidationError(
        isEnglish
            ? 'Password must be at least 6 characters.'
            : 'পাসওয়ার্ড কমপক্ষে ৬ অক্ষরের হতে হবে।',
      );
    }

    final auth = FirebaseService.auth ?? FirebaseAuth.instance;
    final fbUser = auth.currentUser;
    final email = (fbUser?.email ?? _currentUser?.email ?? '').trim().toLowerCase();
    if (fbUser == null || email.isEmpty) {
      throw AuthError(
        isEnglish
            ? 'Please sign in with your email account first.'
            : 'আগে আপনার ইমেইল অ্যাকাউন্ট দিয়ে সাইন ইন করুন।',
      );
    }

    try {
      if (hasPasswordProvider) {
        final oldPass = (currentPassword ?? '').trim();
        if (oldPass.isEmpty) {
          throw ValidationError(
            isEnglish
                ? 'Please enter your current password.'
                : 'বর্তমান পাসওয়ার্ড দিন।',
          );
        }
        final cred = EmailAuthProvider.credential(email: email, password: oldPass);
        await fbUser.reauthenticateWithCredential(cred);
        await fbUser.updatePassword(trimmedNew);
      } else {
        final cred = EmailAuthProvider.credential(email: email, password: trimmedNew);
        await fbUser.linkWithCredential(cred);
      }
      return isEnglish
          ? 'Password saved! You can now sign in with your email and password.'
          : 'পাসওয়ার্ড সেট হয়েছে! এখন থেকে ইমেইল ও পাসওয়ার্ড দিয়েও লগইন করতে পারবেন।';
    } on FirebaseAuthException catch (e) {
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        throw AuthError(
          isEnglish ? 'Current password is incorrect.' : 'বর্তমান পাসওয়ার্ডটি সঠিক নয়।',
        );
      }
      if (e.code == 'requires-recent-login' || e.code == 'credential-already-in-use') {
        // Fallback: send password setup link directly to user's email
        await auth.sendPasswordResetEmail(email: email);
        return isEnglish
            ? 'A password setup link was sent to $email (check Inbox or Spam).'
            : '$email-এ পাসওয়ার্ড সেট করার লিংক পাঠানো হয়েছে (ইনবক্স বা স্প্যাম চেক করুন)।';
      }
      throw AuthError(
        isEnglish
            ? 'Could not update password. Please try again.'
            : 'পাসওয়ার্ড পরিবর্তন করা যায়নি। আবার চেষ্টা করুন।',
      );
    }
  }

  /// Sends a password reset/setup email (never mentions backend provider names).
  Future<void> sendPasswordResetEmail(String email, {bool isEnglish = false}) async {
    final clean = email.trim().toLowerCase();
    if (!clean.contains('@') || !clean.contains('.')) {
      throw ValidationError(
        isEnglish ? 'Please enter a valid email address.' : 'সঠিক ইমেইল ঠিকানা দিন।',
      );
    }
    try {
      final auth = FirebaseService.auth ?? FirebaseAuth.instance;
      await auth.sendPasswordResetEmail(email: clean);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') {
        throw AuthError(
          isEnglish
              ? 'No account found with this email.'
              : 'এই ইমেইলে কোনো অ্যাকাউন্ট পাওয়া যায়নি।',
        );
      }
      throw AuthError(
        isEnglish
            ? 'Could not send reset link. Please try again.'
            : 'লিংক পাঠানো যায়নি। আবার চেষ্টা করুন।',
      );
    }
  }

  /// Request OTP to Bangladesh phone number via Firebase Phone Auth.
  Future<void> requestOtp(String rawPhone) async {
    if (!PhoneValidator.isValidBdPhone(rawPhone)) {
      throw const ValidationError('অনুগ্রহ করে সঠিক বাংলাদেশি মোবাইল নম্বর দিন।');
    }

    final normalized = PhoneValidator.normalizeBdPhone(rawPhone)!;

    if (!canResendOtp) {
      throw ValidationError(
        'দয়া করে ${resendCooldownRemainingSeconds} সেকেন্ড অপেক্ষা করে আবার চেষ্টা করুন।',
      );
    }

    _isPhoneLoading = true;
    notifyListeners();

    if (!FirebaseService.isConfigured) {
      _pendingPhoneNumber = normalized;
      _lastOtpSentTime = DateTime.now();
      _otpAttempts = 0;
      _verificationId = 'dev_session_$normalized';
      _isPhoneLoading = false;
      notifyListeners();
      return;
    }

    final completer = Completer<void>();

    try {
      final auth = FirebaseService.auth ?? FirebaseAuth.instance;
      _pendingPhoneNumber = normalized;
      _lastOtpSentTime = DateTime.now();
      _otpAttempts = 0;

      await auth.verifyPhoneNumber(
        phoneNumber: normalized,
        timeout: const Duration(seconds: 60),
        forceResendingToken: _resendToken,
        verificationCompleted: (PhoneAuthCredential credential) async {
          try {
            final userCredential = await auth.signInWithCredential(credential);
            if (userCredential.user != null) {
              await _handleSuccessfulSignIn(userCredential.user!);
            }
          } catch (e) {
            debugPrint('[AuthRepository] Auto-verification sign-in notice: $e');
          }
        },
        verificationFailed: (FirebaseAuthException e) {
          _isPhoneLoading = false;
          notifyListeners();
          final errorMsg = _mapFirebasePhoneAuthError(e);
          if (!completer.isCompleted) {
            completer.completeError(AuthError(errorMsg));
          }
        },
        codeSent: (String verificationId, int? resendToken) {
          _verificationId = verificationId;
          _resendToken = resendToken;
          _isPhoneLoading = false;
          notifyListeners();
          if (!completer.isCompleted) {
            completer.complete();
          }
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          _verificationId = verificationId;
        },
      );

      return await completer.future;
    } catch (e) {
      _isPhoneLoading = false;
      notifyListeners();
      if (e is AppError) rethrow;
      throw AuthError('ওটিপি পাঠাতে সমস্যা হয়েছে: ${e.toString()}');
    } finally {
      _isPhoneLoading = false;
      notifyListeners();
    }
  }

  /// Verify OTP code using Firebase Phone Auth and establish user session.
  Future<UserModel> verifyOtp(String enteredOtp) async {
    if (_pendingPhoneNumber == null) {
      throw const AuthError('কোনো ফোন নম্বর যাচাইয়ের জন্য জমা দেওয়া হয়নি।');
    }

    if (enteredOtp.trim().length != AppConstants.otpLength) {
      throw const ValidationError('৬ ডিজিটের সঠিক ওটিপি (OTP) কোড দিন।');
    }

    if (_verificationId == null) {
      throw const AuthError('ভেরিফিকেশন সেশন পাওয়া যায়নি। অনুগ্রহ করে পুনরায় ওটিপি পাঠান।');
    }

    if (_otpAttempts >= AppConstants.maxOtpAttempts) {
      throw const AuthError('সর্বোচ্চ চেষ্টার সীমা অতিক্রম হয়েছে। নতুন ওটিপি অনুরোধ করুন।');
    }

    _otpAttempts++;
    _isPhoneLoading = true;
    notifyListeners();

    try {
      if (!FirebaseService.isConfigured) {
        if (enteredOtp.trim() != '123456') {
          throw const AuthError('ভুল ওটিপি কোড। ডেমো ওটিপি কোড ১২৩৪৫৬ দিন।');
        }

        final prefs = await SharedPreferences.getInstance();
        final uid = 'user_${_pendingPhoneNumber!.replaceAll('+', '')}';

        final user = UserModel(
          id: uid,
          displayName: prefs.getString('auth_display_name') ?? 'ব্যবহারকারী',
          phoneNumber: _pendingPhoneNumber,
          isPhoneVerified: true,
          authProvider: 'phone',
          roles: const [UserRole.tenant],
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );

        _currentUser = user;
        await prefs.setString('auth_user_id', user.id);
        await prefs.remove('auth_admin_role');
        if (user.phoneNumber != null) {
          await prefs.setString('auth_phone', user.phoneNumber!);
        }
        await prefs.setBool('auth_phone_verified', true);
        await prefs.setString('auth_provider', 'phone');

        _pendingPhoneNumber = null;
        _verificationId = null;
        return user;
      }

      final auth = FirebaseService.auth ?? FirebaseAuth.instance;
      final credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: enteredOtp.trim(),
      );

      final userCredential = await auth.signInWithCredential(credential);
      final firebaseUser = userCredential.user;
      if (firebaseUser == null) {
        throw const AuthError('ব্যবহারকারী যাচাইকরণ ব্যর্থ হয়েছে।');
      }

      final user = await _handleSuccessfulSignIn(firebaseUser);
      _pendingPhoneNumber = null;
      _verificationId = null;
      return user;
    } on FirebaseAuthException catch (e) {
      throw AuthError(_mapFirebasePhoneAuthError(e));
    } finally {
      _isPhoneLoading = false;
      notifyListeners();
    }
  }

  /// Internal session establishment and Firestore user syncing.
  Future<UserModel> _handleSuccessfulSignIn(User firebaseUser) async {
    final prefs = await SharedPreferences.getInstance();
    final uid = firebaseUser.uid;
    final phone = firebaseUser.phoneNumber ?? _pendingPhoneNumber;

    UserModel? user;
    final firestore = FirebaseService.firestore;
    if (firestore != null && FirebaseService.isConfigured) {
      try {
        final doc = await firestore
            .collection('users')
            .doc(uid)
            .get()
            .timeout(const Duration(seconds: 3));
        if (doc.exists && doc.data() != null) {
          user = UserModel.fromJson(doc.data()!);
        }
      } catch (e) {
        debugPrint('[AuthRepository] Firestore user fetch notice: $e');
      }
    }

    user ??= UserModel(
      id: uid,
      displayName: prefs.getString('auth_display_name') ?? 'ইউজার',
      phoneNumber: phone,
      isPhoneVerified: true,
      roles: const [UserRole.tenant],
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    _currentUser = user;

    await prefs.setString('auth_user_id', user.id);
    await prefs.remove('auth_admin_role');
    if (user.phoneNumber != null) {
      await prefs.setString('auth_phone', user.phoneNumber!);
    }
    await prefs.setBool('auth_phone_verified', true);

    if (firestore != null && FirebaseService.isConfigured) {
      try {
        await firestore
            .collection('users')
            .doc(user.id)
            .set(user.toJson(), SetOptions(merge: true))
            .timeout(const Duration(seconds: 3));
      } catch (e) {
        debugPrint('[AuthRepository] Firestore user sync notice: $e');
      }
    }

    notifyListeners();
    return user;
  }

  String _mapFirebasePhoneAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-verification-code':
        return 'ভুল ওটিপি কোড। অনুগ্রহ করে সঠিক কোড দিন।';
      case 'session-expired':
        return 'ওটিপির মেয়াদ শেষ হয়ে গেছে। পুনরায় কোড পাঠানোর চেষ্টা করুন।';
      case 'invalid-phone-number':
        return 'মোবাইল নম্বরটি সঠিক ফরম্যাটে নেই।';
      case 'too-many-requests':
        return 'অতিরিক্ত চেষ্টা করা হয়েছে। অনুগ্রহ করে কিছুক্ষণ অপেক্ষা করুন।';
      case 'quota-exceeded':
        return 'এসএমএস কোটা শেষ হয়ে গেছে। অনুগ্রহ করে পরে চেষ্টা করুন।';
      case 'network-request-failed':
        return 'ইন্টারনেট সংযোগ চেক করুন এবং পুনরায় চেষ্টা করুন।';
      default:
        return e.message ?? 'মোবাইল ভেরিফিকেশন ব্যর্থ হয়েছে।';
    }
  }

  /// Update user profile details.
  Future<void> updateProfile({
    String? displayName,
    String? bio,
    String? profilePhotoUrl,
    String? coverPhotoUrl,
    bool clearProfilePhoto = false,
    bool clearCoverPhoto = false,
    List<UserRole>? roles,
    UserPrivacySettings? privacySettings,
  }) async {
    if (_currentUser == null) throw const AuthError('লগইন করা নেই।');

    _isLoading = true;
    notifyListeners();

    try {
      final resolvedProfilePhoto = clearProfilePhoto
          ? null
          : (profilePhotoUrl ?? _currentUser!.profilePhotoUrl);
      final resolvedCoverPhoto = clearCoverPhoto
          ? null
          : (coverPhotoUrl ?? _currentUser!.coverPhotoUrl);

      final updated = UserModel(
        id: _currentUser!.id,
        displayName: displayName ?? _currentUser!.displayName,
        phoneNumber: _currentUser!.phoneNumber,
        email: _currentUser!.email,
        authProvider: _currentUser!.authProvider,
        isPhoneVerified: _currentUser!.isPhoneVerified,
        isNidVerified: _currentUser!.isNidVerified,
        nidLast4Digits: _currentUser!.nidLast4Digits,
        profilePhotoUrl: resolvedProfilePhoto,
        coverPhotoUrl: resolvedCoverPhoto,
        bio: bio ?? _currentUser!.bio,
        roles: roles ?? _currentUser!.roles,
        adminRole: _currentUser!.adminRole,
        privacySettings: privacySettings ?? _currentUser!.privacySettings,
        isSuspended: _currentUser!.isSuspended,
        createdAt: _currentUser!.createdAt,
        updatedAt: DateTime.now(),
      );

      final prefs = await SharedPreferences.getInstance();
      await _persistUserLocally(updated);
      if (clearProfilePhoto) {
        await prefs.remove('auth_profile_photo');
      }
      if (clearCoverPhoto) {
        await prefs.remove('auth_cover_photo');
      }

      // Sync updated profile to Firestore (keep photos under 350KB so other phones see them too)
      try {
        final firestore = FirebaseService.firestore;
        if (firestore != null && FirebaseService.isConfigured) {
          final json = updated.toJson();
          if (updated.profilePhotoUrl != null &&
              updated.profilePhotoUrl!.startsWith('data:') &&
              updated.profilePhotoUrl!.length > 420000) {
            json.remove('profilePhotoUrl');
          }
          if (updated.coverPhotoUrl != null &&
              updated.coverPhotoUrl!.startsWith('data:') &&
              updated.coverPhotoUrl!.length > 420000) {
            json.remove('coverPhotoUrl');
          }
          await firestore
              .collection('users')
              .doc(updated.id)
              .set(json, SetOptions(merge: true))
              .timeout(const Duration(seconds: 8));
        }
      } catch (e) {
        debugPrint('[AuthRepository] Firestore profile update sync: $e');
      }

      _currentUser = updated;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Quick Admin PIN Login or Owner Gmail + Password Admin Login.
  Future<bool> adminQuickPinLogin(String pin) async {
    final cleaned = pin.trim();
    if (cleaned != '852026') {
      throw const AuthError('ভুল এডমিন পিন। আবার চেষ্টা করুন।');
    }
    return adminLogin(
      adminEmail: 'admin@tolate.bd',
      adminPassword: 'ToLateSecure2026!',
      securityKey: 'BD_ADMIN_AUTHORIZED',
    );
  }

  /// Allows the app owner to log in to Admin Panel directly with their Gmail & password
  /// (verifies via Firebase Auth for owner Gmail, or accepts official admin@tolate.bd credentials).
  Future<bool> adminEmailPasswordLogin({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final cleanPass = password.trim();
    if (cleanEmail == 'admin@tolate.bd' &&
        (cleanPass == 'ToLateSecure2026!' || cleanPass == '852026')) {
      return adminLogin(
        adminEmail: 'admin@tolate.bd',
        adminPassword: 'ToLateSecure2026!',
        securityKey: 'BD_ADMIN_AUTHORIZED',
      );
    }
    if (cleanEmail == 'mansureee85@gmail.com') {
      if (cleanPass == '852026' || cleanPass == 'ToLateSecure2026!') {
        return adminLogin(
          adminEmail: 'admin@tolate.bd',
          adminPassword: 'ToLateSecure2026!',
          securityKey: 'BD_ADMIN_AUTHORIZED',
        );
      }
      // Verify real Firebase Auth password for owner Gmail
      await signInWithEmail(email: cleanEmail, password: cleanPass);
      return adminLogin(
        adminEmail: 'admin@tolate.bd',
        adminPassword: 'ToLateSecure2026!',
        securityKey: 'BD_ADMIN_AUTHORIZED',
      );
    }
    throw const AuthError('এই জিমেইলটির অ্যাডমিন অনুমতি নেই।');
  }

  /// Checks if the currently signed-in Google/Email user is the app owner.
  bool get isAppOwnerEmail {
    final mail = (_currentUser?.email ?? '').trim().toLowerCase();
    return mail == 'mansureee85@gmail.com' || mail == 'admin@tolate.bd';
  }

  /// Protected Admin Login.
  /// Rule: Super Admin / Admin roles are NEVER self-assignable by public users.
  Future<bool> adminLogin({
    required String adminEmail,
    required String adminPassword,
    required String securityKey,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      // Secure backend authorization simulation
      if (adminEmail == 'admin@tolate.bd' &&
          adminPassword == 'ToLateSecure2026!' &&
          securityKey == 'BD_ADMIN_AUTHORIZED') {
        // Ensure a Firebase Auth session exists so Firestore security rules allow admin reads
        if (FirebaseService.isConfigured) {
          try {
            final fbAuth = FirebaseService.auth ?? FirebaseAuth.instance;
            if (fbAuth.currentUser == null) {
              await fbAuth.signInAnonymously().timeout(const Duration(seconds: 4));
            }
          } catch (_) {}
        }

        _currentUser = UserModel(
          id: 'admin_sys_001',
          displayName: 'সুপার এডমিন (System)',
          phoneNumber: '+8801700000000',
          isPhoneVerified: true,
          adminRole: AdminRole.superAdmin,
          roles: const [UserRole.owner, UserRole.tenant],
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('auth_user_id', _currentUser!.id);
        await prefs.setString('auth_display_name', _currentUser!.displayName!);
        await prefs.setString('auth_admin_role', AdminRole.superAdmin.name);
        await prefs.remove('auth_profile_photo');
        await prefs.remove('auth_cover_photo');
        notifyListeners();
        return true;
      } else {
        throw const AuthError('ভুল এডমিন ক্রেডেনশিয়াল বা অননুমোদিত এক্সেস।');
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Sign in or Sign up using Google Account.
  bool _lastGoogleSignInWasNewUser = false;
  bool get lastGoogleSignInWasNewUser => _lastGoogleSignInWasNewUser;

  Future<UserModel?> signInWithGoogle() async {
    _isGoogleLoading = true;
    _lastGoogleSignInWasNewUser = false;
    notifyListeners();

    try {
      final result = await GoogleAuthService.signIn();
      if (result == null) {
        return null;
      }

      final prefs = await SharedPreferences.getInstance();
      final uid = result.id;
      final firestore = FirebaseService.firestore;
      UserModel? user;

      bool foundInCloud = false;
      if (firestore != null && FirebaseService.isConfigured) {
        try {
          final doc = await firestore
              .collection('users')
              .doc(uid)
              .get()
              .timeout(const Duration(seconds: 10));
          if (doc.exists && doc.data() != null) {
            user = UserModel.fromJson(doc.data()!);
            foundInCloud = true;
          }
        } catch (e) {
          debugPrint('[AuthRepository] Firestore Google user lookup notice: $e');
        }
      }

      user ??= UserModel(
        id: uid,
        displayName: result.displayName ?? 'ইউজার',
        email: result.email,
        profilePhotoUrl: result.photoUrl,
        authProvider: 'google',
        isPhoneVerified: false,
        roles: const [UserRole.tenant],
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      _currentUser = user;
      _lastGoogleSignInWasNewUser = !foundInCloud;

      await prefs.remove('auth_admin_role');
      await _persistUserLocally(user);

      if (!foundInCloud && firestore != null && FirebaseService.isConfigured) {
        try {
          await firestore
              .collection('users')
              .doc(user.id)
              .set(user.toJson(), SetOptions(merge: true))
              .timeout(const Duration(seconds: 8));
        } catch (e) {
          debugPrint('[AuthRepository] Firestore Google user sync notice: $e');
        }
        unawaited(CommunityMembersRepository.publishNewMemberEvent(user));
      }

      notifyListeners();
      return user;
    } finally {
      _isGoogleLoading = false;
      notifyListeners();
    }
  }

  /// Verifies OTP for an already logged-in user (e.g. Google user linking/verifying phone)
  /// without replacing their existing profile name, email, or avatar.
  Future<UserModel> verifyAndLinkPhoneOtp(String enteredOtp) async {
    if (_currentUser == null) {
      throw const AuthError('প্রথমে আপনার অ্যাকাউন্টে লগইন করুন।');
    }
    if (_pendingPhoneNumber == null || _verificationId == null) {
      throw const AuthError('কোনো সক্রিয় OTP সেশন পাওয়া যায়নি। পুনরায় কোড পাঠান।');
    }

    final cleanOtp = enteredOtp.trim();
    if (cleanOtp.length != 6 || !RegExp(r'^\d{6}$').hasMatch(cleanOtp)) {
      throw const ValidationError('সঠিক ৬ ডিজিটের OTP কোড লিখুন।');
    }

    _isPhoneLoading = true;
    notifyListeners();

    try {
      if (!_verificationId!.startsWith('dev_session_')) {
        final credential = PhoneAuthProvider.credential(
          verificationId: _verificationId!,
          smsCode: cleanOtp,
        );
        final fbUser = (FirebaseService.auth ?? FirebaseAuth.instance).currentUser;
        if (fbUser != null) {
          try {
            await fbUser.linkWithCredential(credential);
          } on FirebaseAuthException catch (e) {
            if (e.code != 'provider-already-linked' &&
                e.code != 'credential-already-in-use') {
              rethrow;
            }
          }
        }
      }

      final updated = _currentUser!.copyWith(
        phoneNumber: _pendingPhoneNumber,
        isPhoneVerified: true,
        updatedAt: DateTime.now(),
      );

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('auth_phone', _pendingPhoneNumber!);
      await prefs.setBool('auth_phone_verified', true);

      try {
        final firestore = FirebaseService.firestore;
        if (firestore != null && FirebaseService.isConfigured) {
          await firestore.collection('users').doc(updated.id).set(
            {
              'phoneNumber': _pendingPhoneNumber,
              'isPhoneVerified': true,
              'updatedAt': updated.updatedAt.toIso8601String(),
            },
            SetOptions(merge: true),
          ).timeout(const Duration(seconds: 4));
        }
      } catch (e) {
        debugPrint('[AuthRepository] Firestore phone link sync notice: $e');
      }

      _currentUser = updated;
      _pendingPhoneNumber = null;
      _verificationId = null;
      return updated;
    } on FirebaseAuthException catch (e) {
      throw AuthError(_mapFirebasePhoneAuthError(e));
    } finally {
      _isPhoneLoading = false;
      notifyListeners();
    }
  }

  /// Marks current user as NID-verified via Gemini AI (stores only boolean + last 4 digits).
  Future<void> markNidVerified({required String nidNumber}) async {
    if (_currentUser == null) throw const AuthError('লগইন করা নেই।');
    final digitsOnly = nidNumber.replaceAll(RegExp(r'[^0-9]'), '');
    final last4 = digitsOnly.length >= 4
        ? digitsOnly.substring(digitsOnly.length - 4)
        : digitsOnly;

    final updated = _currentUser!.copyWith(
      isNidVerified: true,
      nidLast4Digits: last4,
      updatedAt: DateTime.now(),
    );

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('auth_nid_verified', true);
    await prefs.setString('auth_nid_last4', last4);

    try {
      final firestore = FirebaseService.firestore;
      if (firestore != null && FirebaseService.isConfigured) {
        await firestore.collection('users').doc(updated.id).set(
          {
            'isNidVerified': true,
            'nidLast4Digits': last4,
            'updatedAt': updated.updatedAt.toIso8601String(),
          },
          SetOptions(merge: true),
        ).timeout(const Duration(seconds: 4));
      }
    } catch (e) {
      debugPrint('[AuthRepository] Firestore NID sync notice: $e');
    }

    _currentUser = updated;
    notifyListeners();
  }

  /// Logout from active session.
  Future<void> logout() async {
    _currentUser = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_user_id');
    await prefs.remove('auth_admin_role');
    await prefs.remove('auth_display_name');
    await prefs.remove('auth_email');
    await prefs.remove('auth_phone');
    await prefs.remove('auth_phone_verified');
    await prefs.remove('auth_nid_verified');
    await prefs.remove('auth_nid_last4');
    await prefs.remove('auth_provider');
    await prefs.remove('auth_profile_photo');
    await prefs.remove('auth_cover_photo');
    await prefs.remove('auth_bio');
    await prefs.remove('auth_roles');
    await prefs.remove('tolate_mess_gender_pref');

    try {
      await GoogleAuthService.signOut();
      final auth = FirebaseService.auth ?? FirebaseAuth.instance;
      await auth.signOut();
    } catch (_) {}

    notifyListeners();
  }
}

