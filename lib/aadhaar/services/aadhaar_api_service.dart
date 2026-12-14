import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import '../../models/appointment_models.dart';
import '../models/aadhaar_models.dart';
import '../utils/aadhaar_constants.dart';
import '../utils/aadhaar_encrypt_util.dart';

class AadhaarApiException implements Exception {
  final String message;

  const AadhaarApiException(this.message);

  @override
  String toString() => message;
}

/// Reuses the ESIC Aadhaar Seeding API contracts from `ask_appointment_app`
/// (`Authenticate/token`, `Aadhaar/OTP`, `Aadhaar/KYC`, `Aadhaar/FaceAuth`,
/// `Aadhaar/getemployer`, `Aadhaar/SaveAadhaarData`).
class AadhaarApiService {
  String _accessToken = '';

  HttpClient _createHttpClient() {
    return HttpClient()
      ..connectionTimeout = const Duration(seconds: 25)
      ..badCertificateCallback =
          (X509Certificate cert, String host, int port) => true;
  }

  Future<String> ensureAccessToken({bool forceRefresh = false}) async {
    if (_accessToken.isNotEmpty && !forceRefresh) {
      return _accessToken;
    }

    final client = _createHttpClient();
    try {
      final uri = Uri.parse(AadhaarConstants.authTokenUrl);
      final request = await client.postUrl(uri);
      request.headers.set(
        HttpHeaders.contentTypeHeader,
        'application/x-www-form-urlencoded',
      );
      request.headers.set(HttpHeaders.connectionHeader, 'keep-alive');

      final body =
          'Username=${Uri.encodeQueryComponent(AadhaarConstants.authUsername)}'
          '&Password=${Uri.encodeQueryComponent(AadhaarConstants.authPassword)}'
          '&grant_type=password';
      request.add(utf8.encode(body));

      final response = await request.close().timeout(
        const Duration(seconds: 25),
      );
      final responseBody = await response.transform(utf8.decoder).join();

      debugPrint('Aadhaar Token [${response.statusCode}]');

      if (response.statusCode >= 200 && response.statusCode <= 204) {
        final decoded = jsonDecode(responseBody) as Map<String, dynamic>;
        final token = (decoded['access_token'] ?? '').toString().trim();
        if (token.isEmpty) {
          throw const AadhaarApiException(
            'Unable to obtain Aadhaar authentication token.',
          );
        }
        _accessToken = token;
        return _accessToken;
      }

      throw AadhaarApiException(
        'Failed to authenticate with Aadhaar server (HTTP ${response.statusCode}).',
      );
    } on TimeoutException {
      throw const AadhaarApiException(
        'Connection timed out while connecting to Aadhaar server.',
      );
    } on SocketException {
      throw const AadhaarApiException(
        'Unable to reach ESIC Aadhaar server. Please check your internet connection.',
      );
    } on AadhaarApiException {
      rethrow;
    } catch (e) {
      throw AadhaarApiException('Authentication failed: $e');
    } finally {
      client.close(force: true);
    }
  }

  Future<Map<String, dynamic>> _postEncrypted({
    required String url,
    required String rawJsonBody,
    bool retryOnUnauthorized = true,
  }) async {
    final token = await ensureAccessToken();
    final encrypted = AadhaarEncryptUtil.encrypt(rawJsonBody);
    final payload = jsonEncode({'encryptdata': encrypted});

    final client = _createHttpClient();
    try {
      final request = await client.postUrl(Uri.parse(url));
      request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
      request.headers.set(HttpHeaders.authorizationHeader, 'bearer $token');
      request.add(utf8.encode(payload));

      debugPrint('POST $url');

      final response = await request.close().timeout(
        const Duration(seconds: 30),
      );
      final responseBody = await response.transform(utf8.decoder).join();

      debugPrint('Aadhaar API [$url] -> ${response.statusCode}');

      if (response.statusCode == 401 && retryOnUnauthorized) {
        await ensureAccessToken(forceRefresh: true);
        return _postEncrypted(
          url: url,
          rawJsonBody: rawJsonBody,
          retryOnUnauthorized: false,
        );
      }

      if (response.statusCode < 200 || response.statusCode > 204) {
        throw AadhaarApiException(
          'Server returned status ${response.statusCode}. Please try again.',
        );
      }

      final outer = jsonDecode(responseBody);
      if (outer is! Map<String, dynamic>) {
        throw const AadhaarApiException('Invalid response format from server.');
      }

      final encryptedData = outer['encrypteddata']?.toString() ?? '';
      if (encryptedData.isEmpty) {
        throw const AadhaarApiException('Server returned an empty encrypted response.');
      }

      final decrypted = AadhaarEncryptUtil.decrypt(encryptedData);
      final inner = jsonDecode(decrypted);
      if (inner is Map<String, dynamic>) {
        return inner;
      }
      if (inner is Map) {
        return Map<String, dynamic>.from(inner);
      }
      throw const AadhaarApiException('Unexpected decrypted payload from server.');
    } on TimeoutException {
      throw const AadhaarApiException(
        'Request timed out. Please try again.',
      );
    } on SocketException {
      throw const AadhaarApiException(
        'Unable to connect to ESIC server. Please check your internet connection.',
      );
    } on AadhaarApiException {
      rethrow;
    } catch (e) {
      throw AadhaarApiException('Request failed: $e');
    } finally {
      client.close(force: true);
    }
  }

