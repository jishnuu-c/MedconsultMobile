class Patient {
  final String patientId;
  final String fullName;
  final String? patientCode;
  final String? dateOfBirth;
  final String? gender;
  final String? bloodType;
  final String? nationalId;
  final String? medicalHistory;
  final List<String> allergies;
  final List<String> chronicConditions;
  final String? insuranceProvider;
  final String? insurancePolicyNo;
  final String? insuranceExpiry;
  final String? emergencyContactName;
  final String? emergencyContactPhone;
  final String? doctorId;
  final String? notes;

  Patient({
    required this.patientId,
    required this.fullName,
    this.patientCode,
    this.dateOfBirth,
    this.gender,
    this.bloodType,
    this.nationalId,
    this.medicalHistory,
    this.allergies = const [],
    this.chronicConditions = const [],
    this.insuranceProvider,
    this.insurancePolicyNo,
    this.insuranceExpiry,
    this.emergencyContactName,
    this.emergencyContactPhone,
    this.doctorId,
    this.notes,
  });

  Patient copyWith({
    String? patientId,
    String? fullName,
    String? patientCode,
    String? dateOfBirth,
    String? gender,
    String? bloodType,
    String? nationalId,
    String? medicalHistory,
    List<String>? allergies,
    List<String>? chronicConditions,
    String? insuranceProvider,
    String? insurancePolicyNo,
    String? insuranceExpiry,
    String? emergencyContactName,
    String? emergencyContactPhone,
    String? doctorId,
    String? notes,
  }) {
    return Patient(
      patientId: patientId ?? this.patientId,
      fullName: fullName ?? this.fullName,
      patientCode: patientCode ?? this.patientCode,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      gender: gender ?? this.gender,
      bloodType: bloodType ?? this.bloodType,
      nationalId: nationalId ?? this.nationalId,
      medicalHistory: medicalHistory ?? this.medicalHistory,
      allergies: allergies ?? this.allergies,
      chronicConditions: chronicConditions ?? this.chronicConditions,
      insuranceProvider: insuranceProvider ?? this.insuranceProvider,
      insurancePolicyNo: insurancePolicyNo ?? this.insurancePolicyNo,
      insuranceExpiry: insuranceExpiry ?? this.insuranceExpiry,
      emergencyContactName: emergencyContactName ?? this.emergencyContactName,
      emergencyContactPhone: emergencyContactPhone ?? this.emergencyContactPhone,
      doctorId: doctorId ?? this.doctorId,
      notes: notes ?? this.notes,
    );
  }

  factory Patient.fromJson(Map<String, dynamic> json) {
    // Check if the user object exists inside the json response (standard nesting in Angular)
    String name = '';
    if (json['user'] != null && json['user']['fullName'] != null) {
      name = json['user']['fullName'] as String;
    } else if (json['fullName'] != null) {
      name = json['fullName'] as String;
    }

    return Patient(
      patientId: json['patientId'] as String? ?? '',
      fullName: name,
      patientCode: json['patientCode'] as String?,
      dateOfBirth: json['dateOfBirth'] as String?,
      gender: json['gender'] as String?,
      bloodType: json['bloodType'] as String?,
      nationalId: json['nationalId'] as String?,
      medicalHistory: json['medicalHistory'] as String?,
      allergies: (json['allergies'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      chronicConditions: (json['chronicConditions'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      insuranceProvider: json['insuranceProvider'] as String?,
      insurancePolicyNo: json['insurancePolicyNo'] as String?,
      insuranceExpiry: json['insuranceExpiry'] as String?,
      emergencyContactName: json['emergencyContactName'] as String?,
      emergencyContactPhone: json['emergencyContactPhone'] as String?,
      doctorId: json['doctorId'] as String?,
      notes: json['notes'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'patientId': patientId,
      'fullName': fullName,
      'patientCode': patientCode,
      'dateOfBirth': dateOfBirth,
      'gender': gender,
      'bloodType': bloodType,
      'nationalId': nationalId,
      'medicalHistory': medicalHistory,
      'allergies': allergies,
      'chronicConditions': chronicConditions,
      'insuranceProvider': insuranceProvider,
      'insurancePolicyNo': insurancePolicyNo,
      'insuranceExpiry': insuranceExpiry,
      'emergencyContactName': emergencyContactName,
      'emergencyContactPhone': emergencyContactPhone,
      'doctorId': doctorId,
      'notes': notes,
    };
  }
}
