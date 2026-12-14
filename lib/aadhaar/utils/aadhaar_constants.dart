/// Endpoints, validation rules, date formatting, and legal consent text
/// reused from `ask_appointment_app`'s Aadhaar seeding module.
class AadhaarConstants {
  /// Matches `ask_appointment_app` (`Environment.production` for AadhaarAAA).
  /// Toggle to `true` to target `gatewaystaging.esic.gov.in/MobileAPI/`.
  static bool useStaging = false;

  static const String _stagingBase = 'https://gatewaystaging.esic.gov.in/MobileAPI/';
  static const String _prodBase = 'https://portal.esic.gov.in/API/';

  static String get _base => useStaging ? _stagingBase : _prodBase;

  static String get authTokenUrl => '${_base}AadhaarAAA/Authenticate/token';
  static String get otpUrl => '${_base}AadhaarAAA/Aadhaar/OTP';
  static String get kycUrl => '${_base}AadhaarAAA/Aadhaar/KYC';
  static String get faceAuthUrl => '${_prodBase}AadhaarAAA/Aadhaar/FaceAuth';
  static String get employerUrl => '${_base}AadhaarAAA/Aadhaar/getemployer';
  static String get saveAadhaarUrl => '${_base}AadhaarAAA/Aadhaar/SaveAadhaarData';

  static const String wadhKey = 'sgydIC09zzy6f8Lb3xaAqzKquKe9lFcNR9uTvYxFp+A=';
  static const String authUsername = 'ESIC';
  static const String authPassword = 'esic@123';

  static const String codeSuccess1000 = '1000';
  static const String codeSuccess1001 = '1001';

  static final RegExp aadhaarRegex = RegExp(r'^[2-9][0-9]{11}$');

  static bool isValidAadhaar(String value) {
    final clean = value.trim().replaceAll(' ', '').replaceAll('-', '');
    return aadhaarRegex.hasMatch(clean);
  }

  /// Formats common ESIC DOB strings to `dd-MM-yyyy` (matching `DateFormatter`).
  static String formatDobForApi(String? rawDob) {
    final parsed = tryParseDob(rawDob);
    if (parsed == null) return (rawDob ?? '').trim();
    final dd = parsed.day.toString().padLeft(2, '0');
    final mm = parsed.month.toString().padLeft(2, '0');
    return '$dd-$mm-${parsed.year}';
  }

  /// Formats common ESIC DOB strings to `dd-MMM-yyyy` for display.
  static String formatDobForDisplay(String? rawDob) {
    final parsed = tryParseDob(rawDob);
    if (parsed == null) return (rawDob ?? '').trim();
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final dd = parsed.day.toString().padLeft(2, '0');
    return '$dd-${months[parsed.month - 1]}-${parsed.year}';
  }

  static DateTime? tryParseDob(String? rawDob) {
    if (rawDob == null || rawDob.trim().isEmpty) return null;
    var clean = rawDob.trim();
    if (clean.contains('T')) clean = clean.split('T').first;
    if (clean.contains(' ')) clean = clean.split(' ').first;

    // ISO yyyy-MM-dd
    final iso = DateTime.tryParse(clean);
    if (iso != null) return iso;

    // dd-MM-yyyy or dd/MM/yyyy
    final numericParts = clean.split(RegExp(r'[-/]'));
    if (numericParts.length == 3) {
      final p0 = int.tryParse(numericParts[0]);
      final p1 = int.tryParse(numericParts[1]);
      final p2 = int.tryParse(numericParts[2]);
      if (p0 != null && p1 != null && p2 != null) {
        if (numericParts[0].length == 4) {
          return DateTime(p0, p1, p2);
        }
        if (numericParts[2].length == 4) {
          return DateTime(p2, p1, p0);
        }
      }
      // dd-MMM-yyyy
      if (p0 != null && p2 != null && numericParts[2].length == 4) {
        const monthMap = {
          'jan': 1,
          'feb': 2,
          'mar': 3,
          'apr': 4,
          'may': 5,
          'jun': 6,
          'jul': 7,
          'aug': 8,
          'sep': 9,
          'oct': 10,
          'nov': 11,
          'dec': 12,
        };
        final month = monthMap[numericParts[1].toLowerCase()];
        if (month != null) {
          return DateTime(p2, month, p0);
        }
      }
    }
    return null;
  }

  static const String termsCheckboxPrefix = 'View terms and conditions, ';
  static const String termsCheckboxSuffix =
      'I agree to the terms and conditions and ready to share Aadhaar.';

