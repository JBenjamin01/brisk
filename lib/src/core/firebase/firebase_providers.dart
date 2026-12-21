import 'package:brisk/src/core/firebase/auth_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final firestoreProvider = Provider<FirebaseFirestore>(
  (ref) => FirebaseFirestore.instance,
);

final authServiceProvider = Provider<AuthService>(
  (ref) => AuthService(FirebaseAuth.instance),
);

/// Anonymous user id of this device, signing in on first use.
///
/// Failures are not retried automatically: the startup screen offers a retry
/// button instead of spinning forever while offline.
final currentUidProvider = FutureProvider<String>(
  (ref) => ref.watch(authServiceProvider).ensureSignedIn(),
  retry: noRetry,
);

/// Retry policy that never retries.
Duration? noRetry(int retryCount, Object error) => null;
