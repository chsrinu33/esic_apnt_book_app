import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/appointment_models.dart';
import '../../services/facerd_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/esic_app_bar.dart';
import '../../widgets/esic_primary_button.dart';
import '../models/aadhaar_models.dart';
import '../services/aadhaar_api_service.dart';
import '../utils/aadhaar_constants.dart';
import '../widgets/aadhaar_dialogs.dart';
import 'aadhaar_mismatch_screen.dart';

/// Aadhaar verification / seeding form reused from `ask_appointment_app`'s
/// `UpdateAadhaarScreen`. Supports both OTP-based eKYC and UIDAI FaceRD auth.
class AadhaarVerificationScreen extends StatefulWidget {
  final String ipNumber;
  final PatientDependent patient;
  final AadhaarApiService? aadhaarApiService;
  final FaceRDService? faceRDService;

  const AadhaarVerificationScreen({
    super.key,
    required this.ipNumber,
    required this.patient,
    this.aadhaarApiService,
    this.faceRDService,
  });

  @override
  State<AadhaarVerificationScreen> createState() =>
      _AadhaarVerificationScreenState();
}

class _AadhaarVerificationScreenState extends State<AadhaarVerificationScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _aadhaarController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();

  late final AadhaarApiService _aadhaarApi;
  late final FaceRDService _faceRDService;

  bool _isAadhaarVisible = true;
  bool _isTermsAccepted = false;
  bool _isValidAadhaar = false;
  bool _isOtpReceived = false;
  bool _isLoading = false;

  String _refNo = '';
  String _txn = '';
  String _aadhaarStatusMsg = '';

  bool get _isSelf =>
      widget.patient.relationship.trim().toLowerCase() == 'self';

  String get _aadhaarType => _isSelf ? 'Self' : 'dependent';

  @override
  void initState() {
    super.initState();
    _aadhaarApi = widget.aadhaarApiService ?? AadhaarApiService();
    _faceRDService = widget.faceRDService ?? FaceRDService();
  }

  @override
  void dispose() {
    _aadhaarController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  void _onAadhaarChanged(String value) {
    final clean = value.trim();
    if (clean.length == 12) {
      if (AadhaarConstants.isValidAadhaar(clean)) {
        setState(() {
          _isValidAadhaar = true;
          _isTermsAccepted = true;
        });
      } else {
        setState(() {
          _isValidAadhaar = false;
          _isTermsAccepted = false;
        });
        AppToast.show(
          context,
          message: 'Please enter valid Aadhaar Number',
          type: AppToastType.error,
        );
      }
    } else {
      if (_isValidAadhaar || _isTermsAccepted) {
        setState(() {
          _isValidAadhaar = false;
          _isTermsAccepted = false;
        });
      }
    }
  }

  bool _validateBeforeAuth() {
    FocusScope.of(context).unfocus();
    final aadhaar = _aadhaarController.text.trim();
    if (!AadhaarConstants.isValidAadhaar(aadhaar)) {
      _formKey.currentState?.validate();
      AppToast.show(
        context,
        message: 'Please enter valid Aadhaar Number',
        type: AppToastType.error,
      );
      return false;
    }
    if (!_isTermsAccepted) {
      AppToast.show(
        context,
        message: 'Please read and accept the Terms and Conditions',
        type: AppToastType.error,
      );
      return false;
    }
    return true;
  }

  Future<void> _handleGetOtp() async {
    if (_isLoading || !_validateBeforeAuth()) return;

    setState(() => _isLoading = true);
    try {
      final response = await _aadhaarApi.requestAadhaarOtp(
        type: _aadhaarType,
        aadhaarNo: _aadhaarController.text.trim(),
      );
      if (!mounted) return;

      if (response.isSuccess) {
        setState(() {
          _isOtpReceived = true;
          _refNo = response.refNo;
          _txn = response.txn;
          _aadhaarStatusMsg = response.aadhaarStatus.isNotEmpty
              ? response.aadhaarStatus
              : 'The OTP has been sent to the registered mobile number.';
        });
        AppToast.show(
          context,
          message: 'OTP Sent',
          subtitle: _aadhaarStatusMsg,
          type: AppToastType.success,
        );
      } else {
        AppToast.show(
          context,
          message: response.respMessage.isNotEmpty
              ? response.respMessage
              : 'Unable to generate Aadhaar OTP. Please try again.',
          type: AppToastType.error,
        );
      }
    } on AadhaarApiException catch (e) {
      if (!mounted) return;
      AppToast.show(
        context,
        message: 'OTP Request Failed',
        subtitle: e.message,
        type: AppToastType.error,
      );
    } catch (e) {
      if (!mounted) return;
      AppToast.show(
        context,
        message: 'Something went wrong',
        subtitle: e.toString(),
        type: AppToastType.error,
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleValidateOtp() async {
    if (_isLoading) return;
    FocusScope.of(context).unfocus();

    final otp = _otpController.text.trim();
    if (otp.length < 6) {
      AppToast.show(
        context,
        message: 'Please enter the 6-digit OTP',
        type: AppToastType.error,
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final kyc = await _aadhaarApi.validateAadhaarOtp(
        refId: _refNo,
        aadhaarNo: _aadhaarController.text.trim(),
        txn: _txn,
        otp: otp,
        patient: widget.patient,
      );
      if (!mounted) return;

      await _handleKycResponse(kyc, authType: 'OTP');
    } on AadhaarApiException catch (e) {
      if (!mounted) return;
      AppToast.show(
        context,
        message: 'OTP Validation Failed',
        subtitle: e.message,
        type: AppToastType.error,
      );
    } catch (e) {
      if (!mounted) return;
      AppToast.show(
        context,
        message: 'Unable to validate OTP',
        subtitle: e.toString(),
        type: AppToastType.error,
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleFaceAuthentication() async {
    if (_isLoading || !_validateBeforeAuth()) return;

    final installed = await _faceRDService.isInstalled();
    if (!mounted) return;

    if (!installed) {
      await showFaceRdInstallDialog(
        context,
        onInstall: () => _faceRDService.openFaceRDStore(),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final faceResult = await _faceRDService.verifyWithFaceRDApp(
        env: 'P',
        wadh: AadhaarConstants.wadhKey,
      );
      if (!mounted) return;

      final pidXml = faceResult.pidXml;
      if (pidXml == null || pidXml.trim().isEmpty) {
        AppToast.show(
          context,
          message: 'Face authentication failed',
          subtitle: faceResult.message,
          type: AppToastType.error,
        );
        return;
      }

      final kyc = await _aadhaarApi.submitFaceAuth(
        patient: widget.patient,
        pidData: pidXml,
        aadhaarNo: _aadhaarController.text.trim(),
      );
      if (!mounted) return;

      if (kyc.refId.isNotEmpty) {
        _refNo = kyc.refId;
      }
      await _handleKycResponse(kyc, authType: 'FACE AUTH');
    } on AadhaarApiException catch (e) {
      if (!mounted) return;
      AppToast.show(
        context,
        message: 'Face Authentication Failed',
        subtitle: e.message,
        type: AppToastType.error,
      );
    } catch (e) {
      if (!mounted) return;
      AppToast.show(
        context,
        message: 'Face Authentication Failed',
        subtitle: e.toString(),
        type: AppToastType.error,
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleKycResponse(
    AadhaarKycData kyc, {
    required String authType,
  }) async {
    if (!kyc.isSuccess) {
      AppToast.show(
        context,
        message: kyc.message.isNotEmpty
            ? kyc.message
            : 'Aadhaar validation failed. Please try again.',
        type: AppToastType.error,
      );
      return;
    }

    final effectiveRefNo = kyc.refId.isNotEmpty ? kyc.refId : _refNo;

    if (kyc.isMismatch) {
      setState(() => _isLoading = false);
      final result = await Navigator.of(context).push<AadhaarVerificationResult>(
        MaterialPageRoute(
          builder: (_) => AadhaarMismatchScreen(
            ipNumber: widget.ipNumber,
            patient: widget.patient,
            aadhaarRefNo: effectiveRefNo,
            aadhaarKyc: kyc,
            authType: authType,
            aadhaarApiService: _aadhaarApi,
          ),
        ),
      );
      if (!mounted) return;
      if (result != null) {
        Navigator.of(context).pop(result);
      }
      return;
    }

    // Details matched -> show ABHA declaration consent sheet, then save
    setState(() => _isLoading = false);
    final accepted = await showAbhaDeclarationSheet(context);
    if (!mounted || !accepted) return;

    setState(() => _isLoading = true);
    try {
      final saveRes = await _aadhaarApi.saveAadhaarDetails(
        ipNumber: widget.ipNumber,
        aadhaarRefNo: effectiveRefNo,
        patient: widget.patient,
        kycData: kyc,
        authType: authType,
        isMatch: true,
        isOnlyYearInDob: kyc.isOnlyYearInDob,
        dobText: kyc.dob,
      );
      if (!mounted) return;

      setState(() => _isLoading = false);

      if (saveRes.isSuccess) {
        await showAadhaarAcknowledgementDialog(
          context,
          title: 'Aadhaar Verified',
          message: AadhaarConstants.aadhaarSeedSuccessMsg,
          isSuccess: true,
        );
        if (!mounted) return;
        Navigator.of(context).pop(
          AadhaarVerificationResult(
            outcome: AadhaarVerificationOutcome.verified,
            referenceNumber: saveRes.refNumber,
            message: AadhaarConstants.aadhaarSeedSuccessMsg,
          ),
        );
      } else {
        AppToast.show(
          context,
          message: saveRes.status.isNotEmpty
              ? saveRes.status
              : 'Unable to save Aadhaar details. Please try again.',
          type: AppToastType.error,
        );
      }
    } on AadhaarApiException catch (e) {
      if (!mounted) return;
      AppToast.show(
        context,
        message: 'Unable to Save Aadhaar',
        subtitle: e.message,
        type: AppToastType.error,
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayDob = widget.patient.dateOfBirth.isNotEmpty
        ? AadhaarConstants.formatDobForDisplay(widget.patient.dateOfBirth)
        : (widget.patient.age.isNotEmpty ? widget.patient.age : 'N/A');
    final dobOrAgeLabel =
        widget.patient.dateOfBirth.isNotEmpty ? 'Date of Birth' : 'Age';

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: EsicColors.scaffoldBg,
        appBar: const EsicAppBar(title: 'Update Aadhaar'),
        body: Stack(
          children: [
            SafeArea(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Update Aadhaar',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: EsicColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 10),

                      // Patient Details Card (reused from UpdateAadhaarScreen)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: EsicColors.cardBg,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: EsicColors.borderLight),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: EsicColors.primaryMaroonLight,
                                    borderRadius: BorderRadius.circular(10),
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
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        widget.patient.name,
                                        style: const TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w700,
                                          color: EsicColors.textDark,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${widget.patient.relationship}  •  IP: ${widget.ipNumber}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: EsicColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  child: _InfoItem(
                                    label: dobOrAgeLabel,
                                    value: displayDob,
                                  ),
                                ),
                                Expanded(
                                  child: _InfoItem(
                                    label: 'Gender',
                                    value: widget.patient.gender.isNotEmpty
                                        ? widget.patient.gender
                                        : 'N/A',
                                  ),
                                ),
                              ],
                            ),
                            if (_isSelf &&
                                widget.patient.fatherHusbandName.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              _InfoItem(
                                label: 'Father/Husband Name',
                                value: widget.patient.fatherHusbandName,
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Aadhaar Verification Form Container
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: EsicColors.primaryMaroonSoft,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: EsicColors.primaryMaroonLight,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Enter Aadhaar Number',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: EsicColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextFormField(
                              key: const Key('aadhaar_number_field'),
                              controller: _aadhaarController,
                              enabled: !_isOtpReceived && !_isLoading,
                              obscureText: !_isAadhaarVisible,
                              keyboardType: TextInputType.number,
                              maxLength: 12,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(12),
                              ],
                              onChanged: _onAadhaarChanged,
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1.0,
                                color: EsicColors.textDark,
                              ),
                              decoration: InputDecoration(
                                hintText: 'Enter 12-digit Aadhaar Number',
                                hintStyle: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w400,
                                  letterSpacing: 0,
                                  color: EsicColors.textMuted,
                                ),
                                counterText: '',
                                filled: true,
                                fillColor: Colors.white,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 14,
                                ),
                                suffixIcon: IconButton(
                                  tooltip: _isAadhaarVisible
                                      ? 'Hide Aadhaar'
                                      : 'Show Aadhaar',
                                  onPressed: () {
                                    setState(() {
                                      _isAadhaarVisible = !_isAadhaarVisible;
                                    });
                                  },
                                  icon: Icon(
                                    _isAadhaarVisible
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    color: EsicColors.textSecondary,
                                    size: 20,
                                  ),
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: const BorderSide(
                                    color: EsicColors.borderLight,
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: const BorderSide(
                                    color: EsicColors.borderLight,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: const BorderSide(
                                    color: EsicColors.primaryMaroon,
                                    width: 1.4,
                                  ),
                                ),
                                errorBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: const BorderSide(
                                    color: EsicColors.notVerifiedText,
                                  ),
                                ),
                              ),
                              validator: (value) {
                                final clean = (value ?? '').trim();
                                if (clean.isEmpty) {
                                  return 'Please enter Aadhaar number';
                                }
                                if (!AadhaarConstants.isValidAadhaar(clean)) {
                                  return 'Please enter valid Aadhaar Number';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),

                            // Terms & Conditions Checkbox
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(
                                  width: 28,
                                  height: 28,
                                  child: Checkbox(
                                    key: const Key('aadhaar_terms_checkbox'),
                                    value: _isTermsAccepted,
                                    activeColor: EsicColors.primaryMaroon,
                                    onChanged: !_isOtpReceived && !_isLoading
                                        ? (value) {
                                            setState(() {
                                              _isTermsAccepted = value ?? false;
                                            });
                                          }
                                        : null,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: RichText(
                                      text: TextSpan(
                                        style: const TextStyle(
                                          fontFamily: 'Montserrat',
                                          fontSize: 12,
                                          height: 1.45,
                                          color: EsicColors.textPrimary,
                                        ),
                                        children: [
                                          TextSpan(
                                            text: AadhaarConstants
                                                .termsCheckboxPrefix,
                                            style: const TextStyle(
                                              color: EsicColors.primaryMaroon,
                                              fontWeight: FontWeight.w600,
                                              decoration:
                                                  TextDecoration.underline,
                                              decorationColor:
                                                  EsicColors.primaryMaroon,
                                            ),
                                            recognizer: TapGestureRecognizer()
                                              ..onTap = () {
                                                showAadhaarTermsDialog(context);
                                              },
                                          ),
                                          const TextSpan(
                                            text: AadhaarConstants
                                                .termsCheckboxSuffix,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            // Authentication Methods (revealed once valid 12-digit Aadhaar is entered)
                            if (_isValidAadhaar) ...[
                              const SizedBox(height: 18),
                              Row(
                                children: [
                                  Expanded(
                                    child: _AuthMethodCard(
                                      icon: Icons
                                          .face_retouching_natural_rounded,
                                      buttonLabel: 'Face\nAuthentication',
                                      onTap: _isLoading
                                          ? null
                                          : _handleFaceAuthentication,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _AuthMethodCard(
                                      icon: Icons.password_rounded,
                                      buttonLabel: 'Get OTP',
                                      onTap: _isLoading ? null : _handleGetOtp,
                                    ),
                                  ),
                                ],
                              ),
                            ],

                            // OTP Verification Section (revealed after Get OTP succeeds)
                            if (_isOtpReceived) ...[
                              const SizedBox(height: 18),
                              const Divider(
                                height: 1,
                                color: EsicColors.primaryMaroonLight,
                              ),
                              const SizedBox(height: 14),
                              if (_aadhaarStatusMsg.isNotEmpty) ...[
                                Text(
                                  _aadhaarStatusMsg,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: EsicColors.verifiedText,
                                  ),
                                ),
                                const SizedBox(height: 10),
                              ],
                              const Text(
                                'Enter OTP',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: EsicColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 8),
                              TextFormField(
                                key: const Key('aadhaar_otp_field'),
                                controller: _otpController,
                                enabled: !_isLoading,
                                maxLength: 6,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                  LengthLimitingTextInputFormatter(6),
                                ],
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 3.0,
                                  color: EsicColors.textDark,
                                ),
                                decoration: InputDecoration(
                                  hintText: '6-digit OTP',
                                  hintStyle: const TextStyle(
                                    fontSize: 13.5,
                                    letterSpacing: 0,
                                    color: EsicColors.textMuted,
                                  ),
                                  counterText: '',
                                  filled: true,
                                  fillColor: Colors.white,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 14,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: const BorderSide(
                                      color: EsicColors.borderLight,
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: const BorderSide(
                                      color: EsicColors.borderLight,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: const BorderSide(
                                      color: EsicColors.primaryMaroon,
                                      width: 1.4,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              EsicPrimaryButton(
                                label: 'Validate',
                                isLoading: _isLoading,
                                onPressed: _handleValidateOtp,
                              ),
                            ],

                            // FaceRD App Download Info Note
                            if (_isValidAadhaar) ...[
                              const SizedBox(height: 16),
                              RichText(
                                text: TextSpan(
                                  style: const TextStyle(
                                    fontFamily: 'Montserrat',
                                    fontSize: 12,
                                    height: 1.45,
                                    color: EsicColors.textPrimary,
                                  ),
                                  children: [
                                    const TextSpan(
                                      text:
                                          'For Face Authentication process, '
                                          'AadhaarFaceRd App must be installed in the mobile. '
                                          'To Download ',
                                    ),
                                    TextSpan(
                                      text: 'Click Here',
                                      style: const TextStyle(
                                        color: EsicColors.primaryMaroon,
                                        fontWeight: FontWeight.w600,
                                        decoration: TextDecoration.underline,
                                        decorationColor:
                                            EsicColors.primaryMaroon,
                                      ),
                                      recognizer: TapGestureRecognizer()
                                        ..onTap = () {
                                          _faceRDService.openFaceRDStore();
                                        },
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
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
      ),
    );
  }
}

class _InfoItem extends StatelessWidget {
  final String label;
  final String value;

  const _InfoItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: EsicColors.textSecondary,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: EsicColors.textDark,
          ),
        ),
      ],
    );
  }
}

class _AuthMethodCard extends StatelessWidget {
  final IconData icon;
  final String buttonLabel;
  final VoidCallback? onTap;

  const _AuthMethodCard({
    required this.icon,
    required this.buttonLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: EsicColors.primaryMaroonLight),
        ),
        child: Column(
          children: [
            Container(
              height: 54,
              width: 54,
              decoration: BoxDecoration(
                color: EsicColors.primaryMaroonLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                size: 28,
                color: EsicColors.primaryMaroon,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 44),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: EsicColors.primaryMaroonSoft,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: EsicColors.primaryMaroon),
              ),
              child: Text(
                buttonLabel,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: EsicColors.primaryMaroon,
                  fontWeight: FontWeight.w600,
                  fontSize: 12.5,
                  height: 1.2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
