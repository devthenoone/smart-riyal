import 'user_model.dart';

/// Response returned by `/auth/login`, `/auth/register`, `/auth/google`, etc.
class AuthResponse {
  const AuthResponse({
    required this.token,
    required this.userId,
    this.user,
  });

  final String token;
  final String userId;

  /// May be null for endpoints that only return token + user_id.
  final UserModel? user;

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    return AuthResponse(
      token: (json['token'] ?? json['access_token'] ?? '').toString(),
      userId: (json['user_id'] ?? json['userId'] ?? '').toString(),
      user: json['user'] != null
          ? UserModel.fromJson(json['user'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'token': token,
      'user_id': userId,
      if (user != null) 'user': user!.toJson(),
    };
  }

  @override
  String toString() => 'AuthResponse(userId: $userId)';
}
