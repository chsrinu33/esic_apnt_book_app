enum SlotStatus { available, na, booked }

class PatientDependent {
  final String id;
  final String name;
  final String relationship;
  final String uhid;
  final bool isAadhaarVerified;
  final bool isPendingApproval;
  final String aadhaarStatusLabel;
  final String gender;
  final String age;
  final String ageGender;
  final String dateOfBirth;
  final String fatherHusbandName;
  final String depPk;
  final String referenceNumber;

  const PatientDependent({
    required this.id,
    required this.name,
    required this.relationship,
    required this.uhid,
    required this.isAadhaarVerified,
    this.isPendingApproval = false,
    String? aadhaarStatusLabel,
    this.gender = '',
    this.age = '',
    required this.ageGender,
    this.dateOfBirth = '',
    this.fatherHusbandName = '',
    this.depPk = '',
    this.referenceNumber = '',
  }) : aadhaarStatusLabel =
            aadhaarStatusLabel ?? (isAadhaarVerified ? 'Verified' : 'Not Verified');

  PatientDependent copyWith({
    String? id,
    String? name,
    String? relationship,
    String? uhid,
    bool? isAadhaarVerified,
    bool? isPendingApproval,
    String? aadhaarStatusLabel,
    String? gender,
    String? age,
    String? ageGender,
    String? dateOfBirth,
    String? fatherHusbandName,
    String? depPk,
    String? referenceNumber,
  }) {
    final nextVerified = isAadhaarVerified ?? this.isAadhaarVerified;
    return PatientDependent(
      id: id ?? this.id,
      name: name ?? this.name,
      relationship: relationship ?? this.relationship,
      uhid: uhid ?? this.uhid,
      isAadhaarVerified: nextVerified,
      isPendingApproval: isPendingApproval ?? this.isPendingApproval,
      aadhaarStatusLabel:
          aadhaarStatusLabel ??
          (isAadhaarVerified != null
              ? (nextVerified ? 'Verified' : 'Not Verified')
              : this.aadhaarStatusLabel),
      gender: gender ?? this.gender,
      age: age ?? this.age,
      ageGender: ageGender ?? this.ageGender,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      fatherHusbandName: fatherHusbandName ?? this.fatherHusbandName,
      depPk: depPk ?? this.depPk,
      referenceNumber: referenceNumber ?? this.referenceNumber,
    );
  }

  factory PatientDependent.fromApiJson(
    Map<String, dynamic> json, {
    int index = 0,
  }) {
    String readKey(List<String> candidates) {
      for (final key in candidates) {
        if (json.containsKey(key) && json[key] != null) {
          final val = json[key].toString().trim();
          if (val.isNotEmpty && val.toLowerCase() != 'null') {
            return val;
          }
        }
      }
      // Case-insensitive fallback
      final lowerMap = <String, dynamic>{
        for (final entry in json.entries) entry.key.toLowerCase(): entry.value,
      };
      for (final key in candidates) {
        final raw = lowerMap[key.toLowerCase()];
        if (raw != null) {
          final val = raw.toString().trim();
          if (val.isNotEmpty && val.toLowerCase() != 'null') {
            return val;
          }
        }
      }
      return '';
    }

    final name = readKey(['name', 'Name', 'memberName', 'dependantName', 'iPName']);
    final relation = readKey([
      'relation',
      'Relation',
      'relationship',
      'dependantRelation',
    ]);
    final rawGender = readKey(['gender', 'Gender', 'iPGender', 'dependentGender']);
    final rawAge = readKey(['age', 'Age']);
    final uhid = readKey(['uHID', 'UHID', 'uhid', 'empeuhid', 'dependentUHID']);
    final rawAadhaarStatus = readKey([
      'Aadhaarstatus',
      'aadhaarstatus',
      'aadhaarStatus',
      'AadhaarStatus',
    ]);
    final dateOfBirth = readKey([
      'dob',
      'DOB',
      'dateOfBirth',
      'DateOfBirth',
      'depDateofBirth',
      'iPDateOfBirth',
    ]);
    final fatherHusbandName = readKey([
      'fatherName',
      'FatherName',
      'husName',
      'husbandName',
      'fatherHusbandName',
      'FatherHusname',
    ]);
    final depPk = readKey(['depPk', 'DepPk', 'deppk', 'dep_pk', 'dependentId']);
    final referenceNumber = readKey([
      'refnumber',
      'Refnumber',
      'referenceNumber',
      'ReferenceNumber',
    ]);

    final normalizedGender = _normalizeGender(rawGender);
    final formattedAge = _formatAge(rawAge);
    final ageGenderParts = <String>[
      if (formattedAge.isNotEmpty) formattedAge,
      if (normalizedGender.isNotEmpty) normalizedGender,
    ];

    final isVerified = _parseAadhaarVerified(rawAadhaarStatus);
    final isPending = rawAadhaarStatus.toLowerCase().contains('pending');
    final displayAadhaarStatus = rawAadhaarStatus.isNotEmpty
        ? (isVerified
            ? 'Verified'
            : (isPending ? 'Pending for Approval' : 'Not Verified'))
        : 'Not Verified';

    return PatientDependent(
      id: uhid.isNotEmpty ? uhid : 'member_${index + 1}',
      name: name.isNotEmpty ? name : 'Unknown Member',
      relationship: relation.isNotEmpty ? relation : 'Dependant',
      uhid: uhid,
      isAadhaarVerified: isVerified,
      isPendingApproval: isPending,
      aadhaarStatusLabel: displayAadhaarStatus,
      gender: normalizedGender,
      age: formattedAge,
      ageGender: ageGenderParts.join(' • '),
      dateOfBirth: dateOfBirth,
      fatherHusbandName: fatherHusbandName,
      depPk: depPk,
      referenceNumber: referenceNumber,
    );
  }

