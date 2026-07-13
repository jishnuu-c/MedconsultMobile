class VitalsData {
  final String? vitalId;
  final double bloodGlucoseMmol;
  final double bmi;
  final double bpDiastolic;
  final double bpSystolic;
  final double heartRateBpm;
  final double heightCm;
  final double spo2Percent;
  final double temperatureC;
  final double weightKg;

  VitalsData({
    this.vitalId,
    required this.bloodGlucoseMmol,
    required this.bmi,
    required this.bpDiastolic,
    required this.bpSystolic,
    required this.heartRateBpm,
    required this.heightCm,
    required this.spo2Percent,
    required this.temperatureC,
    required this.weightKg,
  });

  VitalsData copyWith({
    String? vitalId,
    double? bloodGlucoseMmol,
    double? bmi,
    double? bpDiastolic,
    double? bpSystolic,
    double? heartRateBpm,
    double? heightCm,
    double? spo2Percent,
    double? temperatureC,
    double? weightKg,
  }) {
    return VitalsData(
      vitalId: vitalId ?? this.vitalId,
      bloodGlucoseMmol: bloodGlucoseMmol ?? this.bloodGlucoseMmol,
      bmi: bmi ?? this.bmi,
      bpDiastolic: bpDiastolic ?? this.bpDiastolic,
      bpSystolic: bpSystolic ?? this.bpSystolic,
      heartRateBpm: heartRateBpm ?? this.heartRateBpm,
      heightCm: heightCm ?? this.heightCm,
      spo2Percent: spo2Percent ?? this.spo2Percent,
      temperatureC: temperatureC ?? this.temperatureC,
      weightKg: weightKg ?? this.weightKg,
    );
  }

  factory VitalsData.fromJson(Map<String, dynamic> json) {
    return VitalsData(
      vitalId: json['vitalId'] as String?,
      bloodGlucoseMmol: (json['bloodGlucoseMmol'] as num? ?? 0.0).toDouble(),
      bmi: (json['bmi'] as num? ?? 0.0).toDouble(),
      bpDiastolic: (json['bpDiastolic'] as num? ?? 0.0).toDouble(),
      bpSystolic: (json['bpSystolic'] as num? ?? 0.0).toDouble(),
      heartRateBpm: (json['heartRateBpm'] as num? ?? 0.0).toDouble(),
      heightCm: (json['heightCm'] as num? ?? 0.0).toDouble(),
      spo2Percent: (json['spo2Percent'] as num? ?? 0.0).toDouble(),
      temperatureC: (json['temperatureC'] as num? ?? 0.0).toDouble(),
      weightKg: (json['weightKg'] as num? ?? 0.0).toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'vitalId': vitalId,
      'bloodGlucoseMmol': bloodGlucoseMmol,
      'bmi': bmi,
      'bpDiastolic': bpDiastolic,
      'bpSystolic': bpSystolic,
      'heartRateBpm': heartRateBpm,
      'heightCm': heightCm,
      'spo2Percent': spo2Percent,
      'temperatureC': temperatureC,
      'weightKg': weightKg,
    };
  }
}