  static const String abhaDeclarationTitle = 'ABHA Declaration';
  static const String abhaDeclarationMsg =
      'I am voluntarily sharing my Aadhaar Number / Virtual ID issued by the '
      'Unique Identification Authority of India ("UIDAI"), and my demographic '
      'information for the purpose of creating an Ayushman Bharat Health '
      'Account number ("ABHA number") and Ayushman Bharat Health Account '
      'address ("ABHA Address"). I authorize NHA to use my Aadhaar number / '
      'Virtual ID for performing Aadhaar based authentication with UIDAI as '
      'per the provisions of the Aadhaar (Targeted Delivery of Financial and '
      'other Subsidies, Benefits and Services) Act, 2016 for the aforesaid '
      'purpose. I understand that UIDAI will share my e-KYC details, or '
      'response of "Yes" with NHA upon successful authentication.';

  static const String aadhaarValidateSuccessMsg =
      'Aadhaar details validated successfully !!!';

  static const String aadhaarMismatchAlertMsg =
      'Alert!! There is mismatch in Personal/Demographic details between UIDAI and ESIC data.';

  static const String aadhaarMismatchConsentMsg =
      'I am verifying and giving consent for updation of ESIC details as per '
      'correct and up to date details received from UIDAI. Comparative details '
      'from ESIC and UIDAI are shown below:';

  static const String aadhaarSeedSuccessMsg =
      'Aadhaar Seeded and ABHA Details Generated Successfully !!!';

  static const String selectEmployerInfoMsg =
      'Please select the employer code for demographic details verification.';

  static const List<String> aadhaarTermsParagraphs = [
    'Terms & Conditions for Collection and Use of Aadhaar number and associated information',
    '1. I understand that my Aadhaar number, biometric information and/or One-Time Password (OTP) and demographic information, as understood under the Aadhaar (Targeted Delivery of Financial and Other Subsidies, Benefits and Services) Act, 2016 and regulations framed thereunder, is being collected by the Ministry of Labour & Employment ("Ministry") and/or ESIC for the following purposes:\n'
        '  a. Authenticating my identity by way of the Aadhaar number authentication system;\n'
        '  b. Strengthening digital platforms to ensure good governance and preventing dissipation of social welfare benefits;\n'
        '  c. Detecting, preventing, and otherwise addressing malpractices and harmful conduct associated with disbursement of social welfare benefits and services;\n'
        '  d. Resolving security or technical issues associated with disbursement of social welfare benefits and services;\n'
        '  e. Measuring trends related to disbursement and effectiveness of social welfare benefits and services, and improving the quality of such benefits and services;\n'
        '  f. Cross-verifying the collected Aadhaar number and associated identity information with the Aadhaar-seeded database of other Departments/Ministries of the Central Government and State Governments for the purpose of the welfare scheme(s);\n'
        '  g. Delivering the benefits of various schemes of Departments/Ministries of Union and State Governments framed for welfare of citizens;\n'
        '  h. Sharing of my Aadhaar number and demographic information with other Departments/Ministries of the Central Government, State Governments and local bodies for formulation or implementation of suitable welfare scheme(s);\n'
        '  i. Registering on the NDUW Portal for UAN (Universal Account Number) and for availing benefits under the Code on Social Security, 2020;\n'
        '  j. Accessing status of "Unorganised" or "Organised" worker and eligibility across Government programmes run by the Ministry under the Code on Social Security, 2020;\n'
        '  k. Seeding of Aadhaar number with my bank account; and\n'
        '  l. All such purposes incidental to the benefits of Social Security Schemes.',
    '2. I understand that the Ministry/ESIC shall create an Aadhaar-seeded database containing my Aadhaar number, biometric and/or One-Time Password (OTP) and demographic information for all or any of the purposes enlisted in paragraphs 1(a)-(l) of this consent form, that the Ministry shall ensure requisite mechanisms are in place to ensure safety, security and privacy of such information in accordance with applicable laws and regulations and the Ministry shall not share my biometric information with anyone for any reason whatsoever, or use it for any purpose other than authentication.',
    '3. I understand that in case of failure to authenticate due to illness, injury or infirmity owing to old age or otherwise or any technical reasons, the Ministry/ESIC shall allow alternate means of identification (Voter ID card, Ration card, Passport, Driving License, or any Government Photo Identity Card) for availing benefits under the Code on Social Security, 2020 / the ESI Act, 1948.',
    '4. I have no objection to authenticating myself with Aadhaar based authentication system and give my consent to provide my Aadhaar Number, biometric information and/or One-Time Password (OTP) and demographic information for Aadhaar based authentication for the purposes enlisted in paragraphs 1(a)-(l) and for creation of an Aadhaar-seeded database as described in Paragraph 2.',
  ];
}
