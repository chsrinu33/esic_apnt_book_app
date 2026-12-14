import 'package:esic_demo_app/aadhaar/models/aadhaar_models.dart';
import 'package:esic_demo_app/aadhaar/services/aadhaar_api_service.dart';
import 'package:esic_demo_app/aadhaar/utils/aadhaar_constants.dart';
import 'package:esic_demo_app/aadhaar/utils/aadhaar_encrypt_util.dart';
import 'package:esic_demo_app/models/appointment_models.dart';
import 'package:esic_demo_app/screens/dependent_list_screen.dart';
import 'package:esic_demo_app/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAadhaarApiService extends AadhaarApiService {
  final bool shouldMismatch;
  String? lastOtpAadhaar;
  String? lastValidatedOtp;
  String? lastSavedEmpCode;

  _FakeAadhaarApiService({this.shouldMismatch = false});

  @override
  Future<AadhaarOtpResponse> requestAadhaarOtp({
    required String type,
    required String aadhaarNo,
  }) async {
    lastOtpAadhaar = aadhaarNo;
    return const AadhaarOtpResponse(
      refNo: 'REF123456',
      txn: 'TXN987654',
      aadhaarStatus: 'OTP sent to registered mobile number.',
      respCode: '1001',
      respMessage: 'Success',
    );
  }

  @override
  Future<AadhaarKycData> validateAadhaarOtp({
    required String refId,
    required String aadhaarNo,
    required String txn,
    required String otp,
    required PatientDependent patient,
  }) async {
    lastValidatedOtp = otp;
    if (shouldMismatch) {
      return const AadhaarKycData(
        messageCode: '1001',
        message: 'KYC Success',
        name: 'SURESH K ROY',
        dob: '15-04-1960',
        gender: 'M',
        fatherName: 'RAMESH ROY',
        matchStatus: 'Mismatch',
        matchName: 'Mismatch',
        matchDob: 'Mismatch',
        matchGender: 'Match',
        refId: 'REF123456',
      );
    }
    return const AadhaarKycData(
      messageCode: '1001',
      message: 'KYC Success',
      name: 'SURESH ROY',
      dob: '15-04-1960',
      gender: 'M',
      matchStatus: 'Match',
      refId: 'REF123456',
    );
  }

  @override
  Future<AadhaarEmployerResponse> fetchEmployerDetails({
    required String ipNumber,
  }) async {
    return const AadhaarEmployerResponse(
      messageCode: '1000',
      message: 'Success',
      type: '1',
      employers: [
        AadhaarEmployer(
          emprCode: '11000000000000002',
          emprName: 'Delhi Test Company',
          branchPk: 4113,
        ),
      ],
    );
  }

  @override
  Future<AadhaarSaveResponse> saveAadhaarDetails({
    required String ipNumber,
    required String aadhaarRefNo,
    required PatientDependent patient,
    required AadhaarKycData kycData,
    required String authType,
    required bool isMatch,
    required bool isOnlyYearInDob,
    String? dobText,
    String branchPk = '0',
    String empCode = '',
  }) async {
    lastSavedEmpCode = empCode;
    return AadhaarSaveResponse(
      statusCode: '1001',
      status: 'Success',
      refNumber: isMatch ? 'SEED001' : 'REQ2026001',
    );
  }
}

