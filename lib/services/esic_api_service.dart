import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import '../models/appointment_models.dart';

class EsicApiException implements Exception {
  final String message;

  const EsicApiException(this.message);

  @override
  String toString() => message;
}

class EsicApiService {
  static const String liveListDetailsUrl =
      'https://gatewaystaging.esic.gov.in/API/INS_HIS_LiveLIst/HIS/LiveListDetails';

  Future<List<PatientDependent>> fetchLiveListDetails(String ipNumber) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 20);

    try {
      final uri = Uri.parse(liveListDetailsUrl);
      final request = await client.postUrl(uri);
      request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');

      final payload = jsonEncode({'IPNumber': ipNumber});
      debugPrint('POST $liveListDetailsUrl');
      debugPrint('Request Body: $payload');

      request.add(utf8.encode(payload));

      final response = await request.close().timeout(
        const Duration(seconds: 25),
      );
      final responseBody = await response.transform(utf8.decoder).join();

      debugPrint('Status Code: ${response.statusCode}');
      debugPrint('Response Body: $responseBody');

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw EsicApiException(
          'Server returned status ${response.statusCode}. Please try again.',
        );
      }

      return parseFamilyDetailsResponse(responseBody);
    } on TimeoutException {
      throw const EsicApiException(
        'Request timed out. Please check your internet connection.',
      );
    } on SocketException {
      throw const EsicApiException(
        'Unable to connect to ESIC server. Please check your internet connection.',
      );
    } on EsicApiException {
      rethrow;
    } catch (e) {
      throw EsicApiException('Failed to fetch IP details: $e');
    } finally {
      client.close(force: true);
    }
  }

  /// Parses `InsuredPersonFamilyDetails` from the LiveListDetails API JSON response.
  static List<PatientDependent> parseFamilyDetailsResponse(String responseBody) {
    if (responseBody.trim().isEmpty) {
      throw const EsicApiException('Empty response received from server.');
    }

    dynamic decoded = jsonDecode(responseBody);

    // Handle double-encoded JSON string responses if returned by the gateway.
    if (decoded is String) {
      decoded = jsonDecode(decoded);
    }

    final familyList = _extractFamilyList(decoded);

    if (familyList == null || familyList.isEmpty) {
      throw const EsicApiException(
        'No family/dependent details found for this IP Number.',
      );
    }

    final dependents = <PatientDependent>[];
    for (int i = 0; i < familyList.length; i++) {
      final item = familyList[i];
      if (item is Map<String, dynamic>) {
        dependents.add(PatientDependent.fromApiJson(item, index: i));
      } else if (item is Map) {
        dependents.add(
          PatientDependent.fromApiJson(
            Map<String, dynamic>.from(item),
            index: i,
          ),
        );
      }
    }

    if (dependents.isEmpty) {
      throw const EsicApiException(
        'No valid dependent records found in response.',
      );
    }

    return dependents;
  }

  static List<dynamic>? _extractFamilyList(dynamic decoded) {
    if (decoded is Map) {
      // Direct match (case-insensitive) for InsuredPersonFamilyDetails
      for (final entry in decoded.entries) {
        if (entry.key.toString().toLowerCase() ==
                'insuredpersonfamilydetails' &&
            entry.value is List) {
          return entry.value as List<dynamic>;
        }
      }

      // Check nested objects (e.g. data / result / response)
      for (final entry in decoded.entries) {
        final value = entry.value;
        if (value is Map) {
          final nested = _extractFamilyList(value);
          if (nested != null) return nested;
        }
      }
    } else if (decoded is List) {
      // Handle array wrapper containing an object with InsuredPersonFamilyDetails
      for (final item in decoded) {
        if (item is Map) {
          final nested = _extractFamilyList(item);
          if (nested != null) return nested;
        }
      }
    }
    return null;
  }
}
