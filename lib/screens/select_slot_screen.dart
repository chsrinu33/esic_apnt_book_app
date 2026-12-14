import 'package:flutter/material.dart';
import '../data/mock_data.dart';
import '../models/appointment_models.dart';
import '../theme/app_theme.dart';
import '../widgets/app_toast.dart';
import '../widgets/esic_app_bar.dart';
import '../widgets/esic_primary_button.dart';
import 'review_booking_screen.dart';

class SelectSlotScreen extends StatefulWidget {
  final String ipNumber;
  final String location;
  final PatientDependent patient;
  final String specialty;

  const SelectSlotScreen({
    super.key,
    required this.ipNumber,
    required this.location,
    required this.patient,
    required this.specialty,
  });

  @override
  State<SelectSlotScreen> createState() => _SelectSlotScreenState();
}

class _SelectSlotScreenState extends State<SelectSlotScreen> {
  DateTime _selectedDate = DateTime(2026, 12, 17);
  String _selectedSession = EsicMockData.sessions.first;
  int? _selectedSlotIndex;

  List<TimeSlot> get _currentSlots =>
      EsicMockData.slotsBySession[_selectedSession] ?? const [];

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final firstDate = DateTime(now.year, now.month, now.day);
    final initialDate = _selectedDate.isBefore(firstDate)
        ? firstDate
        : _selectedDate;

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: DateTime(now.year + 1, 12, 31),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: EsicColors.primaryMaroon,
              onPrimary: Colors.white,
              onSurface: EsicColors.textDark,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && mounted) {
      setState(() {
        _selectedDate = picked;
        _selectedSlotIndex = null;
      });
    }
  }

  void _onProceed() {
    if (_selectedSlotIndex == null) {
      AppToast.show(
        context,
        message: 'Please select an available time slot',
        type: AppToastType.error,
      );
      return;
    }

    final slot = _currentSlots[_selectedSlotIndex!];
    final draft = AppointmentDraft(
      location: widget.location,
      ipNumber: widget.ipNumber,
      patient: widget.patient,
      specialty: widget.specialty,
      appointmentDate: _selectedDate,
      session: _selectedSession,
      selectedSlot: slot,
    );

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReviewBookingScreen(draft: draft),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final slots = _currentSlots;

    return Scaffold(
      backgroundColor: EsicColors.scaffoldBg,
      appBar: const EsicAppBar(title: 'Select Date & Time'),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top Form Card matching Image 4
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
                      decoration: BoxDecoration(
                        color: EsicColors.cardBg,
                        borderRadius: BorderRadius.circular(18),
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
                          // 1. Dispensary/DCBO (Disabled, matching Image 4)
                          const Text(
                            'Dispensary/DCBO',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: EsicColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 15,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF6F6F7),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    widget.location,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      color: EsicColors.textMuted,
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                ),
                                const Icon(
                                  Icons.arrow_drop_down_rounded,
                                  color: EsicColors.textSecondary,
                                  size: 24,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),

                          // 2. Select Appointment Date
                          const Text(
                            'Select Appointment Date',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: EsicColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 10),
                          InkWell(
                            onTap: _pickDate,
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 15,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF6F6F7),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      formatEsicDate(_selectedDate),
                                      style: const TextStyle(
                                        fontSize: 14.5,
                                        color: EsicColors.textPrimary,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  const Icon(
                                    Icons.calendar_today_outlined,
                                    size: 18,
                                    color: EsicColors.textSecondary,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),

                          // 3. Select Session
                          const Text(
                            'Select Session',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: EsicColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 10),
                          DropdownButtonFormField<String>(
                            initialValue: _selectedSession,
                            isExpanded: true,
                            dropdownColor: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            icon: const Icon(
                              Icons.arrow_drop_down_rounded,
                              size: 24,
                              color: EsicColors.textSecondary,
                            ),
                            style: const TextStyle(
                              fontFamily: 'Montserrat',
                              fontSize: 14,
                              color: EsicColors.textMuted,
                              fontWeight: FontWeight.w400,
                            ),
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: const Color(0xFFF6F6F7),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 14,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                            ),
                            items: EsicMockData.sessions
                                .map(
                                  (session) => DropdownMenuItem<String>(
                                    value: session,
                                    child: Text(
                                      session,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontFamily: 'Montserrat',
                                        fontSize: 13.5,
                                        color: EsicColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              if (value != null) {
                                setState(() {
                                  _selectedSession = value;
                                  _selectedSlotIndex = null;
                                });
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // 4-Column Slot Grid matching Image 4
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: slots.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 4,
                        mainAxisSpacing: 14,
                        crossAxisSpacing: 12,
                        childAspectRatio: 1.48,
                      ),
                      itemBuilder: (context, index) {
                        final slot = slots[index];
                        final isSelected = _selectedSlotIndex == index;
                        return _SlotTile(
                          slot: slot,
                          isSelected: isSelected,
                          onTap: slot.status == SlotStatus.available
                              ? () => setState(() => _selectedSlotIndex = index)
                              : null,
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),

            // Bottom Legend Card & Proceed CTA (exact match to Image 4)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: EsicColors.cardBg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: EsicColors.borderLight),
                    ),
                    child: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _LegendItem(
                            color: EsicColors.slotAvailable,
                            label: 'Available',
                          ),
                          SizedBox(width: 12),
                          _LegendItem(
                            color: EsicColors.slotNA,
                            label: 'NA',
                          ),
                          SizedBox(width: 12),
                          _LegendItem(
                            color: EsicColors.slotSelected,
                            label: 'Selected',
                          ),
                          SizedBox(width: 12),
                          _LegendItem(
                            color: EsicColors.slotBooked,
                            label: 'Booked',
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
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
    );
  }
}

class _SlotTile extends StatelessWidget {
  final TimeSlot slot;
  final bool isSelected;
  final VoidCallback? onTap;

  const _SlotTile({
    required this.slot,
    required this.isSelected,
    this.onTap,
  });

  Color get _bgColor {
    if (isSelected) return EsicColors.slotSelected;
    switch (slot.status) {
      case SlotStatus.available:
        return EsicColors.slotAvailable;
      case SlotStatus.na:
        return EsicColors.slotNA;
      case SlotStatus.booked:
        return EsicColors.slotBooked;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _bgColor,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: isSelected
                ? Border.all(
                    color: const Color(0xFFE08B63),
                    width: 1.5,
                  )
                : null,
          ),
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                slot.time,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: EsicColors.textDark,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  slot.period,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: EsicColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendItem({
    required this.color,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 18,
          height: 18,
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(5),
            border: Border.all(color: color, width: 1.4),
          ),
          child: Container(
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2.5),
            ),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w400,
            color: EsicColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
