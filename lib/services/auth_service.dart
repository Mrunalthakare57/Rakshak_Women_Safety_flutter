import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/user_model.dart';

/// Authentication service using Supabase Auth (free).
class AuthService extends ChangeNotifier {
  final SupabaseClient _client = Supabase.instance.client;

  User? get currentUser => _client.auth.currentUser;
  bool get isLoggedIn => currentUser != null;
  String? get uid => currentUser?.id;

  /// Sign up with email and password.
  /// Uses `emailRedirectTo: null` and auto-signs in afterwards so the user
  /// doesn't have to wait for email confirmation (good for prototypes).
  Future<AuthResponse> signUpWithEmail({
    required String email,
    required String password,
  }) async {
    final response = await _client.auth.signUp(
      email: email,
      password: password,
    );

    // If Supabase returned a user but no session (email confirmation required),
    // immediately sign-in to get a session for RLS to work.
    if (response.user != null && response.session == null) {
      debugPrint('[Auth] No session after signup — attempting auto sign-in...');
      try {
        final signInResponse = await _client.auth.signInWithPassword(
          email: email,
          password: password,
        );
        notifyListeners();
        return signInResponse;
      } catch (e) {
        debugPrint('[Auth] Auto sign-in failed: $e');
        // Still return original response — user was created
      }
    }

    notifyListeners();
    return response;
  }

  /// Sign in with email and password
  Future<AuthResponse> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final response = await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );
    notifyListeners();
    return response;
  }

  /// Send OTP to phone number
  Future<void> sendPhoneOtp(String phone) async {
    await _client.auth.signInWithOtp(phone: phone);
  }

  /// Verify phone OTP
  Future<AuthResponse> verifyPhoneOtp({
    required String phone,
    required String otp,
  }) async {
    final response = await _client.auth.verifyOTP(
      phone: phone,
      token: otp,
      type: OtpType.sms,
    );
    notifyListeners();
    return response;
  }

  /// Send OTP to email
  Future<void> sendEmailOtp(String email) async {
    await _client.auth.signInWithOtp(email: email);
  }

  /// Verify email OTP
  Future<AuthResponse> verifyEmailOtp({
    required String email,
    required String otp,
  }) async {
    final response = await _client.auth.verifyOTP(
      email: email,
      token: otp,
      type: OtpType.email,
    );
    notifyListeners();
    return response;
  }

  /// Sign out
  Future<void> signOut() async {
    await _client.auth.signOut();
    notifyListeners();
  }

  /// Listen to auth state changes
  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  /// Get user profile from the 'users' table
  Future<UserModel?> getUserProfile() async {
    if (uid == null) return null;
    try {
      final data = await _client
          .from('users')
          .select()
          .eq('uid', uid!)
          .maybeSingle();
      if (data != null) {
        return UserModel.fromMap(data);
      }
      return null;
    } catch (e) {
      debugPrint('Error getting user profile: $e');
      return null;
    }
  }
}
