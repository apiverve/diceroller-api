import 'dart:convert';
import 'package:http/http.dart' as http;
import 'models.dart';

/// Validation rule for a parameter.
class ValidationRule {
  final String type;
  final bool required;
  final num? min;
  final num? max;
  final int? minLength;
  final int? maxLength;
  final String? format;
  final List<String>? enumValues;

  const ValidationRule({
    required this.type,
    required this.required,
    this.min,
    this.max,
    this.minLength,
    this.maxLength,
    this.format,
    this.enumValues,
  });
}

/// Exception thrown when parameter validation fails.
class DicerollerValidationException implements Exception {
  final List<String> errors;

  DicerollerValidationException(this.errors);

  @override
  String toString() => 'DicerollerValidationException: ${errors.join("; ")}';
}

/// Format validation patterns.
final _formatPatterns = {
  'email': RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$'),
  'url': RegExp(r'^https?://.+'),
  'ip': RegExp(r'^(?:(?:25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\.){3}(?:25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)$|^([0-9a-fA-F]{1,4}:){7}[0-9a-fA-F]{1,4}$'),
  'date': RegExp(r'^\d{4}-\d{2}-\d{2}$'),
  'hexColor': RegExp(r'^#?([0-9a-fA-F]{3}|[0-9a-fA-F]{6})$'),
};

/// Dice Roller API client.
///
/// For more information, visit: https://apiverve.com/marketplace/diceroller?utm_source=dart&utm_medium=referral&utm_content=readme
///
/// Parameters:
/// * [dice] - Dice notation in XdY format (e.g., 3d6, 2d20, default: 1d6); d20 means one die, d% means d100, spaces are ignored, an inline modifier like 3d6+5 is added to modifier, and a keep/drop suffix (kh, kl, dh, dl followed by a count, e.g. 4d6kh3 or 2d20kh1 for advantage) counts only the kept dice; several groups joined with + (e.g. 1d8+1d6 or 2d6+1d4+3) are rolled and summed [maxLength: 20]
/// * [modifier] - Modifier to add to the total (can be negative, -10000 to 10000) [min: -10000, max: 10000]
class DicerollerClient {
  final String apiKey;
  final String baseUrl;
  final http.Client _httpClient;

  /// Validation rules for parameters.
  static final Map<String, ValidationRule> _validationRules = <String, ValidationRule>{
    'dice': ValidationRule(type: 'string', required: false, maxLength: 20),
    'modifier': ValidationRule(type: 'integer', required: false, min: -10000, max: 10000),
  };

  DicerollerClient(this.apiKey, {
    this.baseUrl = 'https://api.apiverve.com/v1/diceroller',
    http.Client? httpClient,
  }) : _httpClient = httpClient ?? http.Client();

  /// Validates parameters against defined rules.
  /// Throws [DicerollerValidationException] if validation fails.
  void _validateParams(Map<String, dynamic> params) {
    final errors = <String>[];

    for (final entry in _validationRules.entries) {
      final paramName = entry.key;
      final rule = entry.value;
      final value = params[paramName];

      // Check required
      if (rule.required && (value == null || (value is String && value.isEmpty))) {
        errors.add('Required parameter [$paramName] is missing');
        continue;
      }

      if (value == null) continue;

      // Type-specific validation
      if (rule.type == 'integer' || rule.type == 'number') {
        final numValue = value is num ? value : num.tryParse(value.toString());
        if (numValue == null) {
          errors.add('Parameter [$paramName] must be a valid ${rule.type}');
          continue;
        }
        if (rule.min != null && numValue < rule.min!) {
          errors.add('Parameter [$paramName] must be at least ${rule.min}');
        }
        if (rule.max != null && numValue > rule.max!) {
          errors.add('Parameter [$paramName] must be at most ${rule.max}');
        }
      } else if (rule.type == 'string' && value is String) {
        if (rule.minLength != null && value.length < rule.minLength!) {
          errors.add('Parameter [$paramName] must be at least ${rule.minLength} characters');
        }
        if (rule.maxLength != null && value.length > rule.maxLength!) {
          errors.add('Parameter [$paramName] must be at most ${rule.maxLength} characters');
        }
        if (rule.format != null && _formatPatterns.containsKey(rule.format)) {
          if (!_formatPatterns[rule.format]!.hasMatch(value)) {
            errors.add('Parameter [$paramName] must be a valid ${rule.format}');
          }
        }
      }

      // Enum validation
      if (rule.enumValues != null && rule.enumValues!.isNotEmpty) {
        if (!rule.enumValues!.contains(value.toString())) {
          errors.add('Parameter [$paramName] must be one of: ${rule.enumValues!.join(", ")}');
        }
      }
    }

    if (errors.isNotEmpty) {
      throw DicerollerValidationException(errors);
    }
  }

  /// Execute a request to the Dice Roller API.
  ///
  /// Parameters are validated before sending the request.
  Future<DicerollerResponse> execute(Map<String, dynamic> params) async {
    // Validate parameters
    _validateParams(params);
    if (apiKey.isEmpty) {
      throw DicerollerException('API key is required. Get your API key at: https://apiverve.com');
    }

    try {
      final uri = Uri.parse(baseUrl).replace(
        queryParameters: params.map((key, value) => MapEntry(key, value.toString())),
      );

      final response = await _httpClient.get(
        uri,
        headers: {
          'x-api-key': apiKey,
        },
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        return DicerollerResponse.fromJson(json);
      } else if (response.statusCode == 401) {
        throw DicerollerException('Invalid API key');
      } else if (response.statusCode == 404) {
        throw DicerollerException('Resource not found');
      } else {
        throw DicerollerException('API error: ${response.statusCode}');
      }
    } catch (e) {
      if (e is DicerollerException) rethrow;
      throw DicerollerException('Request failed: $e');
    }
  }


  /// Close the HTTP client.
  void close() {
    _httpClient.close();
  }
}

/// Exception thrown by the Dice Roller API client.
class DicerollerException implements Exception {
  final String message;

  DicerollerException(this.message);

  @override
  String toString() => 'DicerollerException: $message';
}
