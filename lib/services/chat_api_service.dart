import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ChatApiService {
  ChatApiService({String? baseUrl})
      : baseUrl = baseUrl ?? _defaultUrl();

  final String baseUrl;

  static String _defaultUrl() {
    // Depuis l'émulateur Android, localhost désigne l'émulateur lui-même.
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000';
    }
    return 'http://127.0.0.1:8000';
  }

  Future<Map<String, dynamic>> sendQuestion(
    String question, {
    Map<String, dynamic>? stats,
  }) async {
    final Map<String, dynamic> body = <String, dynamic>{'question': question};
    if (stats != null) body['stats'] = stats;
    final http.Response response = await http.post(
      Uri.parse('$baseUrl/chat'),
      headers: <String, String>{
        'Content-Type': 'application/json; charset=UTF-8',
      },
      body: jsonEncode(body),
    ).timeout(const Duration(seconds: 60));

    if (response.statusCode != 200) {
      throw Exception('Erreur ${response.statusCode} : ${response.body}');
    }
    return jsonDecode(response.body) as Map<String, dynamic>;
  }
}