  static String _normalizeGender(String raw) {
    final g = raw.trim();
    if (g.isEmpty) return '';
    switch (g.toUpperCase()) {
      case 'M':
        return 'Male';
      case 'F':
        return 'Female';
      case 'O':
        return 'Other';
      default:
        return g;
    }
  }

  static String _formatAge(String raw) {
    final a = raw.trim();
    if (a.isEmpty) return '';
    final lower = a.toLowerCase();
    if (lower.contains('yr') || lower.contains('year') || lower.contains('m')) {
      return a;
    }
    return '$a Yrs';
  }

  static bool _parseAadhaarVerified(String raw) {
    final s = raw.trim().toLowerCase();
    if (s.isEmpty) return false;
    if (s.contains('not') ||
        s.contains('unverified') ||
        s.contains('pending') ||
        s == 'n' ||
        s == 'no' ||
        s == 'false' ||
        s == '0') {
      return false;
    }
    return s.contains('verified') ||
        s.contains('seeded') ||
        s == 'y' ||
        s == 'yes' ||
        s == 'true' ||
        s == '1';
  }

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
}

class TimeSlot {
  final String time;
  final String period; // AM or PM
  final SlotStatus status;

  const TimeSlot({
    required this.time,
    required this.period,
    this.status = SlotStatus.available,
  });

  String get displayLabel => '$time $period';
}

class AppointmentDraft {
  final String location;
  final String ipNumber;
  final PatientDependent patient;
  final String specialty;
  final DateTime appointmentDate;
  final String session;
  final TimeSlot selectedSlot;

  const AppointmentDraft({
    required this.location,
    required this.ipNumber,
    required this.patient,
    required this.specialty,
    required this.appointmentDate,
    required this.session,
    required this.selectedSlot,
  });
}

class BookedAppointment {
  final AppointmentDraft draft;
  final String referenceNumber;
  final String checkInNumber;
  final String mobileNumber;
  final String status;

  const BookedAppointment({
    required this.draft,
    required this.referenceNumber,
    required this.checkInNumber,
    required this.mobileNumber,
    this.status = 'Booked',
  });

  BookedAppointment copyWith({String? status}) {
    return BookedAppointment(
      draft: draft,
      referenceNumber: referenceNumber,
      checkInNumber: checkInNumber,
      mobileNumber: mobileNumber,
      status: status ?? this.status,
    );
  }
}

String formatEsicDate(DateTime date) {
  const months = <String>[
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

String formatEsicDateWithWeekday(DateTime date) {
  const weekdays = <String>[
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  return '${weekdays[date.weekday - 1]}, ${formatEsicDate(date)}';
}
