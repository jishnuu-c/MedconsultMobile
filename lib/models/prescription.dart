class Prescription {
  final String? prescriptionId;
  final String medicationName;
  final String dosage;
  final String frequency;
  final String? durationDays;
  final int refillsAllowed;
  final String? instructions;

  Prescription({
    this.prescriptionId,
    required this.medicationName,
    required this.dosage,
    required this.frequency,
    this.durationDays,
    this.refillsAllowed = 0,
    this.instructions,
  });

  Prescription copyWith({
    String? prescriptionId,
    String? medicationName,
    String? dosage,
    String? frequency,
    String? durationDays,
    int? refillsAllowed,
    String? instructions,
  }) {
    return Prescription(
      prescriptionId: prescriptionId ?? this.prescriptionId,
      medicationName: medicationName ?? this.medicationName,
      dosage: dosage ?? this.dosage,
      frequency: frequency ?? this.frequency,
      durationDays: durationDays ?? this.durationDays,
      refillsAllowed: refillsAllowed ?? this.refillsAllowed,
      instructions: instructions ?? this.instructions,
    );
  }

  factory Prescription.fromJson(Map<String, dynamic> json) {
    return Prescription(
      prescriptionId: json['prescriptionId']?.toString() ?? json['id']?.toString(),
      medicationName: json['medicationName'] as String? ?? '',
      dosage: json['dosage'] as String? ?? '',
      frequency: json['frequency'] as String? ?? '',
      durationDays: json['durationDays']?.toString(),
      refillsAllowed: json['refillsAllowed'] is num
          ? (json['refillsAllowed'] as num).toInt()
          : 0,
      instructions: json['instructions'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (prescriptionId != null) 'prescriptionId': prescriptionId,
      'medicationName': medicationName,
      'dosage': dosage,
      'frequency': frequency,
      'durationDays': durationDays,
      'refillsAllowed': refillsAllowed,
      'instructions': instructions,
    };
  }
}
