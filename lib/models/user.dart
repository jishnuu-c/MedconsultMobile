class UserDetails {
  final String id;
  final String email;
  final String role;
  final String fullName;
  final String phone;
  final String language;
  final String profilePhoto;
  final String? patientId;
  final String? doctorId;

  UserDetails({
    required this.id,
    required this.email,
    required this.role,
    required this.fullName,
    required this.phone,
    required this.language,
    required this.profilePhoto,
    this.patientId,
    this.doctorId,
  });

  UserDetails copyWith({
    String? id,
    String? email,
    String? role,
    String? fullName,
    String? phone,
    String? language,
    String? profilePhoto,
    String? patientId,
    String? doctorId,
  }) {
    return UserDetails(
      id: id ?? this.id,
      email: email ?? this.email,
      role: role ?? this.role,
      fullName: fullName ?? this.fullName,
      phone: phone ?? this.phone,
      language: language ?? this.language,
      profilePhoto: profilePhoto ?? this.profilePhoto,
      patientId: patientId ?? this.patientId,
      doctorId: doctorId ?? this.doctorId,
    );
  }

  factory UserDetails.fromJson(Map<String, dynamic> json) {
    return UserDetails(
      id: json['id'] as String? ?? '',
      email: json['email'] as String? ?? '',
      role: json['role'] as String? ?? '',
      fullName: json['fullName'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      language: json['language'] as String? ?? '',
      profilePhoto: json['profilePhoto'] as String? ?? '',
      patientId: json['patientId'] as String?,
      doctorId: json['doctorId'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'role': role,
      'fullName': fullName,
      'phone': phone,
      'language': language,
      'profilePhoto': profilePhoto,
      'patientId': patientId,
      'doctorId': doctorId,
    };
  }
}
