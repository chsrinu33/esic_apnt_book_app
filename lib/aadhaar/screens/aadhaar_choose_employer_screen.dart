import 'package:flutter/material.dart';
import '../../models/appointment_models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/esic_app_bar.dart';
import '../../widgets/esic_primary_button.dart';
import '../models/aadhaar_models.dart';
import '../services/aadhaar_api_service.dart';
import '../utils/aadhaar_constants.dart';
import '../widgets/aadhaar_dialogs.dart';

/// Employer selection screen for demographic mismatch approval, reused from
/// `ask_appointment_app`'s `ChooseEmployerScreen` & `VerifyIPChooseEmployerScreen`.
class AadhaarChooseEmployerScreen extends StatefulWidget {
  final String ipNumber;
  final PatientDependent patient;
  final String aadhaarRefNo;
  final AadhaarKycData aadhaarKyc;
  final String dobText;
  final bool isOnlyYear;
  final String authType;
  final AadhaarApiService? aadhaarApiService;

  const AadhaarChooseEmployerScreen({
    super.key,
    required this.ipNumber,
    required this.patient,
    required this.aadhaarRefNo,
    required this.aadhaarKyc,
    required this.dobText,
    required this.isOnlyYear,
    required this.authType,
    this.aadhaarApiService,
  });

  @override
  State<AadhaarChooseEmployerScreen> createState() =>
      _AadhaarChooseEmployerScreenState();
}

