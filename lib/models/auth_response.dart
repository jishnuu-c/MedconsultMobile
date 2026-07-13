class AuthResponse {
  final String token;

  AuthResponse({
    required this.token,
  });

  AuthResponse copyWith({
    String? token,
  }) {
    return AuthResponse(
      token: token ?? this.token,
    );
  }

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    return AuthResponse(
      token: json['token'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'token': token,
    };
  }
}
