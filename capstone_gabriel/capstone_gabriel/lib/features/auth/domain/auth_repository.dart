class AuthUser {
  final String uid;
  final String email;
  final String username;
  const AuthUser({required this.uid, required this.email, required this.username});
}

class AuthFailure implements Exception {
  final String message;
  const AuthFailure(this.message);
  @override
  String toString() => message;
}

abstract class AuthRepository {
  Stream<AuthUser?> userChanges();
  AuthUser? get currentUser;
  Future<void> signIn({required String identifier, required String password});
  Future<void> register({
    required String username,
    required String email,
    required String password,
  });
  Future<void> sendPasswordReset(String email);
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });
  Future<void> signOut();
}