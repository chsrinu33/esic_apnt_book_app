// Models reused from `ask_appointment_app/lib/screen/aadhar_seeding/model/`.

class AadhaarOtpResponse {
  final String refNo;
  final String txn;
  final String aadhaarStatus;
  final String respCode;
  final String respMessage;

  const AadhaarOtpResponse({
    required this.refNo,
    required this.txn,
    required this.aadhaarStatus,
    required this.respCode,
    required this.respMessage,
  });

  bool get isSuccess => respCode == '1001';

  factory AadhaarOtpResponse.fromJson(Map<String, dynamic> json) {
    return AadhaarOtpResponse(
      refNo: (json['refno'] ?? '').toString(),
      txn: (json['TXN'] ?? json['txn'] ?? '').toString(),
      aadhaarStatus: (json['aadhaarstatus'] ?? '').toString(),
      respCode: (json['Respcode'] ?? json['respcode'] ?? '').toString(),
      respMessage: (json['Respmessage'] ?? json['respmessage'] ?? '').toString(),
    );
  }
}

class AadhaarKycData {
  final String otpResponse;
  final String messageCode;
  final String message;
  final String dob;
  final String name;
  final String gender;
  final String fatherName;
  final String district;
  final String state;
  final String pin;
  final String address;
  final String address1;
  final String address2;
  final String fathHusType;
  final String matchStatus;
  final String relType;
  final String matchName;
  final String matchGender;
  final String matchDob;
  final String matchFatherHus;
  final String refId;
  final String photoPath;

  const AadhaarKycData({
    this.otpResponse = '',
    this.messageCode = '',
    this.message = '',
    this.dob = '',
    this.name = '',
    this.gender = '',
    this.fatherName = '',
    this.district = '',
    this.state = '',
    this.pin = '',
    this.address = '',
    this.address1 = '',
    this.address2 = '',
    this.fathHusType = '',
    this.matchStatus = '',
    this.relType = '',
    this.matchName = '',
    this.matchGender = '',
    this.matchDob = '',
    this.matchFatherHus = '',
    this.refId = '',
    this.photoPath = '',
  });

  bool get isSuccess => messageCode == '1001';
  bool get isMismatch => matchStatus.trim().toLowerCase() == 'mismatch';
  bool get isOnlyYearInDob => dob.isNotEmpty && !dob.contains('-');

  factory AadhaarKycData.fromJson(Map<String, dynamic> json) {
    String s(dynamic value) => value == null ? '' : value.toString();
    return AadhaarKycData(
      otpResponse: s(json['OTPResponse']),
      messageCode: s(
        json['MessageCode'] ??
            json['Respcode'] ??
            json['respcode'] ??
            json['RespCode'],
      ),
      message: s(
        json['Message'] ??
            json['Respmessage'] ??
            json['respmessage'] ??
            json['RespMessage'],
      ),
      dob: s(json['DOB']),
      name: s(json['Name']),
      gender: s(json['Gender']),
      fatherName: s(json['FatherName']),
      district: s(json['District']),
      state: s(json['State']),
      pin: s(json['Pin']),
      address: s(json['Address']),
      address1: s(json['Address1']),
      address2: s(json['Address2']),
      fathHusType: s(json['fathhustype']),
      matchStatus: s(json['matchstatus']),
      relType: s(json['reltype']),
      matchName: s(json['Matchname']),
      matchGender: s(json['Matchgender']),
      matchDob: s(json['MatchDOB']),
      matchFatherHus: s(json['Matchfatherhus']),
      refId: s(json['RefID']),
      photoPath: s(json['Photopath']),
    );
  }
}

class AadhaarSaveResponse {
  final String statusCode;
  final String status;
  final String refNumber;

  const AadhaarSaveResponse({
    required this.statusCode,
    required this.status,
    required this.refNumber,
  });

  bool get isSuccess => statusCode == '1001';

  factory AadhaarSaveResponse.fromJson(Map<String, dynamic> json) {
    return AadhaarSaveResponse(
      statusCode: (json['statusCode'] ?? '').toString(),
      status: (json['status'] ?? '').toString(),
      refNumber: (json['Refnumber'] ?? '').toString(),
    );
  }
}

class AadhaarEmployer {
  final String emprCode;
  final String emprName;
  final num branchPk;

  const AadhaarEmployer({
    required this.emprCode,
    required this.emprName,
    required this.branchPk,
  });

  factory AadhaarEmployer.fromJson(Map<String, dynamic> json) {
    final rawPk = json['branchpk'];
    num parsedPk = 0;
    if (rawPk is num) {
      parsedPk = rawPk;
    } else if (rawPk != null) {
      parsedPk = num.tryParse(rawPk.toString()) ?? 0;
    }
    return AadhaarEmployer(
      emprCode: (json['emprcode'] ?? '').toString(),
      emprName: (json['emprname'] ?? '').toString(),
      branchPk: parsedPk,
    );
  }
}

class AadhaarEmployerResponse {
  final String messageCode;
  final String message;
  final String type;
  final List<AadhaarEmployer> employers;

  const AadhaarEmployerResponse({
    required this.messageCode,
    required this.message,
    required this.type,
    required this.employers,
  });

  factory AadhaarEmployerResponse.fromJson(Map<String, dynamic> json) {
    final rawList = json['EmployerList'];
    final employers = <AadhaarEmployer>[];
    if (rawList is List) {
      for (final item in rawList) {
        if (item is Map<String, dynamic>) {
          employers.add(AadhaarEmployer.fromJson(item));
        } else if (item is Map) {
          employers.add(
            AadhaarEmployer.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }
    return AadhaarEmployerResponse(
      messageCode: (json['MessageCode'] ?? '').toString(),
      message: (json['Message'] ?? '').toString(),
      type: (json['type'] ?? '').toString(),
      employers: employers,
    );
  }
}

enum AadhaarVerificationOutcome { verified, pendingApproval }

class AadhaarVerificationResult {
  final AadhaarVerificationOutcome outcome;
  final String referenceNumber;
  final String message;

  const AadhaarVerificationResult({
    required this.outcome,
    this.referenceNumber = '',
    this.message = '',
  });
}
