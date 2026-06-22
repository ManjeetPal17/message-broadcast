import 'share_platform.dart';

/// Model to track sent messages and their recipients
class SentMessage {
  final String message;
  final DateTime timestamp;
  final List<MessageRecipient> recipients;
  final String? imagePath; // Optional image attachment path

  SentMessage({
    required this.message,
    required this.timestamp,
    required this.recipients,
    this.imagePath,
  });
}

class MessageRecipient {
  final String name;
  final String contactValue; // phone number or username
  final SharePlatform platform;

  MessageRecipient({
    required this.name,
    required this.contactValue,
    required this.platform,
  });
}