class _AadhaarChooseEmployerScreenState
    extends State<AadhaarChooseEmployerScreen> {
  late final AadhaarApiService _aadhaarApi;
  List<AadhaarEmployer> _employers = [];
  int _selectedIndex = -1;
  bool _isLoading = true;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _aadhaarApi = widget.aadhaarApiService ?? AadhaarApiService();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadEmployers());
  }

  Future<void> _loadEmployers() async {
    setState(() => _isLoading = true);
    try {
      final response = await _aadhaarApi.fetchEmployerDetails(
        ipNumber: widget.ipNumber,
      );
      if (!mounted) return;

      setState(() => _isLoading = false);

      if (response.messageCode == AadhaarConstants.codeSuccess1000) {
        if (response.employers.isEmpty) {
          AppToast.show(
            context,
            message: 'No employer found',
            type: AppToastType.info,
          );
        } else {
          setState(() => _employers = response.employers);
        }
      } else if (response.messageCode == AadhaarConstants.codeSuccess1001) {
        final hasEmployers = response.employers.isNotEmpty;
        final branchPk =
            hasEmployers ? response.employers.last.branchPk.toString() : '0';

        await showAadhaarAcknowledgementDialog(
          context,
          title: 'Employer Notice',
          message: response.message.isNotEmpty
              ? response.message
              : 'IP is not tagged to an employer.',
          isSuccess: false,
        );
        if (!mounted) return;

        if (!hasEmployers) {
          Navigator.of(context).pop();
          return;
        }

        await _submitSave(branchPk: branchPk, empCode: '');
      } else {
        AppToast.show(
          context,
          message: response.message.isNotEmpty
              ? response.message
              : 'Unable to fetch employer list.',
          type: AppToastType.error,
        );
      }
    } on AadhaarApiException catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      AppToast.show(
        context,
        message: 'Failed to Load Employers',
        subtitle: e.message,
        type: AppToastType.error,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      AppToast.show(
        context,
        message: 'Something went wrong',
        subtitle: e.toString(),
        type: AppToastType.error,
      );
    }
  }

  Future<void> _onProceed() async {
    if (_isSubmitting) return;
    if (_selectedIndex < 0 || _selectedIndex >= _employers.length) {
      AppToast.show(
        context,
        message: 'Please select employer',
        type: AppToastType.error,
      );
      return;
    }

    final selected = _employers[_selectedIndex];
    await _submitSave(
      branchPk: selected.branchPk.toString(),
      empCode: selected.emprCode,
    );
  }

  Future<void> _submitSave({
    required String branchPk,
    required String empCode,
  }) async {
    setState(() {
      _isSubmitting = true;
      _isLoading = true;
    });

    try {
      final saveRes = await _aadhaarApi.saveAadhaarDetails(
        ipNumber: widget.ipNumber,
        aadhaarRefNo: widget.aadhaarRefNo,
        patient: widget.patient,
        kycData: widget.aadhaarKyc,
        authType: widget.authType,
        isMatch: false,
        isOnlyYearInDob: widget.isOnlyYear,
        dobText: widget.dobText,
        branchPk: branchPk,
        empCode: empCode,
      );
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _isSubmitting = false;
      });

      if (saveRes.isSuccess) {
        final msg =
            'The Reference Number ${saveRes.refNumber} has been generated successfully and Pending for Approval.';
        await showAadhaarAcknowledgementDialog(
          context,
          title: 'Request Submitted',
          message: msg,
          isSuccess: true,
        );
        if (!mounted) return;
        Navigator.of(context).pop(
          AadhaarVerificationResult(
            outcome: AadhaarVerificationOutcome.pendingApproval,
            referenceNumber: saveRes.refNumber,
            message: msg,
          ),
        );
      } else {
        AppToast.show(
          context,
          message: saveRes.status.isNotEmpty
              ? saveRes.status
              : 'Unable to submit Aadhaar update request.',
          type: AppToastType.error,
        );
      }
    } on AadhaarApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _isSubmitting = false;
      });
      AppToast.show(
        context,
        message: 'Submission Failed',
        subtitle: e.message,
        type: AppToastType.error,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _isSubmitting = false;
      });
      AppToast.show(
        context,
        message: 'Something went wrong',
        subtitle: e.toString(),
        type: AppToastType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: EsicColors.scaffoldBg,
      appBar: const EsicAppBar(title: 'Choose Employer'),
      body: Stack(
        children: [
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Patient & Employer Card (matching existing white card design)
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
                                        widget.patient.initials,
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
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            widget.patient.name,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              color: EsicColors.textDark,
                                              fontSize: 15,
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
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 9,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: EsicColors.primaryMaroonLight,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        'IP: ${widget.ipNumber}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: EsicColors.primaryMaroon,
                                          fontSize: 11.5,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 14),
                                  child: Divider(
                                    height: 1,
                                    color: Color(0xFFF0F0F2),
                                  ),
                                ),
                                const Text(
                                  'Employer Name (Employer Code)',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: EsicColors.textDark,
                                    fontSize: 13.5,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                if (_employers.isEmpty && !_isLoading)
                                  const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 12),
                                    child: Text(
                                      'No employer records available.',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: EsicColors.textMuted,
                                      ),
                                    ),
                                  )
                                else
                                  ListView.separated(
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    itemCount: _employers.length,
                                    separatorBuilder: (_, _) =>
                                        const SizedBox(height: 10),
                                    itemBuilder: (context, index) {
                                      final employer = _employers[index];
                                      final isSelected =
                                          _selectedIndex == index;
                                      return InkWell(
                                        onTap: () {
                                          setState(
                                            () => _selectedIndex = index,
                                          );
                                        },
                                        borderRadius: BorderRadius.circular(12),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 12,
                                          ),
                                          decoration: BoxDecoration(
                                            color: isSelected
                                                ? EsicColors.primaryMaroonSoft
                                                : const Color(0xFFF6F6F7),
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            border: Border.all(
                                              color: isSelected
                                                  ? EsicColors.primaryMaroon
                                                  : Colors.transparent,
                                              width: 1.2,
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              Icon(
                                                isSelected
                                                    ? Icons
                                                        .radio_button_checked_rounded
                                                    : Icons
                                                        .radio_button_unchecked_rounded,
                                                size: 20,
                                                color: isSelected
                                                    ? EsicColors.primaryMaroon
                                                    : EsicColors.textSecondary,
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: Text(
                                                  '${employer.emprName} (${employer.emprCode})',
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: isSelected
                                                        ? FontWeight.w600
                                                        : FontWeight.w500,
                                                    color: EsicColors.textDark,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: EsicColors.primaryMaroonSoft,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: EsicColors.primaryMaroonLight,
                              ),
                            ),
                            child: const Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.info_outline_rounded,
                                  size: 18,
                                  color: EsicColors.primaryMaroon,
                                ),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    AadhaarConstants.selectEmployerInfoMsg,
                                    style: TextStyle(
                                      color: EsicColors.textPrimary,
                                      fontSize: 12,
                                      height: 1.4,
                                      fontWeight: FontWeight.w500,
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
                  const SizedBox(height: 14),
                  EsicPrimaryButton(
                    label: 'Proceed',
                    isLoading: _isSubmitting,
                    onPressed: _isLoading ? null : _onProceed,
                  ),
                ],
              ),
            ),
          ),

          if (_isLoading)
            Positioned.fill(
              child: Container(
                color: Colors.black.withValues(alpha: 0.28),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const CircularProgressIndicator(
                      color: EsicColors.primaryMaroon,
                      strokeWidth: 3,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
