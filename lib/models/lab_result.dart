class LabItem {
  final String testName;
  final String value;
  final String unit;
  final String referenceMin;
  final String referenceMax;

  LabItem({
    required this.testName,
    required this.value,
    required this.unit,
    required this.referenceMin,
    required this.referenceMax,
  });

  factory LabItem.fromJson(Map<String, dynamic> json) {
    return LabItem(
      testName: json['testName'] as String? ?? '',
      value: json['value']?.toString() ?? '',
      unit: json['unit'] as String? ?? 'mg/dL',
      referenceMin: json['referenceMin']?.toString() ?? '',
      referenceMax: json['referenceMax']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'testName': testName,
      'value': value,
      'unit': unit,
      'referenceMin': referenceMin,
      'referenceMax': referenceMax,
    };
  }
}

class LabResult {
  final String? labResultId;
  final String patient;
  final String orderedBy;
  final String panelName;
  final String testDate;
  final String? labSource;
  final List<LabItem> labItems;
  final String? labStatus;
  final String? doctorNotes;
  final Map<String, dynamic>? reviewedBy;

  LabResult({
    this.labResultId,
    required this.patient,
    required this.orderedBy,
    required this.panelName,
    required this.testDate,
    this.labSource,
    required this.labItems,
    this.labStatus,
    this.doctorNotes,
    this.reviewedBy,
  });

  LabResult copyWith({
    String? labResultId,
    String? patient,
    String? orderedBy,
    String? panelName,
    String? testDate,
    String? labSource,
    List<LabItem>? labItems,
    String? labStatus,
    String? doctorNotes,
    Map<String, dynamic>? reviewedBy,
  }) {
    return LabResult(
      labResultId: labResultId ?? this.labResultId,
      patient: patient ?? this.patient,
      orderedBy: orderedBy ?? this.orderedBy,
      panelName: panelName ?? this.panelName,
      testDate: testDate ?? this.testDate,
      labSource: labSource ?? this.labSource,
      labItems: labItems ?? this.labItems,
      labStatus: labStatus ?? this.labStatus,
      doctorNotes: doctorNotes ?? this.doctorNotes,
      reviewedBy: reviewedBy ?? this.reviewedBy,
    );
  }

  factory LabResult.fromJson(Map<String, dynamic> json) {
    var list = json['labItems'] as List<dynamic>? ?? [];
    List<LabItem> itemsList = list
        .map((i) => LabItem.fromJson(i as Map<String, dynamic>))
        .toList();

    // Backend sometimes sends 'orderedBy'/'patient' as a plain id string,
    // and sometimes as a populated object (e.g. {doctorId, name, ...}).
    String extractName(dynamic field, String idKey) {
      if (field == null) return '';
      if (field is String) return field;
      if (field is Map) {
        return field['name'] as String? ?? field[idKey]?.toString() ?? '';
      }
      return field.toString();
    }

    final patientName = extractName(json['patient'], 'patientId');

    return LabResult(
      labResultId: json['labResultId']?.toString() ?? json['id']?.toString(),
      patient: patientName.isNotEmpty
          ? patientName
          : (json['patientId']?.toString() ?? ''),
      orderedBy: extractName(json['orderedBy'], 'doctorId'),

      panelName: json['panelName'] as String? ?? '',
      testDate: json['testDate'] as String? ?? '',
      labSource: json['labSource'] as String?,
      labItems: itemsList,
      labStatus: json['labStatus'] as String?,
      doctorNotes: json['doctorNotes'] as String?,
      reviewedBy: json['reviewedBy'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (labResultId != null) 'labResultId': labResultId,
      'patient': patient,
      'orderedBy': orderedBy,
      'panelName': panelName,
      'testDate': testDate,
      'labSource': labSource,
      'labItems': labItems.map((e) => e.toJson()).toList(),
      if (labStatus != null) 'labStatus': labStatus,
      if (doctorNotes != null) 'doctorNotes': doctorNotes,
      if (reviewedBy != null) 'reviewedBy': reviewedBy,
    };
  }
}
