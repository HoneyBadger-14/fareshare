/// Authentication stays behind this interface until a mobile provider and
/// Spring Boot token verification have been validated together.
abstract interface class AuthRepository {
  Future<SignedInUser> signInWithEmail(String email, String password);

  Future<SignedInUser> signInWithGoogle();
}

class SignedInUser {
  const SignedInUser({required this.email, required this.isPreview});

  final String email;
  final bool isPreview;
}

class AuthNotConfigured implements Exception {
  const AuthNotConfigured();
}

class UnconfiguredAuthRepository implements AuthRepository {
  const UnconfiguredAuthRepository();

  @override
  Future<SignedInUser> signInWithEmail(String email, String password) async {
    throw const AuthNotConfigured();
  }

  @override
  Future<SignedInUser> signInWithGoogle() async {
    throw const AuthNotConfigured();
  }
}

/// For visual testing only. This never calls the API or verifies credentials.
class PreviewAuthRepository implements AuthRepository {
  const PreviewAuthRepository();

  @override
  Future<SignedInUser> signInWithEmail(String email, String password) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    return SignedInUser(email: email, isPreview: true);
  }

  @override
  Future<SignedInUser> signInWithGoogle() async {
    throw const AuthNotConfigured();
  }
}

/// Uses the backend's X-Dev-Email identity in its local profile only.
/// This does not verify ownership of the email address.
class LocalDevAuthRepository implements AuthRepository {
  const LocalDevAuthRepository();

  @override
  Future<SignedInUser> signInWithEmail(String email, String password) async =>
      SignedInUser(email: email, isPreview: false);

  @override
  Future<SignedInUser> signInWithGoogle() async =>
      throw const AuthNotConfigured();
}
