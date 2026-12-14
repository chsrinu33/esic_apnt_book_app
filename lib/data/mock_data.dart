import '../models/appointment_models.dart';

class EsicMockData {
  static const String staticLocation = 'Basaidarapur, DL (ESIC Model Hosp.)';

  static const List<PatientDependent> dependents = [
    PatientDependent(
      id: '1',
      name: 'RAJESH ROY',
      relationship: 'Self',
      uhid: 'DROH.0000004592',
      isAadhaarVerified: true,
      ageGender: '38 Yrs • Male',
    ),
    PatientDependent(
      id: '2',
      name: 'MEERA ROY',
      relationship: 'Dependant mother',
      uhid: 'HALA.0000002484',
      isAadhaarVerified: true,
      ageGender: '62 Yrs • Female',
    ),
    PatientDependent(
      id: '3',
      name: 'SURESH ROY',
      relationship: 'Dependant father',
      uhid: '',
      isAadhaarVerified: false,
      ageGender: '66 Yrs • Male',
    ),
    PatientDependent(
      id: '4',
      name: 'AARNA',
      relationship: 'Dependant unmarried daughter',
      uhid: 'ANDM.0000130472',
      isAadhaarVerified: true,
      ageGender: '14 Yrs • Female',
    ),
  ];

  /// Exact specialties shown in Screen 3 plus common ESIC specialties.
  static const List<String> specialties = [
    'Anaesthesiology',
    'Casualty / Emergency',
    'Dental',
    'Dispensary Clinic',
    'ECG (Electrocardiography)',
    'ENT (Otorhinolaryngology)',
    'General Medicine',
    'General Surgery',
    'Ophthalmology',
    'Orthopaedics',
    'Paediatrics',
  ];

  static const List<String> sessions = [
    'Morning Session 00:00 - 12:00 PM',
    'Afternoon Session 12:00 - 04:00 PM',
    'Evening Session 04:00 - 08:00 PM',
  ];

  static Map<String, List<TimeSlot>> get slotsBySession => {
        'Morning Session 00:00 - 12:00 PM': const [
          TimeSlot(time: '10:30', period: 'AM'),
          TimeSlot(time: '10:40', period: 'AM'),
          TimeSlot(time: '10:50', period: 'AM'),
          TimeSlot(time: '11:00', period: 'AM'),
          TimeSlot(time: '11:10', period: 'AM'),
          TimeSlot(time: '11:20', period: 'AM'),
          TimeSlot(time: '11:30', period: 'AM'),
          TimeSlot(time: '11:40', period: 'AM'),
          TimeSlot(time: '11:50', period: 'AM'),
          TimeSlot(time: '12:00', period: 'PM'),
        ],
        'Afternoon Session 12:00 - 04:00 PM': const [
          TimeSlot(time: '12:30', period: 'PM'),
          TimeSlot(time: '12:40', period: 'PM', status: SlotStatus.booked),
          TimeSlot(time: '12:50', period: 'PM'),
          TimeSlot(time: '01:00', period: 'PM'),
          TimeSlot(time: '01:10', period: 'PM', status: SlotStatus.na),
          TimeSlot(time: '01:20', period: 'PM'),
          TimeSlot(time: '01:30', period: 'PM'),
          TimeSlot(time: '01:40', period: 'PM'),
        ],
        'Evening Session 04:00 - 08:00 PM': const [
          TimeSlot(time: '04:30', period: 'PM'),
          TimeSlot(time: '04:40', period: 'PM'),
          TimeSlot(time: '04:50', period: 'PM', status: SlotStatus.booked),
          TimeSlot(time: '05:00', period: 'PM'),
          TimeSlot(time: '05:10', period: 'PM'),
          TimeSlot(time: '05:20', period: 'PM'),
        ],
      };
}
