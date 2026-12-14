import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/esic_primary_button.dart';
import '../utils/aadhaar_constants.dart';

/// Displays ESIC Aadhaar Terms & Conditions dialog (reused from `AadhaarUtils`).
Future<void> showAadhaarTermsDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      return AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        titlePadding: const EdgeInsets.fromLTRB(20, 18, 12, 8),
        contentPadding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
        title: Row(
          children: [
            const Expanded(
              child: Text(
                'Terms and Conditions',
                style: TextStyle(
                  color: EsicColors.textDark,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            IconButton(
              icon: const Icon(
                Icons.close_rounded,
                color: EsicColors.textSecondary,
                size: 22,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(),
            ),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (int i = 0; i < AadhaarConstants.aadhaarTermsParagraphs.length; i++) ...[
                  Text(
                    AadhaarConstants.aadhaarTermsParagraphs[i],
                    style: TextStyle(
                      fontSize: i == 0 ? 12.5 : 11.5,
                      height: 1.5,
                      fontWeight: i == 0 ? FontWeight.w600 : FontWeight.w400,
                      color: EsicColors.textPrimary,
                    ),
                  ),
                  if (i < AadhaarConstants.aadhaarTermsParagraphs.length - 1)
                    const SizedBox(height: 10),
                ],
              ],
            ),
          ),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
        actions: [
          EsicPrimaryButton(
            label: 'OK',
            height: 44,
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
        ],
      );
    },
  );
}

/// Prompts the user to install UIDAI Aadhaar FaceRD app if not found on device.
Future<void> showFaceRdInstallDialog(
  BuildContext context, {
  required VoidCallback onInstall,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (dialogContext) {
      return Dialog(
        elevation: 0,
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 70,
                width: 70,
                decoration: BoxDecoration(
                  color: EsicColors.primaryMaroonLight,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.face_retouching_natural_rounded,
                  color: EsicColors.primaryMaroon,
                  size: 36,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Aadhaar FaceRD Required',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: EsicColors.textDark,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Aadhaar FaceRD is required to perform face authentication.\n\nPlease install the application and try again.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: EsicColors.textSecondary,
                ),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(46),
                        foregroundColor: EsicColors.primaryMaroon,
                        backgroundColor: EsicColors.primaryMaroonLight,
                        side: BorderSide.none,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(
                          color: EsicColors.primaryMaroon,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(dialogContext).pop();
                        onInstall();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: EsicColors.primaryMaroon,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(46),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      child: const Text(
                        'Install',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// Displays the ABHA Declaration consent sheet after Aadhaar details match
/// (reused from `ShowDialog.showAbhaDeclarationDialog`).
Future<bool> showAbhaDeclarationSheet(BuildContext context) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    isDismissible: true,
    enableDrag: false,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      var isChecked = true;
      return StatefulBuilder(
        builder: (innerContext, setSheetState) {
          return Container(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              MediaQuery.of(innerContext).padding.bottom + 20,
            ),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFDCDCDC),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    AadhaarConstants.aadhaarValidateSuccessMsg,
                    style: TextStyle(
                      color: EsicColors.verifiedText,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    AadhaarConstants.abhaDeclarationTitle,
                    style: TextStyle(
                      color: EsicColors.textSecondary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Checkbox(
                        value: isChecked,
                        activeColor: EsicColors.primaryMaroon,
                        onChanged: (value) {
                          setSheetState(() => isChecked = value ?? false);
                        },
                      ),
                      const Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(top: 10),
                          child: Text(
                            AadhaarConstants.abhaDeclarationMsg,
                            style: TextStyle(
                              color: EsicColors.textPrimary,
                              fontSize: 12,
                              height: 1.45,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(sheetContext).pop(false),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(46),
                            foregroundColor: EsicColors.primaryMaroon,
                            backgroundColor: EsicColors.primaryMaroonLight,
                            side: BorderSide.none,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                          ),
                          child: const Text(
                            'Cancel',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            if (!isChecked) {
                              AppToast.show(
                                context,
                                message: 'Please select ABHA declaration',
                                type: AppToastType.error,
                              );
                              return;
                            }
                            Navigator.of(sheetContext).pop(true);
                          },
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size.fromHeight(46),
                            backgroundColor: EsicColors.primaryMaroon,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                          ),
                          child: const Text(
                            'Proceed',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
  return result ?? false;
}

/// Displays an acknowledgement dialog after Aadhaar seeding / reference creation.
Future<void> showAadhaarAcknowledgementDialog(
  BuildContext context, {
  required String message,
  String title = 'Aadhaar Seeding',
  bool isSuccess = true,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      return AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        contentPadding: const EdgeInsets.fromLTRB(22, 24, 22, 16),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: isSuccess
                    ? EsicColors.verifiedBg
                    : EsicColors.primaryMaroonLight,
                shape: BoxShape.circle,
              ),
              child: Icon(
                isSuccess
                    ? Icons.verified_rounded
                    : Icons.info_outline_rounded,
                color: isSuccess
                    ? EsicColors.verifiedText
                    : EsicColors.primaryMaroon,
                size: 30,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: EsicColors.textDark,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                height: 1.45,
                color: EsicColors.textPrimary,
              ),
            ),
            const SizedBox(height: 20),
            EsicPrimaryButton(
              label: 'OK',
              height: 44,
              onPressed: () => Navigator.of(dialogContext).pop(),
            ),
          ],
        ),
      );
    },
  );
}
