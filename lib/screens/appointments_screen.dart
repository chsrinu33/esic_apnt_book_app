import 'package:flutter/material.dart';
import '../models/appointment_models.dart';
import '../theme/app_theme.dart';
import '../widgets/app_toast.dart';
import '../widgets/esic_app_bar.dart';
import 'select_slot_screen.dart';

class AppointmentsScreen extends StatefulWidget {
  final BookedAppointment bookedAppointment;

  const AppointmentsScreen({
    super.key,
    required this.bookedAppointment,
  });

  @override
  State<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends State<AppointmentsScreen> {
  int _selectedTabIndex = 0; // 0 = Upcoming, 1 = History
  late final List<BookedAppointment> _upcomingAppointments;
  late final List<BookedAppointment> _historyAppointments;

  @override
  void initState() {
    super.initState();
    _upcomingAppointments = [widget.bookedAppointment];
    _historyAppointments = [
      BookedAppointment(
        draft: AppointmentDraft(
          location: widget.bookedAppointment.draft.location,
          ipNumber: widget.bookedAppointment.draft.ipNumber,
          patient: widget.bookedAppointment.draft.patient,
          specialty: 'General Medicine',
          appointmentDate: DateTime(2026, 11, 20),
          session: 'Morning Session 00:00 - 12:00 PM',
          selectedSlot: const TimeSlot(time: '11:00', period: 'AM'),
        ),
        referenceNumber: '1112209841',
        checkInNumber: '391408',
        mobileNumber: widget.bookedAppointment.mobileNumber,
        status: 'Completed',
      ),
    ];
  }

  void _navigateToChoosePatient() {
    Navigator.of(context).popUntil((route) {
      return route.isFirst || route.settings.name == 'dependent_list';
    });
  }

  Future<void> _handleCancel(BookedAppointment appointment) async {
    final confirm = await showModalBottomSheet<bool>(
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
            32,
            24,
            MediaQuery.of(sheetContext).padding.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Are you sure, You want to Cancel your\nAppointment?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  height: 1.45,
                  fontWeight: FontWeight.w500,
                  color: EsicColors.textDark,
                ),
              ),
              const SizedBox(height: 28),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 46,
                      child: TextButton(
                        onPressed: () => Navigator.of(sheetContext).pop(false),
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

    if (confirm == true && mounted) {
      setState(() {
        _upcomingAppointments.remove(appointment);
        _historyAppointments.insert(
          0,
          appointment.copyWith(status: 'Cancelled'),
        );
      });
      AppToast.show(
        context,
        message: 'Appointment Cancelled',
        subtitle: 'Ref: ${appointment.referenceNumber}',
        type: AppToastType.info,
      );
    }
  }

  void _handleReschedule(BookedAppointment appointment) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SelectSlotScreen(
          ipNumber: appointment.draft.ipNumber,
          location: appointment.draft.location,
          patient: appointment.draft.patient,
          specialty: appointment.draft.specialty,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeList = _selectedTabIndex == 0
        ? _upcomingAppointments
        : _historyAppointments;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _navigateToChoosePatient();
        }
      },
      child: Scaffold(
        backgroundColor: EsicColors.scaffoldBg,
        appBar: EsicAppBar(
          title: 'Appointments',
          onBack: _navigateToChoosePatient,
        ),
        body: SafeArea(
          child: Column(
            children: [
              // Upcoming / History Segmented Tab Pill (matching screenshot)
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
                child: Container(
                  height: 48,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F1F2),
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _SegmentTab(
                          label: 'Upcoming',
                          isSelected: _selectedTabIndex == 0,
                          onTap: () => setState(() => _selectedTabIndex = 0),
                        ),
                      ),
                      Expanded(
                        child: _SegmentTab(
                          label: 'History',
                          isSelected: _selectedTabIndex == 1,
                          onTap: () => setState(() => _selectedTabIndex = 1),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Appointments List
              Expanded(
                child: activeList.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.event_note_outlined,
                                size: 54,
                                color: EsicColors.textMuted.withValues(
                                  alpha: 0.6,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                _selectedTabIndex == 0
                                    ? 'No upcoming appointments'
                                    : 'No appointment history',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                  color: EsicColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                        itemCount: activeList.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 16),
                        itemBuilder: (context, index) {
                          final item = activeList[index];
                          return _AppointmentCard(
                            appointment: item,
                            isUpcoming: _selectedTabIndex == 0,
                            onCancel: () => _handleCancel(item),
                            onReschedule: () => _handleReschedule(item),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SegmentTab extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _SegmentTab({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(24),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 15,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            color: isSelected ? EsicColors.textDark : EsicColors.textMuted,
          ),
        ),
      ),
    );
  }
}

class _AppointmentCard extends StatelessWidget {
  final BookedAppointment appointment;
  final bool isUpcoming;
  final VoidCallback onCancel;
  final VoidCallback onReschedule;

  const _AppointmentCard({
    required this.appointment,
    required this.isUpcoming,
    required this.onCancel,
    required this.onReschedule,
  });

  Color get _badgeBg {
    switch (appointment.status) {
      case 'Booked':
        return const Color(0xFFCEF9B3);
      case 'Cancelled':
        return const Color(0xFFFFADAD);
      default:
        return const Color(0xFFE0F2FE);
    }
  }

  Color get _badgeText {
    switch (appointment.status) {
      case 'Booked':
        return const Color(0xFF307208);
      case 'Cancelled':
        return const Color(0xFF7A0000);
      default:
        return const Color(0xFF0369A1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final draft = appointment.draft;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: EsicColors.primaryMaroon,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: EsicColors.primaryMaroon.withValues(alpha: 0.22),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Top-right "Booked" Status Ribbon (matching screenshot)
          Positioned(
            top: 0,
            right: 20,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: _badgeBg,
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(10),
                ),
              ),
              child: Text(
                appointment.status,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: _badgeText,
                ),
              ),
            ),
          ),

          // Main Card Content
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 26, 18, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Avatar + Patient Name & Specialty
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.person_rounded,
                        color: EsicColors.primaryMaroon,
                        size: 32,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 68),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              draft.patient.name.toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                                letterSpacing: 0.2,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              draft.specialty,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w400,
                                color: Colors.white.withValues(alpha: 0.88),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Date & Time Row (matching screenshot alignment)
                Padding(
                  padding: const EdgeInsets.only(left: 64),
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      const Icon(
                        Icons.calendar_today_outlined,
                        size: 15,
                        color: Colors.white,
                      ),
                      Text(
                        formatEsicDateWithWeekday(draft.appointmentDate),
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w400,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        '|',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Colors.white.withValues(alpha: 0.75),
                        ),
                      ),
                      const Icon(
                        Icons.access_time_rounded,
                        size: 15,
                        color: Colors.white,
                      ),
                      Text(
                        draft.selectedSlot.displayLabel,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // Reference Number | Check-in No. Row
                Padding(
                  padding: const EdgeInsets.only(left: 64),
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          flex: 5,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Reference Number',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: Colors.white.withValues(alpha: 0.78),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                appointment.referenceNumber,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          width: 1,
                          margin: const EdgeInsets.symmetric(horizontal: 12),
                          color: Colors.white.withValues(alpha: 0.5),
                        ),
                        Expanded(
                          flex: 6,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Check-in No.',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: Colors.white.withValues(alpha: 0.78),
                                ),
                              ),
                              const SizedBox(height: 5),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Text(
                                  appointment.checkInNumber,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: EsicColors.primaryMaroon,
                                    letterSpacing: 0.6,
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

                // Cancel & Reschedule Buttons (for Upcoming)
                if (isUpcoming) ...[
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 42,
                          child: OutlinedButton(
                            onPressed: onCancel,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: const BorderSide(
                                color: Colors.white,
                                width: 1.2,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(22),
                              ),
                            ),
                            child: const Text(
                              'Cancel',
                              style: TextStyle(
                                fontFamily: 'Montserrat',
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: SizedBox(
                          height: 42,
                          child: ElevatedButton(
                            onPressed: onReschedule,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: EsicColors.primaryMaroon,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(22),
                              ),
                            ),
                            child: const Text(
                              'Reschedule',
                              style: TextStyle(
                                fontFamily: 'Montserrat',
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
