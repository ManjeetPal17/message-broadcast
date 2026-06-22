import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// WhatsApp API Service for sending messages via WhatsApp Cloud API
///
/// Configuration required:
/// - accessToken: Your WhatsApp Cloud API access token
/// - phoneNumberId: Your WhatsApp Business Phone Number ID
/// - apiVersion: WhatsApp API version (default: v18.0)
class WhatsAppApiService {
  final String accessToken;
  final String phoneNumberId;
  final String apiVersion;

  static const String baseUrl = 'https://graph.facebook.com';

  WhatsAppApiService({
    required this.accessToken,
    required this.phoneNumberId,
    this.apiVersion = 'v18.0',
  });

  /// Send a text message via WhatsApp API
  ///
  /// [phoneNumber] - Recipient phone number in international format (e.g., 918948770723)
  /// [message] - Text message to send
  ///
  /// Returns true if message was sent successfully, throws exception otherwise
  Future<bool> sendMessage({
    required String phoneNumber,
    required String message,
  }) async {
    try {
      // Format phone number (ensure it's in international format without +)
      final formattedPhone = _formatPhoneNumber(phoneNumber);

      // Construct API URL
      final url = Uri.parse(
        '$baseUrl/$apiVersion/$phoneNumberId/messages',
      );

      // Prepare request body
      final body = jsonEncode({
        'messaging_product': 'whatsapp',
        'to': formattedPhone,
        'type': 'text',
        'text': {
          'body': message,
        },
      });

      // Make API request
      final response = await http.post(
        url,
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
        body: body,
      );

      // Check response
      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseData = jsonDecode(response.body);
        // Check if message was sent successfully
        if (responseData['messages'] != null &&
            responseData['messages'].isNotEmpty) {
          return true;
        } else {
          throw Exception('Failed to send message: ${response.body}');
        }
      } else {
        final errorData = jsonDecode(response.body);
        final errorMessage = errorData['error']?['message'] ??
            errorData['error']?['error_user_msg'] ??
            'Unknown error';
        throw Exception('WhatsApp API error: $errorMessage');
      }
    } catch (e) {
      if (e is http.ClientException) {
        throw Exception('Network error: ${e.message}');
      }
      rethrow;
    }
  }

  /// Format phone number for WhatsApp API
  /// Removes all non-digit characters and ensures international format
  String _formatPhoneNumber(String phone) {
    // Remove all non-digit characters
    String cleaned = phone.replaceAll(RegExp(r'[^\d]'), '');

    // If it starts with 0, remove it (local format)
    if (cleaned.startsWith('0')) {
      cleaned = cleaned.substring(1);
    }

    return cleaned;
  }
}

/// Singleton instance for WhatsApp API Service
/// Configure your credentials here or load from environment/config
class WhatsAppApiConfig {
  static WhatsAppApiService? _instance;

  // TODO: Replace these with your actual WhatsApp Cloud API credentials
  // Get these from: https://developers.facebook.com/apps/
  static const String _accessToken = 'YOUR_ACCESS_TOKEN_HERE';
  static const String _phoneNumberId = 'YOUR_PHONE_NUMBER_ID_HERE';
  static const String _apiVersion = 'v18.0';

  /// Check if API credentials are configured (not placeholder values)
  static bool get isConfigured {
    return _accessToken != 'YOUR_ACCESS_TOKEN_HERE' &&
        _accessToken.isNotEmpty &&
        _phoneNumberId != 'YOUR_PHONE_NUMBER_ID_HERE' &&
        _phoneNumberId.isNotEmpty;
  }

  static WhatsAppApiService? getInstance() {
    // Only return instance if credentials are configured
    if (!isConfigured) {
      return null;
    }
    _instance ??= WhatsAppApiService(
      accessToken: _accessToken,
      phoneNumberId: _phoneNumberId,
      apiVersion: _apiVersion,
    );
    return _instance;
  }

  /// Initialize with custom credentials
  static void initialize({
    required String accessToken,
    required String phoneNumberId,
    String apiVersion = 'v18.0',
  }) {
    _instance = WhatsAppApiService(
      accessToken: accessToken,
      phoneNumberId: phoneNumberId,
      apiVersion: apiVersion,
    );
  }
}

/// Sends WhatsApp messages via your backend (no app open).
/// Backend URL can be set via [backendBaseUrl] or saved in SharedPreferences under 'backend_base_url'.
class WhatsAppBackendService {
  static const String _defaultEmulatorUrl = 'http://10.0.2.2:5000';
  static const String _prefKey = 'backend_base_url';
  static String? _cachedUrl;

  static String get backendBaseUrl => _cachedUrl ?? _defaultEmulatorUrl;
  static set backendBaseUrl(String value) {
    if (value.isEmpty) return;
    var url = value.trim();
    if (!url.startsWith('http')) {
      url = 'http://$url';
    }
    if (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }
    _cachedUrl = url;
  }

