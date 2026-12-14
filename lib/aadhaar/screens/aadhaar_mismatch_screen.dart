import 'package:flutter/material.dart';
import '../../models/appointment_models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/esic_app_bar.dart';
import '../../widgets/esic_primary_button.dart';
import '../models/aadhaar_models.dart';
import '../services/aadhaar_api_service.dart';
import '../utils/aadhaar_constants.dart';
import 'aadhaar_choose_employer_screen.dart';

/// Comparative ESIC vs UIDAI mismatch review screen reused from
/// `ask_appointment_app`'s `AadhaarDetailsMismatchScreen` &
/// `VerifyIPAadhaarMismatchScreen`.
class AadhaarMismatchScreen extends StatefulWidget {
  final String ipNumber;
  final PatientDependent patient;
  final String aadhaarRefNo;
  final AadhaarKycData aadhaarKyc;
  final String authType;
  final AadhaarApiService? aadhaarApiService;

  const AadhaarMismatchScreen({
    super.key,
    required this.ipNumber,
    required this.patient,
    required this.aadhaarRefNo,
    required this.aadhaarKyc,
    required this.authType,
    this.aadhaarApiService,
  });

  @override
  State<AadhaarMismatchScreen> createState() => _AadhaarMismatchScreenState();
}

class _AadhaarMismatchScreenState extends State<AadhaarMismatchScreen> {
  bool _isAbhaChecked = true;
  String _pickedDobForKyc = '';

  bool get _isSelf =>
      widget.patient.relationship.trim().toLowerCase() == 'self';

