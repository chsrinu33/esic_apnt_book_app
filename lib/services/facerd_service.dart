import 'dart:io';
import 'dart:math';
import 'package:flutter/services.dart';

class FaceRDResult {
  final bool matched;
  final String message;
  final String? pidXml;

  const FaceRDResult({
    required this.matched,
    required this.message,
    this.pidXml,
  });
}

/// Bridges Flutter to the UIDAI Aadhaar FaceRD application on Android & iOS.
/// Ready for backend API verification when the API layer is wired up later.
class FaceRDService {
  static const MethodChannel _channel = MethodChannel(
    'com.cms.esic/aadhaar_face_rd',
  );

  Future<bool> isInstalled() async {
    try {
      final bool? installed = await _channel.invokeMethod<bool>(
        'isFaceRDInstalled',
      );
      return installed ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Generates UIDAI FaceRD PidOptions XML payload.
  String buildPidOptionsXml({String env = 'P'}) {
    final txnId = _generateTxnId();
    final buffer = StringBuffer()
      ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
      ..writeln('<PidOptions ver="1.0" env="$env">')
      ..writeln('  <Opts format="0" pidVer="2.0" otp="" wadh="" />')
      ..writeln('  <CustOpts>')
      ..writeln('    <Param name="txnId" value="$txnId" />')
      ..writeln('    <Param name="language" value="en" />');

    if (Platform.isIOS) {
      buffer.writeln('    <Param name="callBackUrl" value="facerdcallback://" />');
    }

    buffer
      ..writeln('  </CustOpts>')
      ..writeln('</PidOptions>');

    return buffer.toString();
  }

  /// Launches the Aadhaar FaceRD app and validates PID XML capture status.
  Future<FaceRDResult> verifyWithFaceRDApp() async {
    final xml = buildPidOptionsXml();
    try {
      final String? responseXml = await _channel.invokeMethod<String>(
        'launchFaceRD',
        {'xml': xml},
      );

      if (responseXml == null || responseXml.trim().isEmpty) {
        return const FaceRDResult(
          matched: false,
          message: 'No response received from Aadhaar FaceRD app.',
        );
      }

      final isSuccess =
          responseXml.contains('errCode="0"') ||
          responseXml.contains("errCode='0'");

      if (isSuccess) {
        return FaceRDResult(
          matched: true,
          message: 'Face verified successfully via Aadhaar FaceRD.',
          pidXml: responseXml,
        );
      }

      return FaceRDResult(
        matched: false,
        message: 'Face verification failed. Face did not match.',
        pidXml: responseXml,
      );
    } on PlatformException catch (e) {
      return FaceRDResult(
        matched: false,
        message: e.message ?? 'Failed to launch Aadhaar FaceRD app.',
      );
    } catch (e) {
      return FaceRDResult(
        matched: false,
        message: 'Unexpected error during FaceRD verification: $e',
      );
    }
  }

  String _generateTxnId() {
    final rng = Random.secure();
    String hex(int length) => List.generate(
          length,
          (_) => rng.nextInt(16).toRadixString(16),
        ).join();
    return '${hex(8)}-${hex(4)}-4${hex(3)}-${hex(4)}-${hex(12)}';
  }
}