void main() {
  group('AadhaarEncryptUtil DES-CBC', () {
    test('round-trips JSON payload with ESIC key and IV', () {
      const sample = '{"Aadhaarno": "234567890123", "type": "dependent"}';
      final encrypted = AadhaarEncryptUtil.encrypt(sample);
      expect(encrypted, isNot(equals(sample)));
      final decrypted = AadhaarEncryptUtil.decrypt(encrypted);
      expect(decrypted, equals(sample));
    });

    test('matches OpenSSL DES-CBC PKCS7 vector with ESIC key and IV', () {
      // Verified via:
      // printf '{"ipNumber": "1111111111"}' | openssl enc -des-cbc -K 4573216341406472 -iv 0102030405060708 -base64 -A
      const expected = 'gzvTU3OYtx3SgdZT1mF0LMGZ78liLfDFyhgfpNn/WAo=';
      final encrypted = AadhaarEncryptUtil.encrypt('{"ipNumber": "1111111111"}');
      expect(encrypted, equals(expected));
      expect(AadhaarEncryptUtil.decrypt(expected), '{"ipNumber": "1111111111"}');
    });
  });

  group('AadhaarConstants helpers', () {
    test('validates 12-digit Aadhaar numbers starting with 2-9', () {
      expect(AadhaarConstants.isValidAadhaar('234567890123'), isTrue);
      expect(AadhaarConstants.isValidAadhaar('999988887777'), isTrue);
      expect(AadhaarConstants.isValidAadhaar('123456789012'), isFalse);
      expect(AadhaarConstants.isValidAadhaar('023456789012'), isFalse);
      expect(AadhaarConstants.isValidAadhaar('23456789'), isFalse);
    });

    test('formats ESIC DOB variants safely', () {
      expect(
        AadhaarConstants.formatDobForApi('1996-08-07T00:00:00'),
        '07-08-1996',
      );
      expect(
        AadhaarConstants.formatDobForDisplay('1996-08-07T00:00:00'),
        '07-Aug-1996',
      );
      expect(AadhaarConstants.formatDobForApi('07-08-1996'), '07-08-1996');
      expect(AadhaarConstants.formatDobForApi(''), '');
    });
  });

  group('Aadhaar Verification UI flows', () {
    const unverifiedPatient = PatientDependent(
      id: '3',
      name: 'SURESH ROY',
      relationship: 'Dependant father',
      uhid: '',
      isAadhaarVerified: false,
      gender: 'Male',
      age: '66 Yrs',
      ageGender: '66 Yrs • Male',
      dateOfBirth: '1960-04-15T00:00:00',
    );

    testWidgets(
      'Tapping Not Verified opens Aadhaar form and updates status to Verified on match',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final fakeApi = _FakeAadhaarApiService(shouldMismatch: false);

        await tester.pumpWidget(
          MaterialApp(
            theme: EsicTheme.lightTheme,
            home: DependentListScreen(
              ipNumber: '1111111111',
              location: 'Basaidarapur, DL (ESIC Model Hosp.)',
              dependents: const [unverifiedPatient],
              aadhaarApiService: fakeApi,
            ),
          ),
        );

        expect(find.text('Not Verified'), findsOneWidget);

        // Click on "Not Verified" badge -> opens Update Aadhaar verification form
        await tester.tap(find.text('Not Verified'));
        await tester.pumpAndSettle();

        expect(find.text('Update Aadhaar'), findsOneWidget);
        expect(find.text('Enter Aadhaar Number'), findsOneWidget);

        // Enter valid 12-digit Aadhaar number -> reveals Get OTP & Face Authentication
        await tester.enterText(
          find.byKey(const Key('aadhaar_number_field')),
          '234567890123',
        );
        await tester.pumpAndSettle();

        expect(find.text('Get OTP'), findsOneWidget);
        expect(find.text('Face Authentication'), findsOneWidget);

        // Request OTP
        await tester.tap(find.text('Get OTP'));
        await tester.pumpAndSettle();
        expect(fakeApi.lastOtpAadhaar, '234567890123');
        expect(find.text('Enter OTP'), findsOneWidget);

        // Enter OTP and Validate -> opens ABHA Declaration sheet
        await tester.enterText(
          find.byKey(const Key('aadhaar_otp_field')),
          '123456',
        );
        await tester.ensureVisible(find.text('Validate'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Validate'));
        await tester.pumpAndSettle();
        expect(fakeApi.lastValidatedOtp, '123456');

        expect(
          find.text(AadhaarConstants.aadhaarValidateSuccessMsg),
          findsOneWidget,
        );
        await tester.tap(find.text('Proceed'));
        await tester.pumpAndSettle();

        // Acknowledgement dialog -> OK returns to DependentListScreen with Verified badge
        expect(find.text(AadhaarConstants.aadhaarSeedSuccessMsg), findsOneWidget);
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();

        expect(find.text('Choose Patient'), findsOneWidget);
        expect(find.text('Verified'), findsOneWidget);
        expect(find.text('Not Verified'), findsNothing);

        await tester.pump(const Duration(seconds: 4));
      },
    );

    testWidgets(
      'Mismatch KYC opens Mismatch & Choose Employer screens and sets Pending for Approval',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final fakeApi = _FakeAadhaarApiService(shouldMismatch: true);

        await tester.pumpWidget(
          MaterialApp(
            theme: EsicTheme.lightTheme,
            home: DependentListScreen(
              ipNumber: '1111111111',
              location: 'Basaidarapur, DL (ESIC Model Hosp.)',
              dependents: const [unverifiedPatient],
              aadhaarApiService: fakeApi,
            ),
          ),
        );

        await tester.tap(find.text('Not Verified'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('aadhaar_number_field')),
          '234567890123',
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Get OTP'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('aadhaar_otp_field')),
          '654321',
        );
        await tester.ensureVisible(find.text('Validate'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Validate'));
        await tester.pumpAndSettle();

        // Mismatch screen displays ESIC vs UIDAI comparison table
        expect(find.text('ESIC/Aadhaar Details Mismatch'), findsOneWidget);
        expect(find.text('SURESH K ROY'), findsOneWidget);

        await tester.ensureVisible(find.text('Proceed'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Proceed'));
        await tester.pumpAndSettle();

        // Choose Employer screen
        expect(find.text('Choose Employer'), findsOneWidget);
        expect(
          find.text('Delhi Test Company (11000000000000002)'),
          findsOneWidget,
        );

        await tester.tap(find.text('Delhi Test Company (11000000000000002)'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Proceed'));
        await tester.pumpAndSettle();

        expect(fakeApi.lastSavedEmpCode, '11000000000000002');
        expect(find.textContaining('REQ2026001'), findsOneWidget);

        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();

        expect(find.text('Choose Patient'), findsOneWidget);
        expect(find.text('Pending for Approval'), findsOneWidget);

        await tester.pump(const Duration(seconds: 4));
      },
    );
  });
}
