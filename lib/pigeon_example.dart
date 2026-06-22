/// Example file demonstrating how to properly handle PigeonUserDetails
/// when platform channels return List<Object?> instead of a single object.
/// 
/// IMPORTANT: If you're getting a casting error like:
/// "type 'List<Object?>' is not a subtype of type 'PigeonUserDetails?'"
/// 
/// Use the safeCastFromList utility function instead of direct casting.

import 'cast_utils.dart';

// Example PigeonUserDetails class (replace with your actual generated class)
// This is just for demonstration - use your actual Pigeon-generated class
class PigeonUserDetails {
  final String? userId;
  final String? email;
  final String? displayName;

  PigeonUserDetails({
    this.userId,
    this.email,
    this.displayName,
  });

  // If your Pigeon class has a fromMap constructor, use it
  factory PigeonUserDetails.fromMap(Map<Object?, Object?> map) {
    return PigeonUserDetails(
      userId: map['userId'] as String?,
      email: map['email'] as String?,
      displayName: map['displayName'] as String?,
    );
  }
}

/// CORRECT WAY: Using safe casting utility
/// 
/// Instead of:
/// ```dart
/// final userDetails = result as PigeonUserDetails?; // ❌ This will fail if result is List<Object?>
/// ```
/// 
/// Use:
Future<PigeonUserDetails?> getUserDetailsCorrectly(Object? result) async {
  // Method 1: Use the safe cast utility
  final userDetails = safeCastFromList<PigeonUserDetails>(result);
  return userDetails;
}

/// ALTERNATIVE: Manual handling if you need more control
Future<PigeonUserDetails?> getUserDetailsManually(Object? result) async {
  if (result == null) {
    return null;
  }

  // Check if it's already the correct type
  if (result is PigeonUserDetails) {
    return result;
  }

  // Handle if it's a list
  if (result is List) {
    if (result.isEmpty) {
      return null;
    }
    
    final firstElement = result.first;
    
    // If first element is already PigeonUserDetails
    if (firstElement is PigeonUserDetails) {
      return firstElement;
    }
    
    // If first element is a Map, construct from it
    if (firstElement is Map) {
      try {
        return PigeonUserDetails.fromMap(firstElement as Map<Object?, Object?>);
      } catch (e) {
        return null;
      }
    }
  }

  // Handle if it's a Map directly
  if (result is Map) {
    try {
      return PigeonUserDetails.fromMap(result as Map<Object?, Object?>);
    } catch (e) {
      return null;
    }
  }

  return null;
}

/// Example usage with platform channel or Pigeon API
/// 
/// Replace 'YourPigeonApi' with your actual Pigeon-generated API class
Future<void> exampleUsage() async {
  // Example: Getting user details from a platform channel
  // final result = await somePlatformMethod();
  
  // ❌ WRONG - This will throw if result is List<Object?>
  // final userDetails = result as PigeonUserDetails?;
  
  // ✅ CORRECT - Use safe casting
  // final userDetails = safeCastFromList<PigeonUserDetails>(result);
  
  // Or use the manual method if you need custom handling
  // final userDetails = await getUserDetailsManually(result);
  
  // if (userDetails != null) {
  //   print('User ID: ${userDetails.userId}');
  // }
}

