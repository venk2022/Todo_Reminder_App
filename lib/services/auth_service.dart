import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user.dart';

class AuthService {
  final _supabase = Supabase.instance.client;
  late final GoogleSignIn _googleSignIn;

  AuthService() {
    _googleSignIn = GoogleSignIn.instance;
  }

  Future<void> _initializeGoogleSignIn() async {
    await _googleSignIn.initialize(
      clientId:
          '972527957189-9dei2j8ka2s0nhupqls1b9dqfhonbmqe.apps.googleusercontent.com',
      serverClientId:
          '972527957189-lgvu8p99h08o5qahcvdm3djiklhrp06n.apps.googleusercontent.com',
    );
  }

  AppUser? get currentUser {
    final user = _supabase.auth.currentUser;
    if (user == null) return null;

    return AppUser(
      id: user.id,
      email: user.email ?? '',
      name:
          user.userMetadata?['full_name'] ??
          user.userMetadata?['name'] ??
          'User',
      avatarUrl:
          user.userMetadata?['avatar_url'] ?? user.userMetadata?['picture'],
    );
  }

  Future<AppUser?> signInWithGoogle() async {
    try {
      // Sign out first to ensure clean state
      await _googleSignIn.signOut();

      // Initialize Google Sign-In if needed
      await _initializeGoogleSignIn();

      // Authenticate with Google using the correct method
      final GoogleSignInAccount? googleUser =
          await _googleSignIn.authenticate();
      if (googleUser == null) {
        print('Google Sign In cancelled by user');
        return null;
      }

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      if (googleAuth.idToken == null) {
        throw Exception('No ID Token received from Google');
      }

      // Sign in to Supabase with Google ID token
      final AuthResponse response = await _supabase.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: googleAuth.idToken!,
      );

      if (response.user == null) {
        throw Exception('Failed to authenticate with Supabase');
      }

      // Update user metadata if needed
      await _updateUserProfile(googleUser);

      print('Successfully signed in: ${response.user!.email}');
      return currentUser;
    } catch (e) {
      print('Google Sign In Error: $e');
      await _googleSignIn.signOut(); // Clean up on error
      rethrow;
    }
  }

  Future<void> _updateUserProfile(GoogleSignInAccount googleUser) async {
    try {
      final updates = {
        'full_name': googleUser.displayName,
        'avatar_url': googleUser.photoUrl,
      };

      await _supabase.auth.updateUser(UserAttributes(data: updates));
    } catch (e) {
      print('Failed to update user profile: $e');
      // Don't throw error as this is not critical
    }
  }

  Future<void> signOut() async {
    try {
      await Future.wait([_googleSignIn.signOut(), _supabase.auth.signOut()]);
      print('Successfully signed out');
    } catch (e) {
      print('Sign out error: $e');
      // Force sign out even if there's an error
      await _supabase.auth.signOut();
    }
  }

  Stream<AuthState> get authStateChanges => _supabase.auth.onAuthStateChange;

  bool get isSignedIn => _supabase.auth.currentUser != null;
}
