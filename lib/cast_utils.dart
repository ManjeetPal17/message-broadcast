// lib/safe_cast_helpers.dart
import 'dart:convert';

/// Convert a Map<Object?, Object?> (what Pigeon/MethodChannel often returns)
/// to Map<String, dynamic> safely.
Map<String, dynamic> _objectMapToStringMap(Map raw) {
  final map = <String, dynamic>{};
  raw.forEach((key, value) {
    final k = key?.toString() ?? '';
    map[k] = value;
  });
  return map;
}

/// Tries to convert a dynamic `source` into a T using the provided builders:
/// - fromMap: used when the source is a Map (common: Map<Object?,Object?>)
/// - fromValue: used as a last-resort converter for custom handling
///
/// If both builders are null, function will try basic Dart casts and return null
/// if not possible.
T? _convertTo<T>(
    Object? source, {
      T Function(Map<String, dynamic>)? fromMap,
      T Function(Object?)? fromValue,
    }) {
  if (source == null) return null;

  // If it's already the target type
  if (source is T) return source;

  // If it's a Map (possibly Map<Object?,Object?> from Pigeon)
  if (source is Map) {
    final Map<String, dynamic> normalized = _objectMapToStringMap(source);
    if (fromMap != null) {
      try {
        return fromMap(normalized);
      } catch (e) {
        // fromMap builder failed. Fallthrough to other attempts.
      }
    }

    // Try a loose cast if the caller used a dynamic-backed model (rare)
    try {
      return normalized as T;
    } catch (_) {
      return null;
    }
  }

  // If it's a JSON string (object or array), try decode first
  if (source is String) {
    try {
      final decoded = json.decode(source);
      return _convertTo<T>(decoded, fromMap: fromMap, fromValue: fromValue);
    } catch (_) {
      // not JSON — keep going
    }
  }

  // If we have a custom fromValue builder, use it
  if (fromValue != null) {
    try {
      return fromValue(source);
    } catch (_) {
      return null;
    }
  }

  // For all other cases, try a direct cast (may fail)
  try {
    return source as T;
  } catch (_) {
    return null;
  }
}

/// Safely converts a result that might be a `List<Object?>` to a single object of type `T`.
///
/// - If `result` is `null` -> returns null.
/// - If `result` is already `T` -> returns it.
/// - If `result` is `List` -> uses the first element and attempts conversion.
/// - If `result` is `Map` -> tries to use `fromMap` to construct `T`.
///
/// IMPORTANT:
/// - Provide `fromMap` when T cannot be constructed from a raw Map via casts.
///   Example: `safeCastFromList<PigeonUserDetails>(payload, fromMap: (m) => PigeonUserDetails.fromJson(m))`
T? safeCastFromList<T>(
    Object? result, {
      T Function(Map<String, dynamic>)? fromMap,
      T Function(Object?)? fromValue,
    }) {
  if (result == null) return null;

  // If it's already target type
  if (result is T) return result;

  // If it's a List, use first element
  if (result is List) {
    if (result.isEmpty) return null;
    final first = result.first;
    return _convertTo<T>(first, fromMap: fromMap, fromValue: fromValue);
  }

  // If it's not a list, attempt direct conversion
  return _convertTo<T>(result, fromMap: fromMap, fromValue: fromValue);
}

/// More general safe cast: attempts to convert `value` into `T`.
/// - If value is a List -> uses first element
/// - If value is Map -> tries fromMap builder
/// - If value is JSON string -> decodes and retries
T? safeCast<T>(
    Object? value, {
      T Function(Map<String, dynamic>)? fromMap,
      T Function(Object?)? fromValue,
    }) {
  return safeCastFromList<T>(value, fromMap: fromMap, fromValue: fromValue);
}
