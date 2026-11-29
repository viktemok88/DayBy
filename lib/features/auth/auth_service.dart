import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'mastodon_auth.dart';

enum AuthState { connecting, local, ready }

class PhoneChallenge {
  const PhoneChallenge(this.confirm);
  final Future<void> Function(String code) confirm;
}

class AuthService extends ChangeNotifier {
  AuthService() {
    unawaited(_initialize());
  }

  static const _googleClientId = String.fromEnvironment(
    'DAYBY_GOOGLE_WEB_CLIENT_ID',
  );
  static const _enableGoogle = bool.fromEnvironment('DAYBY_ENABLE_GOOGLE');
  static const _enableFacebook = bool.fromEnvironment('DAYBY_ENABLE_FACEBOOK');
  static const _enablePhone = bool.fromEnvironment('DAYBY_ENABLE_PHONE');
  static const _emulatorHost = String.fromEnvironment(
    'DAYBY_AUTH_EMULATOR_HOST',
  );
  static const _emulatorPort = int.fromEnvironment(
    'DAYBY_AUTH_EMULATOR_PORT',
    defaultValue: 9099,
  );

  FirebaseAuth? _firebase;
  StreamSubscription<User?>? _subscription;
  AuthState _state = AuthState.connecting;
  User? _user;
  bool _disposed = false;
  Future<void>? _googleInitialization;
  final mastodon = MastodonAuth();
  MastodonProfile? socialProfile;
  bool get signedIn => user != null || socialProfile != null;

  Future<void> completeSocialLogin(
    MastodonChallenge challenge,
    String code,
  ) async {
    socialProfile = await mastodon.complete(challenge, code);
    if (!_disposed) notifyListeners();
  }

  AuthState get state => _state;
  User? get user => _user;
  bool get googleEnabled =>
      _state == AuthState.ready &&
      _enableGoogle &&
      (kIsWeb || _googleClientId.isNotEmpty);
  bool get facebookEnabled => _state == AuthState.ready && _enableFacebook;
  bool get phoneEnabled => _state == AuthState.ready && _enablePhone;

  Future<void> _initialize() async {
    try {
      socialProfile = await mastodon.restore();
    } catch (_) {
      // The local planner remains available offline.
    }
    if (_disposed) return;
    final options = _options();
    if (options == null) {
      _state = AuthState.local;
      notifyListeners();
      return;
    }
    try {
      final app = await Firebase.initializeApp(options: options);
      final firebase = FirebaseAuth.instanceFor(app: app);
      if (kDebugMode && _emulatorHost.isNotEmpty) {
        await firebase.useAuthEmulator(
          _emulatorHost,
          _emulatorPort,
          automaticHostMapping: false,
        );
      }
      if (_disposed) return;
      _firebase = firebase;
      _user = firebase.currentUser;
      _subscription = firebase.userChanges().listen((value) {
        _user = value;
        if (!_disposed) notifyListeners();
      });
      _state = AuthState.ready;
    } catch (_) {
      _state = AuthState.local;
    }
    if (!_disposed) notifyListeners();
  }

  FirebaseAuth get _auth =>
      _firebase ?? (throw StateError('Firebase is unavailable'));

  Future<void> signIn(String email, String password) async {
    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<bool> register(String name, String email, String password) async {
    final result = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    try {
      await result.user!.updateDisplayName(name.trim());
      return true;
    } on FirebaseAuthException {
      // The account exists even if this separate profile update fails.
      return false;
    }
  }

  Future<void> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (error) {
      if (error.code != 'user-not-found') rethrow;
    }
  }

  Future<void> updateDisplayName(String name) async {
    final current =
        _auth.currentUser ?? (throw StateError('No signed-in user'));
    await current.updateDisplayName(name.trim());
  }

  Future<void> signInGoogle() async {
    if (!googleEnabled) throw StateError('Google sign-in is unavailable');
    if (kIsWeb) {
      await _auth.signInWithPopup(GoogleAuthProvider());
      return;
    }
    final google = GoogleSignIn.instance;
    await (_googleInitialization ??= google.initialize(
      serverClientId: _googleClientId,
    ));
    final account = await google.authenticate();
    final token = account.authentication.idToken;
    if (token == null) throw StateError('Google did not return an ID token');
    await _auth.signInWithCredential(
      GoogleAuthProvider.credential(idToken: token),
    );
  }

