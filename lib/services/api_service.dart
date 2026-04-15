import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/resource_model.dart';

/// Service for consuming external RESTful APIs.
/// Switched to DummyJSON (https://dummyjson.com/todos) as it provides a richer and more stable data set.
class ApiService {
  ApiService._();
  static final ApiService instance = ApiService._();

  static const String _baseUrl = 'https://dummyjson.com/todos';

  /// Fetches resource data (todos) from DummyJSON.
  Future<List<ResourceModel>> fetchResources({int limit = 50}) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl?limit=$limit'),
        headers: {
          'Accept': 'application/json',
        },
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final Map<String, dynamic> body = json.decode(response.body);
        final List<dynamic> todos = body['todos'];
        
        // Map DummyJSON fields to our ResourceModel
        return todos.map((item) {
          return ResourceModel(
            id: item['id'] as int,
            userId: item['userId'] as int,
            title: item['todo'] as String, // DummyJSON uses 'todo' instead of 'title'
            completed: item['completed'] as bool,
          );
        }).toList();
      } else {
        throw Exception('Server Error: ${response.statusCode}');
      }
    } catch (e) {
      print('ApiService Error: $e');
      throw Exception('Failed to load resources: $e');
    }
  }
}
