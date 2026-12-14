import 'dart:convert';
import 'package:esic_demo_app/main.dart';
import 'package:esic_demo_app/models/appointment_models.dart';
import 'package:esic_demo_app/services/esic_api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _MockEsicApiService extends EsicApiService {
  String? lastRequestedIp;

  @override
  Future<List<PatientDependent>> fetchLiveListDetails(String ipNumber) async {
    lastRequestedIp = ipNumber;
    final sampleResponse = jsonEncode({
      'InsuredPersonFamilyDetails': [
        {
          'name': 'RAJESH ROY',
          'relation': 'Self',
          'gender': 'Male',
          'age': '38',
          'uHID': 'DROH.0000004592',
          'Aadhaarstatus': 'Verified',
        },
        {
          'name': 'MEERA ROY',
          'relation': 'Dependant mother',
          'gender': 'Female',
          'age': '62',
          'uHID': 'HALA.0000002484',
          'Aadhaarstatus': 'Verified',
        },
        {
          'name': 'SURESH ROY',
          'relation': 'Dependant father',
          'gender': 'M',
          'age': '66',
          'uHID': '',
          'Aadhaarstatus': 'Not Verified',
        },
        {
          'name': 'AARNA',
          'relation': 'Dependant unmarried daughter',
          'gender': 'F',
          'age': '14',
          'uHID': 'ANDM.0000130472',
          'Aadhaarstatus': 'Verified',
        },
      ],
    });
    return EsicApiService.parseFamilyDetailsResponse(sampleResponse);
  }
}

void main() {
  test('Parses InsuredPersonFamilyDetails keys accurately', () {
    final jsonStr = jsonEncode({
      'InsuredPersonFamilyDetails': [
        {
          'name': 'MEERA ROY',
          'relation': 'Dependant mother',
          'gender': 'F',
          'age': '62',
          'uHID': 'HALA.0000002484',
          'Aadhaarstatus': 'Verified',
        },
        {
          'name': 'SURESH ROY',
          'relation': 'Dependant father',
          'gender': 'Male',
          'age': '66',
          'uHID': null,
          'Aadhaarstatus': 'Not Verified',
        },
      ],
    });

    final result = EsicApiService.parseFamilyDetailsResponse(jsonStr);
    expect(result.length, 2);
    expect(result[0].name, 'MEERA ROY');
    expect(result[0].relationship, 'Dependant mother');
    expect(result[0].ageGender, '62 Yrs • Female');
    expect(result[0].uhid, 'HALA.0000002484');
    expect(result[0].isAadhaarVerified, isTrue);

    expect(result[1].name, 'SURESH ROY');
    expect(result[1].uhid, '');
    expect(result[1].isAadhaarVerified, isFalse);
  });

  testWidgets('Full ESIC Demo App UI booking flow smoke test', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final mockApi = _MockEsicApiService();
    await tester.pumpWidget(EsicDemoApp(apiService: mockApi));

    // Screen 1: Login Screen (ESIC Logo present, "ESIC Login" text removed)
    expect(find.text('ESIC Login'), findsNothing);
    expect(find.byType(Image), findsOneWidget);
    expect(find.text('Select Location'), findsOneWidget);
    expect(find.text('Basaidarapur, DL (ESIC Model Hosp.)'), findsOneWidget);
    expect(find.text('Enter IP Number'), findsOneWidget);
    expect(find.text('Get the Details'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, '1111111111');
    await tester.tap(find.text('Get the Details'));
    await tester.pumpAndSettle();

    expect(mockApi.lastRequestedIp, '1111111111');

    // Screen 2: Choose Patient populated from API response
    expect(find.text('Choose Patient'), findsOneWidget);
    expect(find.text('MEERA ROY'), findsOneWidget);
    expect(find.text('62 Yrs • Female'), findsOneWidget);
    expect(find.text('Aadhaar Seeding'), findsWidgets);
    expect(find.text('Verified'), findsWidgets);

    // Verify Not Verified filter chip shows Not Verified status badge
    await tester.ensureVisible(find.text('Not Verified (1)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Not Verified (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Not Verified'), findsOneWidget);
    expect(find.text('SURESH ROY'), findsOneWidget);

    // Switch back to All and select MEERA ROY
    await tester.ensureVisible(find.text('All (4)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All (4)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('MEERA ROY'));
    await tester.pumpAndSettle();

    // Screen 3: Appointment Specialty Screen
    expect(find.text('Appointment'), findsOneWidget);
    expect(find.text('Specialty'), findsOneWidget);
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dispensary Clinic').last);
    await tester.pumpAndSettle();

    // Trigger FaceRD verification sheet & simulate Face Match
    await tester.tap(find.text('Proceed'));
    await tester.pumpAndSettle();
    expect(find.text('Aadhaar FaceRD Verification'), findsOneWidget);

    await tester.tap(find.text('Face Match'));
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pumpAndSettle();

    // Screen 4: Select Date & Time
    expect(find.text('Select Date & Time'), findsOneWidget);
    expect(find.text('10:40'), findsOneWidget);
    await tester.tap(find.text('10:40'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Proceed'));
    await tester.pumpAndSettle();

    // Screen 5: Review Booking
    expect(find.text('Review Booking'), findsOneWidget);
    expect(find.text('Dispensary Clinic'), findsOneWidget);
    await tester.tap(find.text('Book appointment'));
    await tester.pumpAndSettle();

    // Confirmation Bottom Sheet (Screen 6)
    expect(
      find.text('Are you sure, You want to Book your\nAppointment'),
      findsOneWidget,
    );
    await tester.tap(find.text('Yes'));
    await tester.pumpAndSettle();

    // Confirmation Toast & redirect to new Appointments Screen
    expect(find.text('Appointment Booked Successfully!'), findsOneWidget);
    expect(find.text('Appointments'), findsOneWidget);
    expect(find.text('Upcoming'), findsOneWidget);
    expect(find.text('History'), findsOneWidget);
    expect(find.text('Booked'), findsOneWidget);
    expect(find.text('Reference Number'), findsOneWidget);
    expect(find.text('Check-in No.'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Reschedule'), findsOneWidget);
    expect(find.text('Book appointment'), findsNothing);

    // Let toast timer finish cleanly
    await tester.pump(const Duration(seconds: 5));
  });
}