  Future<void> signInFacebook() async {
    if (!facebookEnabled) throw StateError('Facebook sign-in is unavailable');
    if (kIsWeb) {
      await _auth.signInWithPopup(FacebookAuthProvider()..addScope('email'));
      return;
    }
    final result = await FacebookAuth.instance.login(
      permissions: ['email', 'public_profile'],
    );
    if (result.status == LoginStatus.cancelled) {
      throw FirebaseAuthException(code: 'popup-closed-by-user');
    }
    final token = result.accessToken;
    if (result.status != LoginStatus.success || token == null) {
      throw StateError('Facebook sign-in failed');
    }
    await _auth.signInWithCredential(
      FacebookAuthProvider.credential(token.tokenString),
    );
  }

  Future<PhoneChallenge?> requestPhoneCode(
    String phone, {
    required bool Function() isActive,
  }) async {
    if (!phoneEnabled) throw StateError('Phone sign-in is unavailable');
    if (kIsWeb) {
      final confirmation = await _auth.signInWithPhoneNumber(phone);
      return PhoneChallenge((code) async {
        await confirmation.confirm(code);
      });
    }

    final result = Completer<PhoneChallenge?>();
    final completion = result.future;
    void ready(String verificationId) {
      if (result.isCompleted) return;
      result.complete(
        PhoneChallenge((code) async {
          await _auth.signInWithCredential(
            PhoneAuthProvider.credential(
              verificationId: verificationId,
              smsCode: code,
            ),
          );
        }),
      );
    }

    final verification = _auth.verifyPhoneNumber(
      phoneNumber: phone,
      verificationCompleted: (credential) async {
        if (result.isCompleted || !isActive()) return;
        try {
          await _auth.signInWithCredential(credential);
          if (!result.isCompleted) result.complete(null);
        } catch (error, stack) {
          if (!result.isCompleted) result.completeError(error, stack);
        }
      },
      verificationFailed: (error) {
        if (!result.isCompleted) result.completeError(error);
      },
      codeSent: (verificationId, _) => ready(verificationId),
      codeAutoRetrievalTimeout: ready,
    );
    unawaited(
      verification.then<void>(
        (_) {},
        onError: (Object error, StackTrace stack) {
          if (!result.isCompleted) result.completeError(error, stack);
        },
      ),
    );
    return completion.timeout(const Duration(seconds: 75));
  }

  Future<void> signOut() async {
    if (socialProfile != null) {
      await mastodon.signOut();
      socialProfile = null;
      if (!_disposed) notifyListeners();
      if (user == null) return;
    }
    final providers = user?.providerData
        .map((provider) => provider.providerId)
        .toSet();
    await _auth.signOut();
    if (kIsWeb || providers == null) return;
    try {
      if (providers.contains('google.com') && _googleInitialization != null) {
        await GoogleSignIn.instance.signOut();
      }
      if (providers.contains('facebook.com') && facebookEnabled) {
        await FacebookAuth.instance.logOut();
      }
    } catch (_) {
      // The Firebase session is already closed.
    }
  }

  @override
  void dispose() {
    _disposed = true;
    mastodon.dispose();
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  static FirebaseOptions? _options() {
    const projectId = String.fromEnvironment('DAYBY_FIREBASE_PROJECT_ID');
    const sender = String.fromEnvironment('DAYBY_FIREBASE_SENDER_ID');
    const authDomain = String.fromEnvironment('DAYBY_FIREBASE_AUTH_DOMAIN');
    const webId = String.fromEnvironment('DAYBY_FIREBASE_WEB_APP_ID');
    const webKey = String.fromEnvironment('DAYBY_FIREBASE_WEB_API_KEY');
    const androidId = String.fromEnvironment('DAYBY_FIREBASE_ANDROID_APP_ID');
    const androidKey = String.fromEnvironment('DAYBY_FIREBASE_ANDROID_API_KEY');
    final appId = kIsWeb ? webId : androidId;
    final apiKey = kIsWeb ? webKey : androidKey;
    if ([projectId, sender, appId, apiKey].any((value) => value.isEmpty)) {
      return null;
    }
    return FirebaseOptions(
      apiKey: apiKey,
      appId: appId,
      messagingSenderId: sender,
      projectId: projectId,
      authDomain: kIsWeb
          ? (authDomain.isEmpty ? '$projectId.firebaseapp.com' : authDomain)
          : null,
    );
  }
}
