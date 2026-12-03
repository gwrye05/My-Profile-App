import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/config/config_provider.dart';
import '../data/firebase_auth_repository.dart';
import '../domain/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return FirebaseAuthRepository(FirebaseAuth.instance, ref.watch(appConfigProvider));
});

final authStateProvider = StreamProvider<AuthUser?>(
  (ref) => ref.watch(authRepositoryProvider).userChanges(),
);

/// Username shown in the app bar chip and drawer on every screen.
final displayNameProvider = Provider<String>(
  (ref) => ref.watch(authStateProvider).valueOrNull?.username ?? '',
);

final authControllerProvider = Provider<AuthController>((ref) => AuthController(ref));

class AuthController {
  final Ref _ref;
  AuthController(this._ref);

  AuthRepository get _repo => _ref.read(authRepositoryProvider);

  Future<void> signIn(String identifier, String password) =>
      _repo.signIn(identifier: identifier, password: password);

  Future<void> register(String username, String email, String password) =>
      _repo.register(username: username, email: email, password: password);

  Future<void> sendPasswordReset(String email) => _repo.sendPasswordReset(email);

  Future<void> changePassword(String current, String next) =>
      _repo.changePassword(currentPassword: current, newPassword: next);

  /// Ends the session and removes session data from temporary storage.
  Future<void> signOut() async {
    await _repo.signOut();
    await const FlutterSecureStorage().deleteAll();
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    // Later: ref.invalidate() the user-scoped event/photo providers here,
    // and clear or filter the SQLite rows by userId.
  }
}