import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:lunch_roulette/firebase_options.dart';
import 'package:lunch_roulette/features/group_entry/domain/group_repository.dart';

enum PushInitializationResult { unsupportedPlatform, notConfigured, ready }

class PushNotificationService {
  StreamSubscription<String>? _tokenSubscription;
  String? _currentToken;

  Future<PushInitializationResult> initialize(
    GroupRepository repository,
  ) async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return PushInitializationResult.unsupportedPlatform;
    }

    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      }
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        return PushInitializationResult.ready;
      }

      await _tokenSubscription?.cancel();
      // The Admin SDK sender requires an FCM registration token, not a Firebase
      // Installation ID.
      // ignore: deprecated_member_use
      _currentToken = await messaging.getToken();
      if (_currentToken != null) {
        await repository.registerPushToken(
          token: _currentToken!,
          platform: defaultTargetPlatform == TargetPlatform.android
              ? 'android'
              : 'ios',
        );
      }

      // ignore: deprecated_member_use
      _tokenSubscription = messaging.onTokenRefresh.listen(
        (token) {
          _currentToken = token;
          unawaited(
            _registerToken(repository, token).catchError((Object error) {
              debugPrint('Push token registration failed: $error');
            }),
          );
        },
        onError: (Object error) {
          debugPrint('Push token refresh failed: $error');
        },
      );
      await messaging.register();
      return PushInitializationResult.ready;
    } on FirebaseException catch (error) {
      if (error.code == 'core/not-initialized' || error.code == 'core/no-app') {
        return PushInitializationResult.notConfigured;
      }
      rethrow;
    }
  }

  Future<void> unregister(GroupRepository repository) async {
    await _tokenSubscription?.cancel();
    _tokenSubscription = null;
    final token = _currentToken;
    if (token != null) {
      await repository.removePushToken(token);
      _currentToken = null;
    }
  }

  Future<void> _registerToken(GroupRepository repository, String token) async {
    await repository.registerPushToken(
      token: token,
      platform: defaultTargetPlatform == TargetPlatform.android
          ? 'android'
          : 'ios',
    );
  }
}