  /// Load saved backend URL from SharedPreferences (call early, e.g. in initState).
  static Future<void> loadSavedBackendUrl() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefKey);
      if (saved != null && saved.trim().isNotEmpty) {
        _cachedUrl = saved.trim().replaceFirst(RegExp(r'/$'), '');
      } else {
        _cachedUrl = null;
      }
    } catch (_) {
      _cachedUrl = null;
    }
  }

  /// Save backend URL to SharedPreferences so it persists.
  static Future<void> saveBackendUrl(String url) async {
    final u = url.trim().replaceFirst(RegExp(r'/$'), '');
    _cachedUrl = u;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKey, u);
    } catch (_) {}
  }

  static String _normalizePhone(String phone) {
    String cleaned = phone.replaceAll(RegExp(r'[^\d]'), '');
    if (cleaned.startsWith('0')) cleaned = cleaned.substring(1);
    if (cleaned.length == 10) return '91$cleaned';
    return cleaned;
  }

  /// Send message directly to WhatsApp via backend API. Throws on failure.
  static Future<void> sendMessage({
    required String phone,
    required String message,
  }) async {
    await sendBulkMessage(
      recipients: [
        {'phone': phone, 'name': 'Unknown'}
      ],
      message: message,
    );
  }

  /// Send an interactive Address Request message via backend API.
  static Future<void> sendAddressRequest({
    required String phone,
    String message = "Please provide your delivery address.",
    String countryCode = "IN",
  }) async {
    final uri = Uri.parse(
        '${WhatsAppBackendService.backendBaseUrl}/api/whatsapp/send-address');
    final response = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'phone': phone,
        'message': message,
        'country_code': countryCode,
      }),
    );

    final data = jsonDecode(response.body) as Map<String, dynamic>? ?? {};

    if (response.statusCode == 200 && data['success'] == true) {
      return;
    }

    final msg = data['message'] as String? ?? 'Failed to send address request';
    throw Exception(msg);
  }

  /// Send message to multiple WhatsApp numbers via backend API and store in MongoDB.
  static Future<Map<String, dynamic>> sendBulkMessage({
    required List<Map<String, String>> recipients,
    required String message,
    String? sender,
    String? senderName,
    String platform = 'whatsapp', // Default to whatsapp
  }) async {
    final baseUrl = backendBaseUrl;
    final endpoint = sender != null ? '/api/messages' : '/api/whatsapp/send';
    final uri = Uri.parse('$baseUrl$endpoint');

    final validRecipients = recipients
        .where((r) {
          final p = _normalizePhone(r['phone'] ?? '');
          return p.length >= 10;
        })
        .map((r) => {
              'phone': _normalizePhone(r['phone'] ?? ''),
              'name': r['name'] ?? 'Unknown',
            })
        .toList();

    if (validRecipients.isEmpty) {
      throw Exception('No valid phone numbers to send to');
    }

    final payload = sender != null
        ? {
            'sender': _normalizePhone(sender),
            'sender_name': senderName ?? '',
            'receivers_data': validRecipients, // Send structured data
            'text': message,
            'platform': platform, // Add platform field
          }
        : {
            'phones': validRecipients.map((r) => r['phone']).toList(),
            'message': message,
          };

    print('WhatsAppBackendService: Requesting $uri');
    print('Payload: $payload');

    try {
      final response = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 15));

      print('Response Status: ${response.statusCode}');
      print('Response Body: ${response.body}');

      final data = jsonDecode(response.body) as Map<String, dynamic>? ?? {};

      if ((response.statusCode == 200 || response.statusCode == 201) &&
          data['success'] == true) {
        return data;
      }

      final msg = data['message'] as String? ?? 'Failed to send messages';
      throw Exception(msg);
    } catch (e) {
      print('WhatsAppBackendService Error: $e');
      if (e.toString().contains('Connection refused') ||
          e.toString().contains('Failed host lookup') ||
          e.toString().contains('Connection timed out') ||
          e.toString().contains('SocketException')) {
        throw Exception('Cannot reach backend at $baseUrl. Check:\n'
            '1. Backend is running (python app.py)\n'
            '2. Phone and PC on same WiFi\n'
            '3. Use 10.0.2.2:5000 for Android emulator');
      }
      rethrow;
    }
  }

  /// Test connection to backend and WhatsApp API
  static Future<Map<String, dynamic>> testConnection() async {
    final uri =
        Uri.parse('${WhatsAppBackendService.backendBaseUrl}/api/whatsapp/test');
    try {
      final response = await http.get(uri).timeout(const Duration(seconds: 5));
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception(
            'Backend returned ${response.statusCode}: ${response.body}');
      }
    } catch (e) {
      if (e.toString().contains('Connection refused') ||
          e.toString().contains('borken pipe') ||
          e.toString().contains('Network is unreachable')) {
        throw Exception('Cannot connect to Backend.\nCheck URL in Settings.');
      }
      rethrow;
    }
  }
}
