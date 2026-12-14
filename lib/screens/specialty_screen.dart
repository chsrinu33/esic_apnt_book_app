import 'package:flutter/material.dart';
import '../data/mock_data.dart';
import '../models/appointment_models.dart';
import '../theme/app_theme.dart';
import '../widgets/app_toast.dart';
import '../widgets/esic_app_bar.dart';
import '../widgets/esic_primary_button.dart';
import '../widgets/facerd_verification_sheet.dart';
import 'select_slot_screen.dart';

class SpecialtyScreen extends StatefulWidget {
  final String ipNumber;
  final String location;
  final PatientDependent patient;

  const SpecialtyScreen({
    super.key,
    required this.ipNumber,
    required this.location,
    required this.patient,
  });

  @override
  State<SpecialtyScreen> createState() => _SpecialtyScreenState();
}

class _SpecialtyScreenState extends State<SpecialtyScreen> {
  String? _selectedSpecialty;

  Future<void> _onProceed() async {
    if (_selectedSpecialty == null || _selectedSpecialty!.isEmpty) {
      AppToast.show(
        context,
        message: 'Please select Speciality',
        type: AppToastType.error,
      );
      return;
    }

    // Requirement 4: Verify face with Aadhaar FaceRD app and continue if face matches
    final bool isFaceMatched = await showFaceRDVerificationSheet(
      context,
      patient: widget.patient,
      specialty: _selectedSpecialty!,
    );

    if (!mounted) return;

    if (isFaceMatched) {
      AppToast.show(
        context,
        message: 'Face Verified Successfully',
        subtitle: 'Proceeding to slot selection...',
        type: AppToastType.success,
        duration: const Duration(seconds: 2),
      );

      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => SelectSlotScreen(
            ipNumber: widget.ipNumber,
            location: widget.location,
            patient: widget.patient,
            specialty: _selectedSpecialty!,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isVerified = widget.patient.isAadhaarVerified;

    return Scaffold(
      backgroundColor: EsicColors.scaffoldBg,
      appBar: const EsicAppBar(title: 'Appointment'),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
          child: Column(
            children: [
              // Selected Patient Context Strip (read-only)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: EsicColors.cardBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: EsicColors.borderLight),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: EsicColors.primaryMaroonLight,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        widget.patient.initials,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: EsicColors.primaryMaroon,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.patient.name,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: EsicColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            widget.patient.relationship,
                            style: const TextStyle(
                              fontSize: 12,
                              color: EsicColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isVerified
                            ? EsicColors.verifiedBg
                            : EsicColors.notVerifiedBg,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        isVerified ? 'Aadhaar Verified' : 'Not Verified',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: isVerified
                              ? EsicColors.verifiedText
                              : EsicColors.notVerifiedText,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Main Card with ONLY Specialty Dropdown (matching Screen 3)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
                decoration: BoxDecoration(
                  color: EsicColors.cardBg,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Specialty',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: EsicColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedSpecialty,
                      isExpanded: true,
                      menuMaxHeight: 340,
                      borderRadius: BorderRadius.circular(14),
                      dropdownColor: Colors.white,
                      elevation: 6,
                      icon: const Icon(
                        Icons.arrow_drop_down_rounded,
                        size: 28,
                        color: EsicColors.textSecondary,
                      ),
                      hint: const Text(
                        'Please select Speciality',
                        style: TextStyle(
                          fontSize: 14.5,
                          color: EsicColors.textMuted,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      style: const TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 14.5,
                        fontWeight: FontWeight.w500,
                        color: EsicColors.textDark,
                      ),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xFFF6F6F7),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 15,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: EsicColors.primaryMaroon,
                            width: 1.3,
                          ),
                        ),
                      ),
                      items: [
                        const DropdownMenuItem<String>(
                          value: null,
                          enabled: false,
                          child: Text(
                            'Please select Speciality',
                            style: TextStyle(
                              fontFamily: 'Montserrat',
                              fontSize: 14.5,
                              color: EsicColors.textSecondary,
                            ),
                          ),
                        ),
                        ...EsicMockData.specialties.map(
                          (specialty) => DropdownMenuItem<String>(
                            value: specialty,
                            child: Text(
                              specialty,
                              style: const TextStyle(
                                fontFamily: 'Montserrat',
                                fontSize: 14.5,
                                color: EsicColors.textDark,
                              ),
                            ),
                          ),
                        ),
                      ],
                      onChanged: (value) {
                        setState(() => _selectedSpecialty = value);
                      },
                    ),
                    const SizedBox(height: 16),

                    // Subtle info note about FaceRD step
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: EsicColors.primaryMaroonSoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.face_retouching_natural_rounded,
                            size: 18,
                            color: EsicColors.primaryMaroon,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Aadhaar FaceRD verification will be triggered before proceeding to slot selection.',
                              style: TextStyle(
                                fontSize: 11.5,
                                height: 1.4,
                                color: EsicColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    EsicPrimaryButton(
                      label: 'Proceed',
                      onPressed: _onProceed,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