  Future<void> _pickDobForYearOnly() async {
    final year = int.tryParse(widget.aadhaarKyc.dob.trim());
    if (year == null) return;

    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(year, 1, 1),
      firstDate: DateTime(year, 1, 1),
      lastDate: DateTime(year, 12, 31),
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
      final dd = picked.day.toString().padLeft(2, '0');
      final mm = picked.month.toString().padLeft(2, '0');
      setState(() {
        _pickedDobForKyc = '$dd-$mm-${picked.year}';
      });
    }
  }

  Future<void> _onProceed() async {
    if (!_isAbhaChecked) {
      AppToast.show(
        context,
        message: 'Please select ABHA declaration',
        type: AppToastType.error,
      );
      return;
    }

    final result = await Navigator.of(context).push<AadhaarVerificationResult>(
      MaterialPageRoute(
        builder: (_) => AadhaarChooseEmployerScreen(
          ipNumber: widget.ipNumber,
          patient: widget.patient,
          aadhaarRefNo: widget.aadhaarRefNo,
          aadhaarKyc: widget.aadhaarKyc,
          dobText: _pickedDobForKyc,
          isOnlyYear: widget.aadhaarKyc.isOnlyYearInDob && _pickedDobForKyc.isNotEmpty,
          authType: widget.authType,
          aadhaarApiService: widget.aadhaarApiService,
        ),
      ),
    );

    if (!mounted) return;
    if (result != null) {
      Navigator.of(context).pop(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final esicDob = AadhaarConstants.formatDobForApi(widget.patient.dateOfBirth);
    final uidaiDob = _pickedDobForKyc.isNotEmpty
        ? _pickedDobForKyc
        : widget.aadhaarKyc.dob;

    return Scaffold(
      backgroundColor: EsicColors.scaffoldBg,
      appBar: const EsicAppBar(title: 'ESIC/Aadhaar Details Mismatch'),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Alert Banner
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: EsicColors.notVerifiedBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: EsicColors.notVerifiedBorder),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      color: EsicColors.notVerifiedText,
                      size: 20,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        AadhaarConstants.aadhaarMismatchAlertMsg,
                        style: TextStyle(
                          color: EsicColors.notVerifiedText,
                          fontWeight: FontWeight.w600,
                          fontSize: 12.5,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Comparative Details Card (ESIC vs UIDAI)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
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
                      AadhaarConstants.aadhaarMismatchConsentMsg,
                      style: TextStyle(
                        color: EsicColors.textSecondary,
                        fontSize: 12,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 14),
                    _buildTableHeader(),
                    _buildTableRow(
                      label: 'Name',
                      esicValue: widget.patient.name,
                      uidaiValue: widget.aadhaarKyc.name,
                      isMismatch: widget.aadhaarKyc.matchName
                          .toLowerCase()
                          .contains('mismatch'),
                    ),
                    const Divider(height: 1, color: Color(0xFFF0F0F2)),
                    _buildTableRow(
                      label: 'DOB',
                      esicValue: esicDob.isNotEmpty ? esicDob : 'N/A',
                      uidaiValue: uidaiDob.isNotEmpty ? uidaiDob : 'N/A',
                      isMismatch: widget.aadhaarKyc.matchDob
                          .toLowerCase()
                          .contains('mismatch'),
                      uidaiAction: widget.aadhaarKyc.isOnlyYearInDob
                          ? InkWell(
                              onTap: _pickDobForYearOnly,
                              child: const Padding(
                                padding: EdgeInsets.only(top: 4),
                                child: Text(
                                  'Select DOB',
                                  style: TextStyle(
                                    color: EsicColors.primaryMaroon,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    decoration: TextDecoration.underline,
                                    decorationColor: EsicColors.primaryMaroon,
                                  ),
                                ),
                              ),
                            )
                          : null,
                    ),
                    const Divider(height: 1, color: Color(0xFFF0F0F2)),
                    _buildTableRow(
                      label: 'Gender',
                      esicValue: widget.patient.gender.isNotEmpty
                          ? widget.patient.gender
                          : 'N/A',
                      uidaiValue: widget.aadhaarKyc.gender.isNotEmpty
                          ? widget.aadhaarKyc.gender
                          : 'N/A',
                      isMismatch: widget.aadhaarKyc.matchGender
                          .toLowerCase()
                          .contains('mismatch'),
                    ),
                    if (_isSelf) ...[
                      const Divider(height: 1, color: Color(0xFFF0F0F2)),
                      _buildTableRow(
                        label: 'Father/Husband Name',
                        esicValue: widget.patient.fatherHusbandName.isNotEmpty
                            ? widget.patient.fatherHusbandName
                            : 'N/A',
                        uidaiValue: widget.aadhaarKyc.fatherName.isNotEmpty
                            ? widget.aadhaarKyc.fatherName
                            : 'N/A',
                        isMismatch: widget.aadhaarKyc.matchFatherHus
                            .toLowerCase()
                            .contains('mismatch'),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // ABHA Declaration White Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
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
                      AadhaarConstants.abhaDeclarationTitle,
                      style: TextStyle(
                        color: EsicColors.textDark,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 24,
                          height: 24,
                          child: Checkbox(
                            value: _isAbhaChecked,
                            activeColor: EsicColors.primaryMaroon,
                            onChanged: (value) {
                              setState(() => _isAbhaChecked = value ?? false);
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            AadhaarConstants.abhaDeclarationMsg,
                            style: TextStyle(
                              color: EsicColors.textPrimary,
                              fontSize: 12,
                              height: 1.45,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              EsicPrimaryButton(
                label: 'Proceed',
                onPressed: _onProceed,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTableHeader() {
    return Container(
      decoration: BoxDecoration(
        color: EsicColors.primaryMaroonSoft,
        borderRadius: BorderRadius.circular(10),
      ),
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      child: const Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              'Details',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: EsicColors.primaryMaroon,
                fontSize: 12,
              ),
            ),
          ),
          SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: Text(
              'ESIC',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: EsicColors.primaryMaroon,
                fontSize: 12,
              ),
            ),
          ),
          SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: Text(
              'UIDAI',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: EsicColors.primaryMaroon,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTableRow({
    required String label,
    required String esicValue,
    required String uidaiValue,
    bool isMismatch = false,
    Widget? uidaiAction,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 12,
                color: EsicColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: Text(
              esicValue,
              style: const TextStyle(
                fontSize: 12,
                color: EsicColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  uidaiValue,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isMismatch ? FontWeight.w600 : FontWeight.w500,
                    color: isMismatch
                        ? EsicColors.primaryMaroon
                        : EsicColors.textDark,
                  ),
                ),
                ?uidaiAction,
              ],
            ),
          ),
        ],
      ),
    );
  }
}
