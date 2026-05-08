import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';

class ApiService {
  static const String baseUrl = 'https://tumaapi-production.up.railway.app';

  static Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token');
  }

  static Future<Map<String, String>> _getHeaders() async {
    final token = await _getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  // --- Campaigns ---

  static Future<List<dynamic>> getCampaigns() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/campaigns/'),
        headers: await _getHeaders(),
      );
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  static Future<Map<String, dynamic>?> getCampaign(int id) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/campaigns/$id/'),
        headers: await _getHeaders(),
      );
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  static Future<Map<String, dynamic>?> createCampaign(Map<String, dynamic> data) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/campaigns/'),
        headers: await _getHeaders(),
        body: jsonEncode(data),
      );
      if (response.statusCode == 201) {
        return jsonDecode(response.body);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  static Future<Map<String, dynamic>?> updateCampaign(int id, Map<String, dynamic> data) async {
    try {
      final response = await http.patch(
        Uri.parse('$baseUrl/api/campaigns/$id/'),
        headers: await _getHeaders(),
        body: jsonEncode(data),
      );
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      debugPrint('Update Campaign Error (${response.statusCode}): ${response.body}');
      try {
        return {'error': jsonDecode(response.body)['error']};
      } catch (_) {
        return {'error': 'Failed with status ${response.statusCode}'};
      }
    } catch (e) {
      return null;
    }
  }

  static Future<Map<String, dynamic>?> directSendSms({
    required List<String> to,
    required String message,
    String? senderId,
  }) async {
    try {
      final payload = {
        'to': to,
        'message': message,
        if (senderId != null) 'senderId': senderId,
      };
      
      debugPrint('📡 API POST (Direct): $baseUrl/api/campaigns/direct-send/');
      debugPrint('📦 Payload: ${jsonEncode(payload)}');

      final response = await http.post(
        Uri.parse('$baseUrl/api/campaigns/direct-send/'),
        headers: await _getHeaders(),
        body: jsonEncode(payload),
      );

      debugPrint('📥 Response Code: ${response.statusCode}');
      debugPrint('📄 Response Body: ${response.body}');

      return jsonDecode(response.body);
    } catch (e) {
      debugPrint('🔥 Direct SMS Error: $e');
      return null;
    }
  }

  static Future<List<dynamic>> getSenderIds() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/campaigns/sender-ids/'),
        headers: await _getHeaders(),
      );
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  // --- Templates ---

  static Future<List<dynamic>> getTemplates() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/campaigns/templates/'),
        headers: await _getHeaders(),
      );
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  static Future<Map<String, dynamic>?> createTemplate(Map<String, dynamic> data) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/campaigns/templates/'),
        headers: await _getHeaders(),
        body: jsonEncode(data),
      );
      if (response.statusCode == 201) {
        return jsonDecode(response.body);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // --- Contacts ---

  static Future<List<dynamic>> getContactGroups() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/contacts/groups/'),
        headers: await _getHeaders(),
      );
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  static Future<List<dynamic>> getContacts() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/contacts/'),
        headers: await _getHeaders(),
      );
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  static Future<bool> createContact(Map<String, dynamic> contactData) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/contacts/'),
        headers: await _getHeaders(),
        body: jsonEncode(contactData),
      );
      return response.statusCode == 201;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> createContactGroup(Map<String, dynamic> groupData) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/contacts/groups/'),
        headers: await _getHeaders(),
        body: jsonEncode(groupData),
      );
      return response.statusCode == 201;
    } catch (e) {
      return false;
    }
  }

  // --- Billing ---

  static Future<List<dynamic>> getTransactions() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/billing/transactions/'),
        headers: await _getHeaders(),
      );
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  static Future<Map<String, dynamic>?> getWalletBalance() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/billing/balance/'),
        headers: await _getHeaders(),
      );
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  static Future<Map<String, dynamic>?> topUpWallet({
    required int amount,
    required String phone,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/billing/pay/'),
        headers: await _getHeaders(),
        body: jsonEncode({
          'amount': amount,
          'phone': phone,
        }),
      );
      return jsonDecode(response.body);
    } catch (e) {
      return null;
    }
  }
}
