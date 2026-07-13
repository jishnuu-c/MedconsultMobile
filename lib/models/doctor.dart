class Doctor {
  final String id;
  final String name;
  final String? department;
  final String? specialization;
  final List<String> subSpecialities;
  final String? licenseNumber;
  final String? licenseAuthority;
  final int? yearsExperience;
  final String? hospitalAffiliation;
  final List<String> languagesSpoken;
  final double? consultationFee;
  final String? bio;
  final String? profilePhotoUrl;
  final String? doctorCode;

  Doctor({
    required this.id,
    required this.name,
    this.department,
    this.specialization,
    this.subSpecialities = const [],
    this.licenseNumber,
    this.licenseAuthority,
    this.yearsExperience,
    this.hospitalAffiliation,
    this.languagesSpoken = const [],
    this.consultationFee,
    this.bio,
    this.profilePhotoUrl,
    this.doctorCode,
  });

  Doctor copyWith({
    String? id,
    String? name,
    String? department,
    String? specialization,
    List<String>? subSpecialities,
    String? licenseNumber,
    String? licenseAuthority,
    int? yearsExperience,
    String? hospitalAffiliation,
    List<String>? languagesSpoken,
    double? consultationFee,
    String? bio,
    String? profilePhotoUrl,
    String? doctorCode,
  }) {
    return Doctor(
      id: id ?? this.id,
      name: name ?? this.name,
      department: department ?? this.department,
      specialization: specialization ?? this.specialization,
      subSpecialities: subSpecialities ?? this.subSpecialities,
      licenseNumber: licenseNumber ?? this.licenseNumber,
      licenseAuthority: licenseAuthority ?? this.licenseAuthority,
      yearsExperience: yearsExperience ?? this.yearsExperience,
      hospitalAffiliation: hospitalAffiliation ?? this.hospitalAffiliation,
      languagesSpoken: languagesSpoken ?? this.languagesSpoken,
      consultationFee: consultationFee ?? this.consultationFee,
      bio: bio ?? this.bio,
      profilePhotoUrl: profilePhotoUrl ?? this.profilePhotoUrl,
      doctorCode: doctorCode ?? this.doctorCode,
    );
  }

  factory Doctor.fromJson(Map<String, dynamic> json) {
    return Doctor(
      id: json['id'] as String? ?? json['doctorId'] as String? ?? '',
      name: json['name'] as String? ?? '',
      department: json['department'] as String?,
      specialization: json['specialization'] as String? ?? json['speciality'] as String?,
      subSpecialities: (json['subSpecialities'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      licenseNumber: json['licenseNumber'] as String?,
      licenseAuthority: json['licenseAuthority'] as String?,
      yearsExperience: json['yearsExperience'] is num
          ? (json['yearsExperience'] as num).toInt()
          : null,
      hospitalAffiliation: json['hospitalAffiliation'] as String?,
      languagesSpoken: (json['languagesSpoken'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      consultationFee: json['consultationFee'] is num
          ? (json['consultationFee'] as num).toDouble()
          : null,
      bio: json['bio'] as String?,
      profilePhotoUrl: json['profilePhotoUrl'] as String?,
      doctorCode: json['doctorCode'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'department': department,
      'specialization': specialization,
      'subSpecialities': subSpecialities,
      'licenseNumber': licenseNumber,
      'licenseAuthority': licenseAuthority,
      'yearsExperience': yearsExperience,
      'hospitalAffiliation': hospitalAffiliation,
      'languagesSpoken': languagesSpoken,
      'consultationFee': consultationFee,
      'bio': bio,
      'profilePhotoUrl': profilePhotoUrl,
      'doctorCode': doctorCode,
    };
  }
}