  Future<AadhaarOtpResponse> requestAadhaarOtp({
    required String type,
    required String aadhaarNo,
  }) async {
    final rawJson = jsonEncode({
      'Aadhaarno': aadhaarNo,
      'type': type,
    });
    final decryptedJson = await _postEncrypted(
      url: AadhaarConstants.otpUrl,
      rawJsonBody: rawJson,
    );
    return AadhaarOtpResponse.fromJson(decryptedJson);
  }

  Future<AadhaarKycData> validateAadhaarOtp({
    required String refId,
    required String aadhaarNo,
    required String txn,
    required String otp,
    required PatientDependent patient,
  }) async {
    final formattedDob = AadhaarConstants.formatDobForApi(patient.dateOfBirth);
    final rawJson = jsonEncode({
      'RefID': refId,
      'Aadhaarno': aadhaarNo,
      'TXN': txn,
      'OTP': otp,
      'reltype': patient.relationship,
      'IPordepName': patient.name,
      'FatherHusname': patient.fatherHusbandName,
      'gender': patient.gender,
      'DOB': formattedDob,
    });

    final decryptedJson = await _postEncrypted(
      url: AadhaarConstants.kycUrl,
      rawJsonBody: rawJson,
    );
    return AadhaarKycData.fromJson(decryptedJson);
  }

  Future<AadhaarKycData> submitFaceAuth({
    required PatientDependent patient,
    required String pidData,
    required String aadhaarNo,
  }) async {
    final formattedDob = AadhaarConstants.formatDobForApi(patient.dateOfBirth);

    // Match ask_appointment_app's XML unescaping + JSON escaping without HTML-encoding < and >
    final unescapedPidData = pidData
        .replaceAll(r'\\u003c', '<')
        .replaceAll(r'\\u003e', '>')
        .replaceAll(r'\u003c', '<')
        .replaceAll(r'\u003e', '>')
        .replaceAll(r'\\u003C', '<')
        .replaceAll(r'\\u003E', '>')
        .replaceAll(r'\u003C', '<')
        .replaceAll(r'\u003E', '>')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll(r'\"', '"')
        .replaceAll(r'\n', '\n')
        .replaceAll(r'\\n', '\n');

    var escapedForJson = jsonEncode(unescapedPidData);
    escapedForJson = escapedForJson.substring(1, escapedForJson.length - 1);
    escapedForJson = escapedForJson
        .replaceAll(r'\\u003c', '<')
        .replaceAll(r'\\u003e', '>')
        .replaceAll(r'\u003c', '<')
        .replaceAll(r'\u003e', '>')
        .replaceAll(r'\\u003C', '<')
        .replaceAll(r'\\u003E', '>')
        .replaceAll(r'\u003C', '<')
        .replaceAll(r'\u003E', '>');

    final rawJson = '{'
        '"reltype":${jsonEncode(patient.relationship)},'
        '"IPordepName":${jsonEncode(patient.name)},'
        '"DOB":${jsonEncode(formattedDob)},'
        '"FatherHusname":${jsonEncode(patient.fatherHusbandName)},'
        '"gender":${jsonEncode(patient.gender)},'
        '"PIDData":"$escapedForJson",'
        '"Aadhaar":${jsonEncode(aadhaarNo)}'
        '}';

    final decryptedJson = await _postEncrypted(
      url: AadhaarConstants.faceAuthUrl,
      rawJsonBody: rawJson,
    );
    return AadhaarKycData.fromJson(decryptedJson);
  }

  Future<AadhaarEmployerResponse> fetchEmployerDetails({
    required String ipNumber,
  }) async {
    final rawJson = jsonEncode({'ipNumber': ipNumber});
    final decryptedJson = await _postEncrypted(
      url: AadhaarConstants.employerUrl,
      rawJsonBody: rawJson,
    );
    return AadhaarEmployerResponse.fromJson(decryptedJson);
  }

  Future<AadhaarSaveResponse> saveAadhaarDetails({
    required String ipNumber,
    required String aadhaarRefNo,
    required PatientDependent patient,
    required AadhaarKycData kycData,
    required String authType,
    required bool isMatch,
    required bool isOnlyYearInDob,
    String? dobText,
    String branchPk = '0',
    String empCode = '',
  }) async {
    final isSelf = patient.relationship.trim().toLowerCase() == 'self';
    final effectiveDob =
        isOnlyYearInDob && (dobText != null && dobText.isNotEmpty)
            ? dobText
            : kycData.dob;
    final photoPath = kycData.photoPath.replaceAll(r'\', '/');

    final payload = <String, dynamic>{
      'AadhaarRefNo': aadhaarRefNo,
      'status': isMatch ? 1 : 0,
      'relation': patient.relationship,
      'IPAddress': '',
      'branchfk': branchPk,
      'IpNumber': ipNumber,
      'DOBStatus': isOnlyYearInDob ? 2 : 1,
      'DOB': effectiveDob,
      'gender': kycData.gender,
      'authtype': authType,
      'RoleID': 'IP',
      'userid': '5',
      'photopath': photoPath,
      'employercode': empCode,
    };

    if (!isMatch) {
      payload['HusOrFatherType'] = kycData.fathHusType;
    }

    if (isSelf) {
      payload['IpName'] = kycData.name;
      if (!isMatch) {
        payload['HusOrFather'] = kycData.fatherName;
      }
    } else {
      payload['dependentName'] = kycData.name;
      payload['deppk'] = patient.depPk;
    }

    final decryptedJson = await _postEncrypted(
      url: AadhaarConstants.saveAadhaarUrl,
      rawJsonBody: jsonEncode(payload),
    );
    return AadhaarSaveResponse.fromJson(decryptedJson);
  }
}
