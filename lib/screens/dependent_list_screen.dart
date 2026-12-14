import 'package:flutter/material.dart';
import '../models/appointment_models.dart';
import '../theme/app_theme.dart';
import '../widgets/esic_app_bar.dart';
import 'specialty_screen.dart';

enum _AadhaarFilter { all, verified, notVerified }

class DependentListScreen extends StatefulWidget {
  final String ipNumber;
  final String location;
  final List<PatientDependent> dependents;

  const DependentListScreen({
    super.key,
    required this.ipNumber,
    required this.location,
    required this.dependents,
  });

  @override
  State<DependentListScreen> createState() => _DependentListScreenState();
}

class _DependentListScreenState extends State<DependentListScreen> {
  _AadhaarFilter _selectedFilter = _AadhaarFilter.all;

  List<PatientDependent> get _allDependents => widget.dependents;

  List<PatientDependent> get _filteredDependents {
    switch (_selectedFilter) {
      case _AadhaarFilter.all:
        return _allDependents;
      case _AadhaarFilter.verified:
        return _allDependents.where((p) => p.isAadhaarVerified).toList();
      case _AadhaarFilter.notVerified:
        return _allDependents.where((p) => !p.isAadhaarVerified).toList();
    }
  }

  int get _verifiedCount =>
      _allDependents.where((p) => p.isAadhaarVerified).length;

  int get _notVerifiedCount =>
      _allDependents.where((p) => !p.isAadhaarVerified).length;

  void _selectPatient(PatientDependent patient) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SpecialtyScreen(
          ipNumber: widget.ipNumber,
          location: widget.location,
          patient: patient,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dependents = _filteredDependents;

    return Scaffold(
      backgroundColor: EsicColors.scaffoldBg,
      appBar: const EsicAppBar(title: 'Choose Patient'),
      body: SafeArea(
        child: Column(
          children: [
            // Productive IP & Hospital context summary header
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: EsicColors.cardBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: EsicColors.borderLight),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: EsicColors.primaryMaroonLight,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.badge_outlined,
                                size: 14,
                                color: EsicColors.primaryMaroon,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'IP: ${widget.ipNumber}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: EsicColors.primaryMaroon,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${_allDependents.length} Members',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: EsicColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          Icons.local_hospital_outlined,
                          size: 15,
                          color: EsicColors.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            widget.location,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              color: EsicColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Quick Aadhaar Seeding Filter Chips
            Align(
              alignment: Alignment.centerLeft,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: Row(
                  children: [
                    _FilterChipButton(
                      label: 'All (${_allDependents.length})',
                      isSelected: _selectedFilter == _AadhaarFilter.all,
                      onTap: () =>
                          setState(() => _selectedFilter = _AadhaarFilter.all),
                    ),
                    const SizedBox(width: 8),
                    _FilterChipButton(
                      label: 'Verified ($_verifiedCount)',
                      isSelected: _selectedFilter == _AadhaarFilter.verified,
                      activeColor: EsicColors.verifiedText,
                      activeBg: EsicColors.verifiedBg,
                      onTap: () => setState(
                        () => _selectedFilter = _AadhaarFilter.verified,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _FilterChipButton(
                      label: 'Not Verified ($_notVerifiedCount)',
                      isSelected: _selectedFilter == _AadhaarFilter.notVerified,
                      activeColor: EsicColors.notVerifiedText,
                      activeBg: EsicColors.notVerifiedBg,
                      onTap: () => setState(
                        () => _selectedFilter = _AadhaarFilter.notVerified,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Dependent Cards List
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 20),
                itemCount: dependents.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final patient = dependents[index];
                  return _DependentPatientCard(
                    patient: patient,
                    onTap: () => _selectPatient(patient),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final Color activeColor;
  final Color activeBg;
  final VoidCallback onTap;

  const _FilterChipButton({
    required this.label,
    required this.isSelected,
    this.activeColor = EsicColors.primaryMaroon,
    this.activeBg = EsicColors.primaryMaroonLight,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? activeBg : EsicColors.cardBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? activeColor.withValues(alpha: 0.45) : EsicColors.borderLight,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            color: isSelected ? activeColor : EsicColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _DependentPatientCard extends StatelessWidget {
  final PatientDependent patient;
  final VoidCallback onTap;

  const _DependentPatientCard({
    required this.patient,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isVerified = patient.isAadhaarVerified;

    return Material(
      color: EsicColors.cardBg,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFECECEE)),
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
              // Patient Name Header Row
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: EsicColors.primaryMaroonLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      patient.initials,
                      style: const TextStyle(
                        fontSize: 14,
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
                          patient.name,
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: EsicColors.textDark,
                          ),
                        ),
                        if (patient.ageGender.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            patient.ageGender,
                            style: const TextStyle(
                              fontSize: 12,
                              color: EsicColors.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Relationship & UHID Grid (matching Screenshot 2)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 5,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Relationship',
                          style: TextStyle(
                            fontSize: 12,
                            color: EsicColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          patient.relationship,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: EsicColors.textDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 6,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'UHID',
                          style: TextStyle(
                            fontSize: 12,
                            color: EsicColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          patient.uhid.isEmpty ? 'Not Assigned' : patient.uhid,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: patient.uhid.isEmpty
                                ? EsicColors.textMuted
                                : EsicColors.textDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Divider(height: 1, color: Color(0xFFF0F0F2)),
              ),

              // Aadhaar Seeding Status + Signature "Next" Pill Button
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Aadhaar Seeding',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: EsicColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: isVerified
                                ? EsicColors.verifiedBg
                                : EsicColors.notVerifiedBg,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isVerified
                                  ? EsicColors.verifiedBorder
                                  : EsicColors.notVerifiedBorder,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isVerified
                                    ? Icons.verified_rounded
                                    : Icons.gpp_maybe_rounded,
                                size: 14,
                                color: isVerified
                                    ? EsicColors.verifiedText
                                    : EsicColors.notVerifiedText,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                patient.aadhaarStatusLabel,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: isVerified
                                      ? EsicColors.verifiedText
                                      : EsicColors.notVerifiedText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Signature ESIC Blush "Next" Pill Button
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: EsicColors.primaryMaroonLight,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Next',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: EsicColors.primaryMaroon,
                          ),
                        ),
                        SizedBox(width: 4),
                        Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 12,
                          color: EsicColors.primaryMaroon,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
