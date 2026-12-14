import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/appointment_models.dart';
import '../theme/app_theme.dart';
import '../widgets/app_toast.dart';
import '../widgets/esic_app_bar.dart';
import '../widgets/esic_primary_button.dart';
import 'appointments_screen.dart';

class ReviewBookingScreen extends StatefulWidget {
  final AppointmentDraft draft;

  const ReviewBookingScreen({
    super.key,
    required this.draft,
  });

  @override
  State<ReviewBookingScreen> createState() => _ReviewBookingScreenState();
}

class _ReviewBookingScreenState extends State<ReviewBookingScreen> {
  final TextEditingController _mobileController = TextEditingController(
    text: '9946750592',
  );
  bool _saveMobileNumber = false;

  @override
  void dispose() {
    _mobileController.dispose();
    super.dispose();
  }

  void _onBookAppointmentTap() {
    FocusScope.of(context).unfocus();
    final mobile = _mobileController.text.trim();

    if (mobile.length != 10) {
      AppToast.show(
        context,
        message: 'Please enter a valid 10-digit Mobile Number',
        type: AppToastType.error,
      );
      return;
    }

    _showConfirmationBottomSheet();
  }

  /// Confirmation Bottom Sheet matching Screenshot 6 exactly.
  Future<void> _showConfirmationBottomSheet() async {
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.48),
      builder: (sheetContext) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: EdgeInsets.fromLTRB(
            24,
            34,
            24,
            MediaQuery.of(sheetContext).padding.bottom + 26,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Are you sure, You want to Book your\nAppointment',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  height: 1.45,
                  fontWeight: FontWeight.w500,
                  color: EsicColors.textDark,
                ),
              ),
              const SizedBox(height: 30),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 46,
                      child: TextButton(
                        onPressed: () => Navigator.of(sheetContext).pop(false),
                        style: TextButton.styleFrom(
                          foregroundColor: EsicColors.primaryMaroon,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                        ),
                        child: const Text(
                          'No',
                          style: TextStyle(
                            fontFamily: 'Montserrat',
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: EsicColors.primaryMaroon,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: SizedBox(
                      height: 46,
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(sheetContext).pop(true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: EsicColors.primaryMaroon,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                        ),
                        child: const Text(
                          'Yes',
                          style: TextStyle(
                            fontFamily: 'Montserrat',
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );

    if (confirmed == true && mounted) {
      // Requirement 6: Appointment book confirmation toast message
      final dateStr = formatEsicDate(widget.draft.appointmentDate);
      final slotStr = widget.draft.selectedSlot.displayLabel;

      final rng = Random();
      final referenceNumber =
          '1112${(100000 + rng.nextInt(900000)).toString()}';
      final checkInNumber = (100000 + rng.nextInt(900000)).toString();

      final bookedAppointment = BookedAppointment(
        draft: widget.draft,
        referenceNumber: referenceNumber,
        checkInNumber: checkInNumber,
        mobileNumber: _mobileController.text.trim(),
      );

      AppToast.show(
        context,
        message: 'Appointment Booked Successfully!',
        subtitle: '${widget.draft.patient.name} • $dateStr | $slotStr',
        type: AppToastType.success,
        duration: const Duration(seconds: 4),
      );

      // Redirect to the new Appointments screen showing Booked status & Check-in No.
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => AppointmentsScreen(
            bookedAppointment: bookedAppointment,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final draft = widget.draft;
    final dateAndTime =
        '${formatEsicDate(draft.appointmentDate)} |\n${draft.selectedSlot.displayLabel}';

    return Scaffold(
      backgroundColor: EsicColors.scaffoldBg,
      appBar: const EsicAppBar(title: 'Review Booking'),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 20),
                child: Column(
                  children: [
                    // Card 1: Booking Summary Card (matching Image 5)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
                      decoration: BoxDecoration(
                        color: EsicColors.cardBg,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 12,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            draft.patient.name.toUpperCase(),
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w600,
                              color: EsicColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: _ReviewField(
                                  label: 'IP Number',
                                  value: draft.ipNumber,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: _ReviewField(
                                  label: 'Specialty',
                                  value: draft.specialty,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: _ReviewField(
                                  label: 'My Health Center',
                                  value: draft.location,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: _ReviewField(
                                  label: 'Date and Time',
                                  value: dateAndTime,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Card 2: Mobile Number & Checkbox Card (matching Image 5 & 6)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
                      decoration: BoxDecoration(
                        color: EsicColors.cardBg,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 12,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Enter Mobile Number',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w500,
                              color: EsicColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _mobileController,
                            keyboardType: TextInputType.phone,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(10),
                            ],
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: EsicColors.textSecondary,
                              letterSpacing: 0.3,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Enter 10-digit mobile number',
                              hintStyle: const TextStyle(
                                fontSize: 14,
                                color: EsicColors.textMuted,
                              ),
                              filled: true,
                              fillColor: EsicColors.primaryMaroonSoft,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 16,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                  color: EsicColors.primaryMaroon,
                                  width: 1.2,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                  color: EsicColors.primaryMaroon,
                                  width: 1.6,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          InkWell(
                            onTap: () {
                              setState(
                                () => _saveMobileNumber = !_saveMobileNumber,
                              );
                            },
                            borderRadius: BorderRadius.circular(8),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: Checkbox(
                                      value: _saveMobileNumber,
                                      onChanged: (val) {
                                        setState(
                                          () =>
                                              _saveMobileNumber = val ?? false,
                                        );
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  const Expanded(
                                    child: Text(
                                      'Save mobile number for further\ncommunication.',
                                      style: TextStyle(
                                        fontSize: 13,
                                        height: 1.4,
                                        color: EsicColors.textMuted,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Bottom Book appointment CTA
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 18),
              child: EsicPrimaryButton(
                label: 'Book appointment',
                onPressed: _onBookAppointmentTap,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReviewField extends StatelessWidget {
  final String label;
  final String value;

  const _ReviewField({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            color: EsicColors.textMuted,
            fontWeight: FontWeight.w400,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13.5,
            height: 1.35,
            fontWeight: FontWeight.w600,
            color: EsicColors.textDark,
          ),
        ),
      ],
    );
  }
}
