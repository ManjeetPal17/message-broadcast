import 'package:flutter/material.dart';
import '../models/sent_message.dart';
import '../models/share_platform.dart';

class ContactListScreen extends StatelessWidget {
  final SentMessage sentMessage;

  const ContactListScreen({
    super.key,
    required this.sentMessage,
  });

  String _platformLabel(SharePlatform p) {
    switch (p) {
      case SharePlatform.whatsapp:
        return 'WhatsApp';
      case SharePlatform.instagram:
        return 'Instagram';
      case SharePlatform.twitter:
        return 'Twitter';
      case SharePlatform.facebook:
        return 'Facebook';
      case SharePlatform.sms:
        return 'SMS';
      case SharePlatform.email:
        return 'Email';
      case SharePlatform.copy:
        return 'Copy';
      case SharePlatform.generic:
        return 'Share';
    }
  }

  IconData _platformIcon(SharePlatform p) {
    switch (p) {
      case SharePlatform.whatsapp:
        return Icons.chat;
      case SharePlatform.instagram:
        return Icons.camera_alt_outlined;
      case SharePlatform.twitter:
        return Icons.alternate_email;
      case SharePlatform.facebook:
        return Icons.facebook;
      case SharePlatform.sms:
        return Icons.sms;
      case SharePlatform.email:
        return Icons.email;
      case SharePlatform.copy:
        return Icons.copy;
      case SharePlatform.generic:
        return Icons.share;
    }
  }

  Color _platformColor(SharePlatform p) {
    switch (p) {
      case SharePlatform.whatsapp:
        return const Color(0xFF25D366);
      case SharePlatform.instagram:
        return const Color(0xFFE1306C);
      case SharePlatform.twitter:
        return const Color(0xFF1DA1F2);
      case SharePlatform.facebook:
        return const Color(0xFF1877F2);
      case SharePlatform.sms:
        return Colors.teal;
      case SharePlatform.email:
        return Colors.deepPurple;
      case SharePlatform.copy:
        return Colors.grey;
      case SharePlatform.generic:
        return Colors.blueGrey;
    }
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes} minute${difference.inMinutes > 1 ? 's' : ''} ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} hour${difference.inHours > 1 ? 's' : ''} ago';
    } else {
      return '${timestamp.day}/${timestamp.month}/${timestamp.year} ${timestamp.hour}:${timestamp.minute.toString().padLeft(2, '0')}';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Message Sent'),
        elevation: 0,
      ),
      body: Column(
        children: [
          // Message content card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16.0),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer.withOpacity(0.3),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.message,
                      color: Theme.of(context).colorScheme.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Message Content',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Text(
                    sentMessage.message,
                    style: const TextStyle(fontSize: 15),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _formatTimestamp(sentMessage.timestamp),
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),

          // Recipients count header
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Icon(
                  Icons.people,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Sent to ${sentMessage.recipients.length} contact${sentMessage.recipients.length > 1 ? 's' : ''}',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ],
            ),
          ),

          // Contacts list
          Expanded(
            child: sentMessage.recipients.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.people_outline,
                          size: 64,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No contacts found',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    itemCount: sentMessage.recipients.length,
                    itemBuilder: (context, index) {
                      final recipient = sentMessage.recipients[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          leading: Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              color: _platformColor(recipient.platform)
                                  .withOpacity(0.1),
                              borderRadius: BorderRadius.circular(25),
                            ),
                            child: Icon(
                              _platformIcon(recipient.platform),
                              color: _platformColor(recipient.platform),
                              size: 24,
                            ),
                          ),
                          title: Text(
                            recipient.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 4),
                              Text(
                                recipient.contactValue,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey.shade700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: _platformColor(recipient.platform)
                                      .withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  _platformLabel(recipient.platform),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: _platformColor(recipient.platform),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          trailing: Icon(
                            Icons.check_circle,
                            color: Colors.green.shade600,
                            size: 24,
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

