// lib/home_screen.dart
// For "Select platforms then Send":
// 1. User selects platforms
// 2. If WhatsApp/Instagram is selected, user must select which contacts to send to
// 3. Individual platform buttons also require contact selection
// 4. After sending, navigate to contact list screen showing all recipients

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter/services.dart'; // Clipboard
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider/path_provider.dart';
import 'models/sent_message.dart';
import 'models/share_platform.dart';
import 'screens/contact_list_screen.dart';
import 'screens/whatsapp_web_view_screen.dart';
import 'utils/whatsapp_api_service.dart';

// Re-export SharePlatform for backward compatibility
export 'models/share_platform.dart';

// Simple contact model
class _Contact {
  final String name;
  final String value; // phone number or username

  const _Contact({required this.name, required this.value});
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _inputController = TextEditingController();
  bool _isProcessing = false;

  // Optional attachment (image or PDF) to send along with the message
  XFile? _attachedFile;

  // selection state used for "Select platforms then Send" dialog
  final Map<SharePlatform, bool> _selected = {
    for (final p in SharePlatform.values) p: false,
  };

  // Store all sent messages history
  final List<SentMessage> _allSentMessages = [];

  // Demo contacts for WhatsApp (phone numbers in international format)
  // This will be merged with phone contacts
  final List<_Contact> _demoWhatsappContacts = const [
    _Contact(name: 'Aman Verma', value: '918948770723'),
    _Contact(name: 'Simran Kaur', value: '911111111112'),
    _Contact(name: 'Rohan Gupta', value: '911111111113'),
    _Contact(name: 'Neha Singh', value: '911111111114'),
    _Contact(name: 'Vikram Rao', value: '911111111115'),
    _Contact(name: 'Pooja Sharma', value: '911111111116'),
    _Contact(name: 'Karan Patel', value: '911111111117'),
    _Contact(name: 'Anjali Das', value: '911111111118'),
    _Contact(name: 'Rahul Jain', value: '911111111119'),
    _Contact(name: 'Priya Nair', value: '911111111120'),
  ];

  // Combined WhatsApp contacts (demo + phone contacts)
  List<_Contact> _whatsappContacts = [];
  bool _contactsLoaded = false;

  // Fake demo contacts for Instagram (usernames)
  final List<_Contact> _instagramContacts = const [
    _Contact(
        name: 'Aman Verma',
        value: '918948770723'), // Reusing number for testing
    _Contact(name: 'Simran Kaur', value: '919876543211'),
    _Contact(name: 'Rohan Gupta', value: '919876543212'),
    _Contact(name: 'Neha Singh', value: '919876543213'),
    _Contact(name: 'Vikram Rao', value: '919876543214'),
    _Contact(name: 'Pooja Sharma', value: '919876543215'),
    _Contact(name: 'Karan Patel', value: '919876543216'),
    _Contact(name: 'Anjali Das', value: '919876543217'),
    _Contact(name: 'Rahul Jain', value: '919876543218'),
    _Contact(name: 'Priya Nair', value: '919876543219'),
  ];

  // Fake demo contacts for Twitter (usernames)
  final List<_Contact> _twitterContacts = const [
    _Contact(name: 'Aman Verma', value: 'aman_verma'),
    _Contact(name: 'Simran Kaur', value: 'simran_kaur'),
    _Contact(name: 'Rohan Gupta', value: 'rohan_gupta'),
    _Contact(name: 'Neha Singh', value: 'neha_singh'),
    _Contact(name: 'Vikram Rao', value: 'vikram_rao'),
    _Contact(name: 'Pooja Sharma', value: 'pooja_sharma'),
    _Contact(name: 'Karan Patel', value: 'karan_patel'),
    _Contact(name: 'Anjali Das', value: 'anjali_das'),
    _Contact(name: 'Rahul Jain', value: 'rahul_jain'),
    _Contact(name: 'Priya Nair', value: 'priya_nair'),
  ];

  // Fake demo contacts for Facebook (profile names)
  final List<_Contact> _facebookContacts = const [
    _Contact(name: 'Aman Verma', value: 'facebook.com/aman.verma'),
    _Contact(name: 'Simran Kaur', value: 'facebook.com/simran.kaur'),
    _Contact(name: 'Rohan Gupta', value: 'facebook.com/rohan.gupta'),
    _Contact(name: 'Neha Singh', value: 'facebook.com/neha.singh'),
    _Contact(name: 'Vikram Rao', value: 'facebook.com/vikram.rao'),
    _Contact(name: 'Pooja Sharma', value: 'facebook.com/pooja.sharma'),
    _Contact(name: 'Karan Patel', value: 'facebook.com/karan.patel'),
    _Contact(name: 'Anjali Das', value: 'facebook.com/anjali.das'),
    _Contact(name: 'Rahul Jain', value: 'facebook.com/rahul.jain'),
    _Contact(name: 'Priya Nair', value: 'facebook.com/priya.nair'),
  ];

  // Fake demo contacts for Email (email addresses)
  final List<_Contact> _emailContacts = const [
    _Contact(name: 'Aman Verma', value: 'aman.verma@email.com'),
    _Contact(name: 'Simran Kaur', value: 'simran.kaur@email.com'),
    _Contact(name: 'Rohan Gupta', value: 'rohan.gupta@email.com'),
    _Contact(name: 'Neha Singh', value: 'neha.singh@email.com'),
    _Contact(name: 'Vikram Rao', value: 'vikram.rao@email.com'),
    _Contact(name: 'Pooja Sharma', value: 'pooja.sharma@email.com'),
    _Contact(name: 'Karan Patel', value: 'karan.patel@email.com'),
    _Contact(name: 'Anjali Das', value: 'anjali.das@email.com'),
    _Contact(name: 'Rahul Jain', value: 'rahul.jain@email.com'),
    _Contact(name: 'Priya Nair', value: 'priya.nair@email.com'),
  ];

  // Saved sender phone (used when Firebase Auth is bypassed)
  String _savedPhone = '919876543210';
  String _savedName = '';

  @override
  void initState() {
    super.initState();
    // Initialize with demo contacts
    _whatsappContacts = List.from(_demoWhatsappContacts);

    // Load saved phone + name from prefs, then check profile
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _loadSavedProfile();
      _checkAndAskName();
    });
  }

  Future<void> _loadSavedProfile() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final phone = prefs.getString('user_phone');
      final name = prefs.getString('user_name');
      if (phone != null && phone.isNotEmpty) {
        setState(() {
          _savedPhone = phone;
          _savedName = name ?? '';
        });
      }
    } catch (_) {}
  }

  Future<void> _saveSenderProfile(String phone, String name) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_phone', phone);
      await prefs.setString('user_name', name);
      setState(() {
        _savedPhone = phone;
        _savedName = name;
      });
    } catch (_) {}
  }

  /// Returns the effective sender phone (Firebase or saved fallback)
  String get _effectiveSenderPhone {
    final user = FirebaseAuth.instance.currentUser;
    if (user?.phoneNumber != null && user!.phoneNumber!.isNotEmpty) {
      return user.phoneNumber!.replaceAll('+', '');
    }
    return _savedPhone;
  }

  /// Returns the effective sender name (Firebase or saved fallback)
  String get _effectiveSenderName {
    final user = FirebaseAuth.instance.currentUser;
    if (user?.displayName != null && user!.displayName!.isNotEmpty) {
      return user.displayName!;
    }
    return _savedName;
  }

  Future<void> _checkAndAskName() async {
    final user = FirebaseAuth.instance.currentUser;
    // If Firebase user has no name, or no Firebase user at all and no saved profile
    if (user != null &&
        (user.displayName == null || user.displayName!.isEmpty)) {
      _showNameUpdateDialog();
    } else if (user == null && (_savedName.isEmpty || _savedPhone == '919876543210')) {
      // Auth is bypassed — ask for phone + name so messages are attributable
      _showProfileSetupDialog();
    }
  }

  void _showNameUpdateDialog() {
    final nameController = TextEditingController();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Complete Profile'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
                'Please enter your name so others know who is messaging them.'),
            const SizedBox(height: 16),
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Your Name',
                border: OutlineInputBorder(),
              ),
              textCapitalization: TextCapitalization.words,
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () async {
              final name = nameController.text.trim();
              if (name.isNotEmpty) {
                try {
                  await FirebaseAuth.instance.currentUser
                      ?.updateDisplayName(name);
                  if (mounted) Navigator.pop(context);
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error updating name: $e')),
                  );
                }
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  /// Shows a setup dialog when Firebase Auth is bypassed,
  /// so the user can set their own phone + name for message attribution.
  void _showProfileSetupDialog() {
    final phoneController = TextEditingController(text: _savedPhone == '919876543210' ? '' : _savedPhone);
    final nameController = TextEditingController(text: _savedName);
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Set Your Identity'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter your phone & name so messages are linked to you in the web portals.',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Your Phone (e.g. 919876543210)',
                border: OutlineInputBorder(),
                helperText: 'Use this same number to log into WhatsApp/Instagram web',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Your Name',
                border: OutlineInputBorder(),
              ),
              textCapitalization: TextCapitalization.words,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Skip'),
          ),
          ElevatedButton(
            onPressed: () async {
              final phone = phoneController.text.trim().replaceAll(RegExp(r'[^\d]'), '');
              final name = nameController.text.trim();
              if (phone.length >= 10) {
                await _saveSenderProfile(phone, name);
                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Profile set: $phone (${name.isEmpty ? "no name" : name})')),
                  );
                }
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please enter a valid phone number')),
                );
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showBackendSettingsDialog() {
    final urlController =
        TextEditingController(text: WhatsAppBackendService.backendBaseUrl);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Backend Settings'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Backend URL for messaging:'),
            const SizedBox(height: 8),
            TextField(
              controller: urlController,
              decoration: const InputDecoration(
                hintText: 'http://192.168.1.X:5000',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            const Text('Tips:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
            const Text('• Emulator: http://10.0.2.2:5000',
                style: TextStyle(fontSize: 12)),
            const Text('• Physical Device: http://<PC_IP>:5000',
                style: TextStyle(fontSize: 12)),
            const SizedBox(height: 16),
            Center(
              child: ElevatedButton.icon(
                icon: const Icon(Icons.wifi_find),
                label: const Text('Test Connection'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue.shade50,
                  foregroundColor: Colors.blue,
                ),
                onPressed: () async {
                  // Save temporary URL to test
                  final tempUrl = urlController.text.trim();
                  if (tempUrl.isEmpty) return;

                  final oldUrl = WhatsAppBackendService.backendBaseUrl;
                  WhatsAppBackendService.backendBaseUrl = tempUrl;

                  showDialog(
                    context: context,
                    barrierDismissible: false,
                    builder: (ctx) =>
                        const Center(child: CircularProgressIndicator()),
                  );

                  try {
                    final result =
                        await WhatsAppBackendService.testConnection();
                    if (context.mounted)
                      Navigator.pop(context); // Close loading

                    if (context.mounted) {
                      showDialog(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Connection Successful'),
                          content: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Backend: Connected ✅'),
                              const SizedBox(height: 8),
                              Text(
                                  'WhatsApp API: ${result['success'] == true ? "Connected ✅" : "Not Configured ⚠️"}'),
                              if (result['success'] == false)
                                Padding(
                                  padding: const EdgeInsets.only(top: 8.0),
                                  child: Text('Error: ${result['message']}',
                                      style: const TextStyle(
                                          color: Colors.red, fontSize: 12)),
                                ),
                            ],
                          ),
                          actions: [
                            TextButton(
                                onPressed: () => Navigator.pop(ctx),
                                child: const Text('OK'))
                          ],
                        ),
                      );
                    }
                  } catch (e) {
                    WhatsAppBackendService.backendBaseUrl =
                        oldUrl; // Revert if failed
                    if (context.mounted)
                      Navigator.pop(context); // Close loading

                    if (context.mounted) {
                      showDialog(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Connection Failed'),
                          content:
                              Text(e.toString().replaceAll('Exception: ', '')),
                          actions: [
                            TextButton(
                                onPressed: () => Navigator.pop(ctx),
                                child: const Text('OK'))
                          ],
                        ),
                      );
                    }
                  }
                },
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final url = urlController.text.trim();
              if (url.isNotEmpty) {
                await WhatsAppBackendService.saveBackendUrl(url);
                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Backend URL updated to $url')),
                  );
                }
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _logout(BuildContext context) async {
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Logged out')));
  }

  /// Request contacts permission and load phone contacts
  Future<bool> _requestContactsPermission() async {
    if (Platform.isAndroid) {
      final status = await Permission.contacts.request();
      if (status.isGranted) {
        return true;
      } else if (status.isPermanentlyDenied) {
        if (mounted) {
          await showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Contacts Permission Required'),
              content: const Text(
                'Please enable contacts permission in app settings to access your phone contacts.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    openAppSettings();
                  },
                  child: const Text('Open Settings'),
                ),
              ],
            ),
          );
        }
        return false;
      }
      return false;
    } else if (Platform.isIOS) {
      final status = await Permission.contacts.request();
      return status.isGranted;
    }
    return false;
  }

  /// Load phone contacts and merge with demo contacts
  Future<void> _loadPhoneContacts() async {
    if (_contactsLoaded) return;

    try {
      // Request permission first
      final hasPermission = await _requestContactsPermission();
      if (!hasPermission) {
        // Keep only demo contacts if permission denied
        setState(() {
          _whatsappContacts = List.from(_demoWhatsappContacts);
          _contactsLoaded = true;
        });
        return;
      }

      // Request read permission for flutter_contacts
      final granted = await FlutterContacts.requestPermission(readonly: true);
      if (!granted) {
        setState(() {
          _whatsappContacts = List.from(_demoWhatsappContacts);
          _contactsLoaded = true;
        });
        return;
      }

      // Load all contacts
      final contacts = await FlutterContacts.getContacts(
        withProperties: true,
      );

      // Convert to _Contact format and filter for contacts with phone numbers
      final phoneContacts = <_Contact>[];
      for (final contact in contacts) {
        if (contact.phones.isNotEmpty) {
          // Use first phone number
          final phone = contact.phones.first.number;
          // Clean phone number (remove spaces, dashes, etc.)
          final cleanPhone = phone.replaceAll(RegExp(r'[\s\-\(\)]'), '');
          // Remove leading + if present
          final phoneNumber =
              cleanPhone.startsWith('+') ? cleanPhone.substring(1) : cleanPhone;

          // Only add if phone number is valid (at least 10 digits)
          if (phoneNumber.length >= 10) {
            phoneContacts.add(_Contact(
              name: contact.displayName.isNotEmpty
                  ? contact.displayName
                  : 'Unknown',
              value: phoneNumber,
            ));
          }
        }
      }

      // Merge demo contacts with phone contacts
      // Use a Set to avoid duplicates based on phone number
      final Map<String, _Contact> uniqueContacts = {};

      // Add demo contacts first
      for (final contact in _demoWhatsappContacts) {
        uniqueContacts[contact.value] = contact;
      }

      // Add phone contacts (phone contacts will override demo if same number)
      for (final contact in phoneContacts) {
        uniqueContacts[contact.value] = contact;
      }

      setState(() {
        _whatsappContacts = uniqueContacts.values.toList();
        // Sort by name
        _whatsappContacts.sort((a, b) => a.name.compareTo(b.name));
        _contactsLoaded = true;
      });
    } catch (e) {
      // If error, just use demo contacts
      setState(() {
        _whatsappContacts = List.from(_demoWhatsappContacts);
        _contactsLoaded = true;
      });
    }
  }

  /// Entry from the "Select platforms then Send" button:
  /// 1. Ask user to pick platforms and contacts (all in one dialog).
  /// 2. Send messages to selected contacts.
  /// 3. After sending, show success + navigate to contact list screen.
  void _onSendPressed() async {
    final val = _inputController.text.trim();
    if (val.isEmpty && _attachedFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Please enter a message or attach a file')));
      return;
    }

    // Load WhatsApp contacts first (they may include phone contacts)
    await _loadPhoneContacts();

    // Show selection dialog and get chosen platforms with their contacts
    final platformContactsMap = await _showPlatformSelectionDialog();
    if (platformContactsMap == null) return; // user cancelled
    if (platformContactsMap.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No platforms or contacts selected')));
      return;
    }

    setState(() => _isProcessing = true);

    // Track all recipients across all platforms
    final List<MessageRecipient> allRecipients = [];

    for (final entry in platformContactsMap.entries) {
      final p = entry.key;
      final selectedContacts = entry.value;

      // Skip platforms that require contacts but none were selected
      final requiresContacts = p == SharePlatform.whatsapp ||
          p == SharePlatform.sms ||
          p == SharePlatform.instagram ||
          p == SharePlatform.twitter ||
          p == SharePlatform.facebook ||
          p == SharePlatform.email;

      if (requiresContacts && selectedContacts.isEmpty) continue;

      try {
        if (p == SharePlatform.whatsapp) {
          // Load phone contacts first to ensure we have latest list
          await _loadPhoneContacts();

          if (selectedContacts.isNotEmpty) {
            try {
              final recipients = selectedContacts
                  .map((c) => {
                        'phone': c.value,
                        'name': c.name,
                      })
                  .toList();

              // Actual sending via Backend API (Cloud API)
              // We pass the current user's phone number as 'sender' to sync with the web portal
              final response = await WhatsAppBackendService.sendBulkMessage(
                recipients: recipients,
                message: val,
                sender: _effectiveSenderPhone,
                senderName: _effectiveSenderName,
                platform: 'whatsapp',
              );

              // Backend returns 'data' (list of message docs with 'receiver'), not 'results'/'phone'
              final data = response['data'] as List<dynamic>? ?? [];
              for (final res in data) {
                final map = res as Map<String, dynamic>? ?? {};
                final phone =
                    (map['receiver'] ?? map['phone'])?.toString() ?? '';
                if (phone.isEmpty) continue;
                final contact = selectedContacts.firstWhere(
                    (c) =>
                        _normalizePhoneForMatch(c.value) ==
                        _normalizePhoneForMatch(phone),
                    orElse: () => _Contact(name: 'Unknown', value: phone));

                allRecipients.add(MessageRecipient(
                  name: contact.name,
                  contactValue: contact.value,
                  platform: SharePlatform.whatsapp,
                ));
              }
              // If backend returned no data entries, still add all selected contacts as recipients
              final waCount = allRecipients
                  .where((r) => r.platform == SharePlatform.whatsapp)
                  .length;
              if (waCount < selectedContacts.length) {
                for (final c in selectedContacts) {
                  if (allRecipients.any((r) =>
                      r.contactValue == c.value &&
                      r.platform == SharePlatform.whatsapp)) continue;
                  allRecipients.add(MessageRecipient(
                      name: c.name,
                      contactValue: c.value,
                      platform: SharePlatform.whatsapp));
                }
              }
            } catch (e) {
              // Fallback: if bulk API fails or not configured, just add to list for UI feedback
              // but show error message to user
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text('WhatsApp API Error: $e'),
                  backgroundColor: Colors.red,
                ));
              }
              // Even if API fails, we add them to the list so user sees who they TRIED to send to
              for (final c in selectedContacts) {
                allRecipients.add(MessageRecipient(
                  name: c.name,
                  contactValue: c.value,
                  platform: SharePlatform.whatsapp,
                ));
              }
            }
          }
        } else if (p == SharePlatform.instagram) {
          // Send to selected Instagram contacts via Backend API
          if (selectedContacts.isNotEmpty) {
            try {
              final recipients = selectedContacts
                  .map((c) => {
                        'phone': c.value,
                        'name': c.name,
                      })
                  .toList();

              // Use sendBulkMessage to send to backend
              // Backend will store it and Instagram Web will poll it
              await WhatsAppBackendService.sendBulkMessage(
                recipients: recipients,
                message: val,
                sender: _effectiveSenderPhone,
                senderName: _effectiveSenderName,
                platform: 'instagram',
              );

              // Add to local history for UI
              for (final c in selectedContacts) {
                allRecipients.add(MessageRecipient(
                  name: c.name,
                  contactValue: c.value,
                  platform: SharePlatform.instagram,
                ));
              }
            } catch (e) {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text('Instagram API Error: $e'),
                  backgroundColor: Colors.red,
                ));
              }
              // Add to history anyway to show attempt
              for (final c in selectedContacts) {
                allRecipients.add(MessageRecipient(
                  name: c.name,
                  contactValue: c.value,
                  platform: SharePlatform.instagram,
                ));
              }
            }
          }
        } else if (p == SharePlatform.twitter) {
          // Simulate sending to selected Twitter contacts
          for (final c in selectedContacts) {
            allRecipients.add(MessageRecipient(
              name: c.name,
              contactValue: '@${c.value}',
              platform: SharePlatform.twitter,
            ));
          }
        } else if (p == SharePlatform.facebook) {
          // Simulate sending to selected Facebook contacts
          for (final c in selectedContacts) {
            allRecipients.add(MessageRecipient(
              name: c.name,
              contactValue: c.value,
              platform: SharePlatform.facebook,
            ));
          }
        } else if (p == SharePlatform.sms) {
          // Load phone contacts first to ensure we have latest list
          await _loadPhoneContacts();

          // Simulate sending to selected SMS contacts
          for (final c in selectedContacts) {
            allRecipients.add(MessageRecipient(
              name: c.name,
              contactValue: c.value,
              platform: SharePlatform.sms,
            ));
          }
        } else if (p == SharePlatform.email) {
          // Simulate sending to selected Email contacts
          for (final c in selectedContacts) {
            allRecipients.add(MessageRecipient(
              name: c.name,
              contactValue: c.value,
              platform: SharePlatform.email,
            ));
          }
        } else {
          // Other platforms: normal single send (no contacts)
          final recipient = await _sendToPlatform(p, val,
              usePickerForContacts: _attachedFile == null);
          if (recipient != null) {
            allRecipients.add(recipient);
          }
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text('Failed to share on ${_platformLabel(p)}: $e')));
        }
      }
    }

    if (!mounted) return;

    // Simulate sending delay
    await Future.delayed(const Duration(milliseconds: 500));

    setState(() {
      _isProcessing = false;
      _inputController.clear();
      _attachedFile = null;
    });

    // Save sent message to history first
    if (allRecipients.isNotEmpty) {
      final sentMessage = SentMessage(
        message: val,
        timestamp: DateTime.now(),
        recipients: allRecipients,
      );

      setState(() {
        _allSentMessages.add(sentMessage);
      });

      // Navigate to contact list screen to show success
      if (mounted) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => ContactListScreen(sentMessage: sentMessage),
          ),
        );
      }
    } else {
      // Show success message if no recipients (shouldn't happen, but just in case)
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Message sent successfully.'),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(10)),
          ),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  /// Shows an AlertDialog with checkbox list for each platform.
  /// When a platform is checked, shows its contacts inline.
  /// Returns Map of platform -> selected contacts for that platform.
  Future<Map<SharePlatform, List<_Contact>>?>
      _showPlatformSelectionDialog() async {
    final Map<SharePlatform, bool> temp = {
      for (final e in _selected.entries) e.key: e.value
    };
    bool selectAll = temp.values.every((v) => v);

    // Track selected contacts for each platform
    // Note: WhatsApp and SMS contacts will be initialized dynamically in the dialog
    final Map<SharePlatform, Map<_Contact, bool>> platformContacts = {
      SharePlatform.whatsapp: {},
      SharePlatform.sms: {},
      SharePlatform.instagram: {for (final c in _instagramContacts) c: false},
      SharePlatform.twitter: {for (final c in _twitterContacts) c: false},
      SharePlatform.facebook: {for (final c in _facebookContacts) c: false},
      SharePlatform.email: {for (final c in _emailContacts) c: false},
    };

    // Track search queries for each platform
    final Map<SharePlatform, String> platformSearchQueries = {
      SharePlatform.whatsapp: '',
      SharePlatform.sms: '',
      SharePlatform.instagram: '',
      SharePlatform.twitter: '',
      SharePlatform.facebook: '',
      SharePlatform.email: '',
    };

    // Track which platforms have their contact lists expanded
    final Map<SharePlatform, bool> platformExpanded = {
      SharePlatform.whatsapp: false,
      SharePlatform.sms: false,
      SharePlatform.instagram: false,
      SharePlatform.twitter: false,
      SharePlatform.facebook: false,
      SharePlatform.email: false,
    };

    final result = await showDialog<Map<SharePlatform, List<_Contact>>>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(builder: (context, setStateDialog) {
          void _toggleSelectAll(bool value) {
            setStateDialog(() {
              selectAll = value;
              for (final k in temp.keys) temp[k] = value;
            });
          }

          List<_Contact> _getContactsForPlatform(SharePlatform p) {
            switch (p) {
              case SharePlatform.whatsapp:
                return _whatsappContacts;
              case SharePlatform.sms:
                return _whatsappContacts; // SMS uses same phone contacts as WhatsApp
              case SharePlatform.instagram:
                return _instagramContacts;
              case SharePlatform.twitter:
                return _twitterContacts;
              case SharePlatform.facebook:
                return _facebookContacts;
              case SharePlatform.email:
                return _emailContacts;
              default:
                return [];
            }
          }

          void _toggleContact(SharePlatform p, _Contact contact, bool value) {
            setStateDialog(() {
              if (platformContacts[p] != null) {
                platformContacts[p]![contact] = value;
              }
            });
          }

          List<_Contact> _filterContacts(
              List<_Contact> contacts, String query) {
            if (query.isEmpty) return contacts;
            final lowerQuery = query.toLowerCase();
            return contacts.where((contact) {
              return contact.name.toLowerCase().contains(lowerQuery) ||
                  contact.value.toLowerCase().contains(lowerQuery);
            }).toList();
          }

          void _toggleSelectAllContacts(SharePlatform p, bool value) {
            setStateDialog(() {
              if (platformContacts[p] != null) {
                // Get all contacts for this platform
                final allContacts = _getContactsForPlatform(p);
                // Filter contacts based on search query
                final filteredContacts = _filterContacts(
                  allContacts,
                  platformSearchQueries[p] ?? '',
                );

                // Toggle only the filtered contacts
                for (final contact in filteredContacts) {
                  // Make sure contact exists in platformContacts map
                  if (platformContacts[p]!.containsKey(contact)) {
                    platformContacts[p]![contact] = value;
                  }
                }
              }
            });
          }

          return Dialog(
            child: Container(
              width: MediaQuery.of(context).size.width * 0.9,
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.8,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Select platforms and contacts',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.of(context).pop(null),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Flexible(
                    child: SingleChildScrollView(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Select all platforms checkbox
                            CheckboxListTile(
                              value: selectAll,
                              onChanged: (v) => _toggleSelectAll(v ?? false),
                              title: const Text(
                                'Select all platforms',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              controlAffinity: ListTileControlAffinity.leading,
                            ),
                            const Divider(),
                            // Platform checkboxes with inline contacts
                            ...temp.keys.map((p) {
                              final isSelected = temp[p] ?? false;
                              final contacts = _getContactsForPlatform(p);
                              final hasContacts = contacts.isNotEmpty;

                              final isExpanded = platformExpanded[p] ?? false;
                              final selectedCount = platformContacts[p]
                                      ?.entries
                                      .where((e) => e.value)
                                      .length ??
                                  0;

                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Platform checkbox with expand/collapse
                                  Container(
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? _platformColor(p).withOpacity(0.05)
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: CheckboxListTile(
                                      value: isSelected,
                                      onChanged: (v) {
                                        setStateDialog(() {
                                          temp[p] = v ?? false;
                                          selectAll =
                                              temp.values.every((x) => x);

                                          if (v ?? false) {
                                            // Platform checked: initialize contacts if not already done
                                            // Preserve existing selections if contacts were already initialized
                                            if (platformContacts[p]!.isEmpty) {
                                              final contacts =
                                                  _getContactsForPlatform(p);
                                              // Initialize with all contacts unchecked
                                              platformContacts[p] = {
                                                for (final c in contacts)
                                                  c: false
                                              };
                                            } else {
                                              // Contacts already initialized - merge any new contacts that might have been added
                                              final allContacts =
                                                  _getContactsForPlatform(p);
                                              for (final contact
                                                  in allContacts) {
                                                if (!platformContacts[p]!
                                                    .containsKey(contact)) {
                                                  platformContacts[p]![
                                                      contact] = false;
                                                }
                                              }
                                            }
                                            // Auto-expand when platform is checked
                                            if (hasContacts) {
                                              platformExpanded[p] = true;
                                            }
                                          } else {
                                            // Platform unchecked: collapse and clear search query, keep contact selections
                                            platformExpanded[p] = false;
                                            platformSearchQueries[p] = '';
                                          }
                                        });
                                      },
                                      title: Row(
                                        children: [
                                          Icon(_platformIcon(p),
                                              color: _platformColor(p),
                                              size: 20),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              _platformLabel(p),
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                          // Show selected count when platform is checked
                                          if (isSelected && hasContacts)
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 4,
                                              ),
                                              decoration: BoxDecoration(
                                                color: _platformColor(p)
                                                    .withOpacity(0.2),
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                              child: Text(
                                                '$selectedCount selected',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                  color: _platformColor(p),
                                                ),
                                              ),
                                            ),
                                          // Expand/collapse button
                                          if (isSelected && hasContacts) ...[
                                            const SizedBox(width: 8),
                                            IconButton(
                                              icon: Icon(
                                                isExpanded
                                                    ? Icons.expand_less
                                                    : Icons.expand_more,
                                                size: 20,
                                                color: _platformColor(p),
                                              ),
                                              onPressed: () {
                                                setStateDialog(() {
                                                  platformExpanded[p] =
                                                      !isExpanded;
                                                });
                                              },
                                              padding: EdgeInsets.zero,
                                              constraints:
                                                  const BoxConstraints(),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),
                                  // Show contacts if platform is selected, has contacts, and is expanded
                                  if (isSelected &&
                                      hasContacts &&
                                      isExpanded) ...[
                                    Padding(
                                      padding: const EdgeInsets.only(
                                          left: 48.0, top: 8.0),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          // Search bar for contacts
                                          Container(
                                            margin: const EdgeInsets.only(
                                                bottom: 8.0),
                                            decoration: BoxDecoration(
                                              color: Colors.grey.shade100,
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              border: Border.all(
                                                  color: Colors.grey.shade300),
                                            ),
                                            child: TextField(
                                              onChanged: (value) {
                                                setStateDialog(() {
                                                  platformSearchQueries[p] =
                                                      value;
                                                });
                                              },
                                              decoration: InputDecoration(
                                                hintText:
                                                    'Search ${_platformLabel(p)} contacts...',
                                                prefixIcon: const Icon(
                                                    Icons.search,
                                                    size: 20),
                                                suffixIcon:
                                                    platformSearchQueries[p]
                                                                ?.isNotEmpty ==
                                                            true
                                                        ? IconButton(
                                                            icon: const Icon(
                                                                Icons.clear,
                                                                size: 20),
                                                            onPressed: () {
                                                              setStateDialog(
                                                                  () {
                                                                platformSearchQueries[
                                                                    p] = '';
                                                              });
                                                            },
                                                          )
                                                        : null,
                                                border: InputBorder.none,
                                                contentPadding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 12,
                                                  vertical: 12,
                                                ),
                                                isDense: true,
                                              ),
                                              style:
                                                  const TextStyle(fontSize: 14),
                                            ),
                                          ),
                                          // Select all contacts for this platform
                                          CheckboxListTile(
                                            dense: true,
                                            value: () {
                                              final filteredContacts =
                                                  _filterContacts(
                                                contacts,
                                                platformSearchQueries[p] ?? '',
                                              );
                                              if (filteredContacts.isEmpty)
                                                return false;
                                              return filteredContacts.every(
                                                  (contact) =>
                                                      platformContacts[p]
                                                          ?[contact] ??
                                                      false);
                                            }(),
                                            onChanged: (v) =>
                                                _toggleSelectAllContacts(
                                                    p, v ?? false),
                                            title: Text(
                                              'Select all ${_platformLabel(p)} contacts',
                                              style: TextStyle(
                                                fontSize: 13,
                                                color: Colors.grey.shade700,
                                              ),
                                            ),
                                            controlAffinity:
                                                ListTileControlAffinity.leading,
                                          ),
                                          // Individual contact checkboxes (filtered)
                                          ..._filterContacts(
                                            contacts,
                                            platformSearchQueries[p] ?? '',
                                          ).map((contact) {
                                            return Padding(
                                              padding: const EdgeInsets.only(
                                                  left: 16.0),
                                              child: CheckboxListTile(
                                                dense: true,
                                                value: platformContacts[p]
                                                        ?[contact] ??
                                                    false,
                                                onChanged: (v) =>
                                                    _toggleContact(
                                                        p, contact, v ?? false),
                                                title: Text(
                                                  contact.name,
                                                  style: const TextStyle(
                                                      fontSize: 13),
                                                ),
                                                subtitle: Text(
                                                  contact.value,
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    color: Colors.grey.shade600,
                                                  ),
                                                ),
                                                controlAffinity:
                                                    ListTileControlAffinity
                                                        .leading,
                                              ),
                                            );
                                          }),
                                          // Show message if no contacts match search
                                          if (_filterContacts(
                                                contacts,
                                                platformSearchQueries[p] ?? '',
                                              ).isEmpty &&
                                              platformSearchQueries[p]
                                                      ?.isNotEmpty ==
                                                  true)
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                left: 16.0,
                                                top: 8.0,
                                                bottom: 8.0,
                                              ),
                                              child: Text(
                                                'No contacts found matching "${platformSearchQueries[p]}"',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.grey.shade600,
                                                  fontStyle: FontStyle.italic,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 8),
                                ],
                              );
                            }),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(null),
                          child: const Text('Cancel'),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          onPressed: () {
                            _selected
                                .updateAll((key, value) => temp[key] ?? false);

                            // Build result map: platform -> selected contacts
                            final Map<SharePlatform, List<_Contact>> result =
                                {};

                            for (final p in temp.keys) {
                              if (temp[p] == true) {
                                if (platformContacts[p] != null &&
                                    platformContacts[p]!.isNotEmpty) {
                                  // Platform has contacts: only include if contacts are selected
                                  final selected = platformContacts[p]!
                                      .entries
                                      .where((e) => e.value)
                                      .map((e) => e.key)
                                      .toList();
                                  if (selected.isNotEmpty) {
                                    result[p] = selected;
                                  }
                                } else {
                                  // Platform has no contacts (SMS, Email, etc.): include with empty list
                                  result[p] = [];
                                }
                              }
                            }

                            Navigator.of(context).pop(result);
                          },
                          child: const Text('Send'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        });
      },
    );

    return result;
  }

  /// Bottom sheet to pick a single contact for a platform
  /// (used ONLY when pressing platform buttons individually).
  Future<_Contact?> _pickContactForPlatform(
    SharePlatform p, {
    required String title,
    required List<_Contact> contacts,
  }) async {
    return showModalBottomSheet<_Contact>(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text(title,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16)),
              ),
              const Divider(height: 1),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: contacts.length,
                  itemBuilder: (context, index) {
                    final c = contacts[index];
                    return ListTile(
                      leading: CircleAvatar(
                        child: Text(c.name[0]),
                      ),
                      title: Text(c.name),
                      subtitle: Text(c.value),
                      onTap: () => Navigator.of(context).pop(c),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Show dialog with contacts that received the message
  Future<void> _showSentContactsDialog(
      List<MessageRecipient> recipients, String message) async {
    await showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Row(
            children: [
              Icon(
                Icons.check_circle,
                color: Colors.green.shade600,
                size: 24,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Message Sent Successfully',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Message preview
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Message:',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey.shade700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        message,
                        style: const TextStyle(fontSize: 14),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // Recipients header
                Row(
                  children: [
                    Icon(
                      Icons.people,
                      color: Theme.of(context).colorScheme.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Sent to ${recipients.length} contact${recipients.length > 1 ? 's' : ''}:',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Contacts list
                SizedBox(
                  height: recipients.length > 5 ? 300 : null,
                  child: ListView.builder(
                    shrinkWrap: recipients.length <= 5,
                    itemCount: recipients.length,
                    itemBuilder: (context, index) {
                      final recipient = recipients[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        elevation: 1,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: ListTile(
                          dense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          leading: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: _platformColor(recipient.platform)
                                  .withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Icon(
                              _platformIcon(recipient.platform),
                              color: _platformColor(recipient.platform),
                              size: 20,
                            ),
                          ),
                          title: Text(
                            recipient.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 2),
                              Text(
                                recipient.contactValue,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: _platformColor(recipient.platform)
                                      .withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  _platformLabel(recipient.platform),
                                  style: TextStyle(
                                    fontSize: 10,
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
                            size: 20,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
            FilledButton.icon(
              onPressed: () {
                Navigator.of(context).pop();
                // Navigate to full contact list screen
                final sentMessage = SentMessage(
                  message: message,
                  timestamp: DateTime.now(),
                  recipients: recipients,
                );
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) =>
                        ContactListScreen(sentMessage: sentMessage),
                  ),
                );
              },
              icon: const Icon(Icons.list, size: 18),
              label: const Text('View Full List'),
            ),
          ],
        );
      },
    );
  }

  /// Show WhatsApp contact list screen with all contacts (demo + phone)
  /// Returns list of selected contacts
  Future<List<_Contact>?> _showWhatsAppContactList(String message) async {
    // Load phone contacts first
    await _loadPhoneContacts();

    final Map<_Contact, bool> selectedContacts = {
      for (final contact in _whatsappContacts) contact: false,
    };
    bool selectAll = false;

    return await Navigator.of(context).push<List<_Contact>>(
      MaterialPageRoute(
        builder: (context) {
          return _WhatsAppContactListScreen(
            message: message,
            contacts: _whatsappContacts,
            selectedContacts: selectedContacts,
            selectAll: selectAll,
          );
        },
      ),
    );
  }

  /// Multi-select contact picker for WhatsApp/Instagram contacts
  /// Returns list of selected contacts
  Future<List<_Contact>> _pickMultipleContactsForPlatform({
    required String title,
    required List<_Contact> contacts,
  }) async {
    final Map<_Contact, bool> selectedContacts = {
      for (final contact in contacts) contact: false,
    };
    bool selectAll = false;

    final result = await showDialog<List<_Contact>>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(builder: (context, setStateDialog) {
          void _toggleSelectAll(bool value) {
            setStateDialog(() {
              selectAll = value;
              for (final contact in selectedContacts.keys) {
                selectedContacts[contact] = value;
              }
            });
          }

          return AlertDialog(
            title: Text(title),
            content: SizedBox(
              width: double.maxFinite,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CheckboxListTile(
                    value: selectAll,
                    onChanged: (v) => _toggleSelectAll(v ?? false),
                    title: const Text('Select all'),
                    controlAffinity: ListTileControlAffinity.leading,
                  ),
                  const Divider(),
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: contacts.length,
                      itemBuilder: (context, index) {
                        final contact = contacts[index];
                        return CheckboxListTile(
                          value: selectedContacts[contact] ?? false,
                          onChanged: (v) {
                            setStateDialog(() {
                              selectedContacts[contact] = v ?? false;
                              selectAll =
                                  selectedContacts.values.every((x) => x);
                            });
                          },
                          title: Text(contact.name),
                          subtitle: Text(contact.value),
                          secondary: CircleAvatar(
                            child: Text(contact.name[0]),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(null),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () {
                  final selected = selectedContacts.entries
                      .where((e) => e.value)
                      .map((e) => e.key)
                      .toList();
                  Navigator.of(context).pop(selected);
                },
                child: const Text('Send'),
              ),
            ],
          );
        });
      },
    );

    return result ?? [];
  }

  /// Send to a single platform.
  /// If usePickerForContacts = true (default), WhatsApp/Instagram show contact picker.
  /// If false, it will NOT open picker (used in bulk "Select platforms then Send").
  /// Returns MessageRecipient if a contact was used, null otherwise.
  Future<MessageRecipient?> _sendToPlatform(
    SharePlatform p,
    String message, {
    bool usePickerForContacts = true,
  }) async {
    switch (p) {
      case SharePlatform.whatsapp:
        if (usePickerForContacts) {
          // Load phone contacts first
          await _loadPhoneContacts();
          final contact = await _pickContactForPlatform(
            SharePlatform.whatsapp,
            title: 'Select WhatsApp contact',
            contacts: _whatsappContacts,
          );
          if (contact != null) {
            await _sendViaWhatsApp(message, phoneNumber: contact.value);
            return MessageRecipient(
              name: contact.name,
              contactValue: contact.value,
              platform: SharePlatform.whatsapp,
            );
          }
        } else {
          // bulk mode should not come here; handled in _onSendPressed
          await _sendViaWhatsApp(message);
          return null;
        }
        break;

      case SharePlatform.instagram:
        if (usePickerForContacts) {
          final contact = await _pickContactForPlatform(
            SharePlatform.instagram,
            title: 'Select Instagram contact',
            contacts: _instagramContacts,
          );
          if (contact != null) {
            await _sendViaInstagram(message, contactName: contact.name);
            return MessageRecipient(
              name: contact.name,
              contactValue: contact.value,
              platform: SharePlatform.instagram,
            );
          }
        } else {
          await _sendViaInstagram(message);
        }
        break;

      case SharePlatform.twitter:
        if (usePickerForContacts) {
          final contact = await _pickContactForPlatform(
            SharePlatform.twitter,
            title: 'Select Twitter contact',
            contacts: _twitterContacts,
          );
          if (contact != null) {
            await _sendViaTwitter(
              message,
              contactHandle: contact.value,
            );
            return MessageRecipient(
              name: contact.name,
              contactValue: '@${contact.value}',
              platform: SharePlatform.twitter,
            );
          }
        } else {
          await _sendViaTwitter(message);
          return MessageRecipient(
            name: 'Twitter',
            contactValue: 'twitter.com',
            platform: SharePlatform.twitter,
          );
        }
        break;
      case SharePlatform.facebook:
        if (usePickerForContacts) {
          final contact = await _pickContactForPlatform(
            SharePlatform.facebook,
            title: 'Select Facebook contact',
            contacts: _facebookContacts,
          );
          if (contact != null) {
            await _sendViaFacebook(
              message,
              contactName: contact.name,
            );
            return MessageRecipient(
              name: contact.name,
              contactValue: contact.value,
              platform: SharePlatform.facebook,
            );
          }
        } else {
          await _sendViaFacebook(message);
          return MessageRecipient(
            name: 'Facebook',
            contactValue: 'facebook.com',
            platform: SharePlatform.facebook,
          );
        }
        break;
      case SharePlatform.sms:
        if (usePickerForContacts) {
          // Load phone contacts first
          await _loadPhoneContacts();
          final contact = await _pickContactForPlatform(
            SharePlatform.sms,
            title: 'Select SMS contact',
            contacts: _whatsappContacts,
          );
          if (contact != null) {
            await _sendViaSms(message, phoneNumber: contact.value);
            return MessageRecipient(
              name: contact.name,
              contactValue: contact.value,
              platform: SharePlatform.sms,
            );
          }
        } else {
          await _sendViaSms(message);
          return MessageRecipient(
            name: 'SMS',
            contactValue: 'SMS',
            platform: SharePlatform.sms,
          );
        }
        break;
      case SharePlatform.email:
        if (usePickerForContacts) {
          final contact = await _pickContactForPlatform(
            SharePlatform.email,
            title: 'Select Email contact',
            contacts: _emailContacts,
          );
          if (contact != null) {
            await _sendViaEmail(
              message,
              emailAddress: contact.value,
              contactName: contact.name,
            );
            return MessageRecipient(
              name: contact.name,
              contactValue: contact.value,
              platform: SharePlatform.email,
            );
          }
        } else {
          await _sendViaEmail(message);
          return MessageRecipient(
            name: 'Email',
            contactValue: 'Email',
            platform: SharePlatform.email,
          );
        }
        break;
      case SharePlatform.copy:
        await _copyToClipboard(message);
        return MessageRecipient(
          name: 'Clipboard',
          contactValue: 'Copied',
          platform: SharePlatform.copy,
        );
      case SharePlatform.generic:
        await _shareGeneric(message);
        return MessageRecipient(
          name: 'Share',
          contactValue: 'Shared',
          platform: SharePlatform.generic,
        );
    }
    return null;
  }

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

  String _encodeForQuery(String input) => Uri.encodeComponent(input);

  /// Normalize phone for matching (same as backend: digits only, 10-digit → 91 prefix)
  String _normalizePhoneForMatch(String phone) {
    String cleaned = phone.replaceAll(RegExp(r'[^\d]'), '');
    if (cleaned.startsWith('0')) cleaned = cleaned.substring(1);
    if (cleaned.length == 10) return '91$cleaned';
    return cleaned;
  }

  /// Format phone number for WhatsApp (international format without +)
  String _formatPhoneForWhatsApp(String phone) {
    // Remove all non-digit characters
    String cleaned = phone.replaceAll(RegExp(r'[^\d]'), '');

    // If it starts with 0, remove it (local format)
    if (cleaned.startsWith('0')) {
      cleaned = cleaned.substring(1);
    }

    // If it doesn't start with country code, assume it's already in international format
    // WhatsApp requires international format without + sign
    return cleaned;
  }

  Future<void> _sendViaWhatsApp(String message, {String? phoneNumber}) async {
    final encoded = Uri.encodeComponent(message);

    Uri native;
    Uri waMe;

    if (phoneNumber != null && phoneNumber.isNotEmpty) {
      // Format phone number for WhatsApp (international format without +)
      final formattedPhone = _formatPhoneForWhatsApp(phoneNumber);

      // WhatsApp native URI format (Android): whatsapp://send?phone=COUNTRYCODE&text=MESSAGE
      // This format ensures the message appears directly in the chat
      native = Uri.parse('whatsapp://send?phone=$formattedPhone&text=$encoded');

      // WhatsApp web/fallback format: https://wa.me/PHONE?text=MESSAGE
      // This also ensures messages appear in WhatsApp chats
      waMe = Uri.parse('https://wa.me/$formattedPhone?text=$encoded');
    } else {
      // Open WhatsApp without specific contact
      native = Uri.parse('whatsapp://send?text=$encoded');
      waMe = Uri.parse('https://wa.me/?text=$encoded');
    }

    // Try native WhatsApp first (Android), then web fallback
    // Note: canLaunchUrl can be unreliable, so we try to launch directly
    final preferred = Platform.isAndroid ? [native, waMe] : [waMe, native];

    bool launched = false;
    String? lastError;

    // Try to launch directly first (more reliable than canLaunchUrl)
    for (final uri in preferred) {
      try {
        await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
        launched = true;

        // Small delay to ensure WhatsApp opens and message is pre-filled
        await Future.delayed(const Duration(milliseconds: 500));
        return;
      } catch (e) {
        lastError = e.toString();
        // Continue to next URI if this one fails
        continue;
      }
    }

    // If direct launch failed, try with canLaunchUrl check as fallback
    if (!launched) {
      for (final uri in preferred) {
        try {
          if (await canLaunchUrl(uri)) {
            await launchUrl(
              uri,
              mode: LaunchMode.externalApplication,
            );
            launched = true;
            await Future.delayed(const Duration(milliseconds: 500));
            return;
          }
        } catch (e) {
          continue;
        }
      }
    }

    if (!launched) {
      throw 'WhatsApp may not be installed. Please install WhatsApp from Play Store or try again.';
    }
  }

  Future<void> _sendViaInstagram(String message, {String? contactName}) async {
    try {
      final text = contactName == null ? message : 'To $contactName:\n$message';
      await Share.share(text, subject: 'Shared via App');
    } catch (e) {
      throw 'Share sheet failed';
    }
  }

  /// Show a dialog displaying the message being sent and to whom
  Widget _buildSendingIndicator(String message, List<_Contact> contacts) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const CircularProgressIndicator(),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Sending Message...',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'To ${contacts.length} contact${contacts.length > 1 ? 's' : ''}',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Message:',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey.shade700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    message,
                    style: const TextStyle(fontSize: 14),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Recipients:',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade700,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 120,
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: contacts.length,
                itemBuilder: (context, index) {
                  final contact = contacts[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Icon(
                          Icons.person,
                          size: 16,
                          color: Colors.grey.shade600,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            contact.name,
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                        Text(
                          contact.value,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _sendViaTwitter(
    String message, {
    String? contactHandle,
  }) async {
    final text =
        contactHandle == null ? message : 'To @$contactHandle:\n$message';
    final encoded = _encodeForQuery(text);
    final twitterUri = Uri.parse('twitter://post?message=$encoded');
    if (await canLaunchUrl(twitterUri)) {
      await launchUrl(twitterUri, mode: LaunchMode.externalApplication);
      return;
    }
    final webIntent =
        Uri.parse('https://twitter.com/intent/tweet?text=$encoded');
    if (await canLaunchUrl(webIntent)) {
      await launchUrl(webIntent, mode: LaunchMode.externalApplication);
      return;
    }
    throw 'Twitter not available';
  }

  Future<void> _sendViaFacebook(
    String message, {
    String? contactName,
  }) async {
    final text = contactName == null ? message : 'To $contactName:\n$message';
    final encoded = _encodeForQuery(text);
    final fbShare = Uri.parse(
        'fb://facewebmodal/f?href=https://www.facebook.com/sharer/sharer.php?u=$encoded');
    if (await canLaunchUrl(fbShare)) {
      await launchUrl(fbShare, mode: LaunchMode.externalApplication);
      return;
    }
    final webShare =
        Uri.parse('https://www.facebook.com/sharer/sharer.php?u=$encoded');
    if (await canLaunchUrl(webShare)) {
      await launchUrl(webShare, mode: LaunchMode.externalApplication);
      return;
    }
    await _shareGeneric(text);
  }

  Future<void> _sendViaSms(String message, {String? phoneNumber}) async {
    final encoded = _encodeForQuery(message);

    Uri smsUri;
    if (phoneNumber != null && phoneNumber.isNotEmpty) {
      // Format phone number (remove spaces, dashes, etc.)
      final cleanPhone = phoneNumber.replaceAll(RegExp(r'[\s\-\(\)]'), '');
      // Remove leading + if present
      final formattedPhone =
          cleanPhone.startsWith('+') ? cleanPhone.substring(1) : cleanPhone;
      // SMS URI format: sms:PHONE?body=MESSAGE
      smsUri = Uri.parse('sms:$formattedPhone?body=$encoded');
    } else {
      // Open SMS app without specific contact
      smsUri = Uri.parse('sms:?body=$encoded');
    }

    if (await canLaunchUrl(smsUri)) {
      await launchUrl(smsUri, mode: LaunchMode.externalApplication);
      return;
    }
    throw 'SMS not available';
  }

  Future<void> _sendViaEmail(
    String message, {
    String? emailAddress,
    String? contactName,
  }) async {
    final subject = _encodeForQuery('Message from App');
    final text = contactName == null ? message : 'To $contactName:\n$message';
    final body = _encodeForQuery(text);

    Uri mailUri;
    if (emailAddress != null && emailAddress.isNotEmpty) {
      // Email with specific recipient
      mailUri = Uri.parse('mailto:$emailAddress?subject=$subject&body=$body');
    } else {
      // Open email app without specific recipient
      mailUri = Uri.parse('mailto:?subject=$subject&body=$body');
    }

    if (await canLaunchUrl(mailUri)) {
      await launchUrl(mailUri, mode: LaunchMode.externalApplication);
      return;
    }
    throw 'Email not available';
  }

  Future<void> _copyToClipboard(String message) async {
    await Clipboard.setData(ClipboardData(text: message));
  }

  Future<void> _shareGeneric(String message) async {
    await Share.share(message, subject: 'Shared via App');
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

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  /// Pick an attachment (image or PDF) using the native file picker.
  Future<void> _pickAttachment() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
        withData: false,
      );

      if (result != null && result.files.isNotEmpty) {
        final xFiles = result.xFiles;
        if (xFiles.isNotEmpty) {
          setState(() {
            _attachedFile = xFiles.first;
          });
        } else {
          final file = result.files.first;
          if (file.path != null) {
            setState(() {
              _attachedFile = XFile(file.path!);
            });
          }
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Attached file: ${_attachedFile?.name ?? 'file'}'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to pick file: $e'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _clearAttachment() {
    setState(() {
      _attachedFile = null;
    });
  }

  Widget _buildModernPlatformButton(SharePlatform p) {
    final isSelected = _selected[p] ?? false;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isSelected ? _platformColor(p) : Colors.grey.shade200,
          width: isSelected ? 2 : 1,
        ),
        color: isSelected
            ? _platformColor(p).withOpacity(0.1)
            : Colors.grey.shade50,
        boxShadow: isSelected
            ? [
                BoxShadow(
                  color: _platformColor(p).withOpacity(0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () async {
            final val = _inputController.text.trim();
            if (val.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('Please enter something to send'),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              );
              return;
            }

            // Special handling for WhatsApp - show all contacts
            if (p == SharePlatform.whatsapp) {
              // Load phone contacts first
              await _loadPhoneContacts();
              // Show all WhatsApp contacts in a list
              final selectedContacts = await _showWhatsAppContactList(val);
              if (selectedContacts == null || selectedContacts.isEmpty) {
                return; // User cancelled
              }

              setState(() => _isProcessing = true);
              final List<MessageRecipient> recipients = [];

              // Show sending progress dialog
              showDialog(
                context: context,
                barrierDismissible: false,
                builder: (context) => _SendingProgressDialog(
                  message: val,
                  totalContacts: selectedContacts.length,
                ),
              );

              int successCount = 0;
              int currentIndex = 0;

              for (final contact in selectedContacts) {
                currentIndex++;
                try {
                  // Update progress
                  if (mounted) {
                    Navigator.of(context).pop(); // Close old dialog
                    showDialog(
                      context: context,
                      barrierDismissible: false,
                      builder: (context) => _SendingProgressDialog(
                        message: val,
                        totalContacts: selectedContacts.length,
                        currentContact: contact.name,
                        currentIndex: currentIndex,
                      ),
                    );
                  }

                  await _sendViaWhatsApp(val, phoneNumber: contact.value);
                  recipients.add(MessageRecipient(
                    name: contact.name,
                    contactValue: contact.value,
                    platform: SharePlatform.whatsapp,
                  ));
                  successCount++;
                  // Longer delay to allow WhatsApp to process
                  await Future.delayed(const Duration(milliseconds: 800));
                } catch (e) {
                  // Show error but continue
                  if (mounted) {
                    Navigator.of(context).pop(); // Close progress dialog
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Failed to send to ${contact.name}: $e'),
                        behavior: SnackBarBehavior.floating,
                        duration: const Duration(seconds: 3),
                        backgroundColor: Colors.orange,
                      ),
                    );
                    // Re-show progress dialog if not last contact
                    if (currentIndex < selectedContacts.length && mounted) {
                      showDialog(
                        context: context,
                        barrierDismissible: false,
                        builder: (context) => _SendingProgressDialog(
                          message: val,
                          totalContacts: selectedContacts.length,
                          currentIndex: currentIndex,
                        ),
                      );
                    }
                  }
                }
              }

              // Close progress dialog
              if (mounted) {
                Navigator.of(context).pop();
              }

              // Show helpful message after opening WhatsApp
              if (successCount > 0 && mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'WhatsApp opened for $successCount contact${successCount > 1 ? 's' : ''}. Tap send in WhatsApp to complete.',
                      style: const TextStyle(fontSize: 13),
                    ),
                    behavior: SnackBarBehavior.floating,
                    duration: const Duration(seconds: 4),
                    backgroundColor: const Color(0xFF25D366),
                    action: SnackBarAction(
                      label: 'OK',
                      textColor: Colors.white,
                      onPressed: () {},
                    ),
                  ),
                );
              }

              if (!mounted) return;
              setState(() {
                _isProcessing = false;
                _inputController.clear();
              });

              if (recipients.isNotEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                        'Message sent to ${recipients.length} contact${recipients.length > 1 ? 's' : ''}'),
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    backgroundColor: Colors.green,
                    duration: const Duration(seconds: 2),
                  ),
                );

                // Save sent message to history
                setState(() {
                  _allSentMessages.add(SentMessage(
                    message: val,
                    timestamp: DateTime.now(),
                    recipients: recipients,
                  ));
                });
              }
              return;
            }

            // For other platforms, use the normal flow
            setState(() => _isProcessing = true);
            try {
              final recipient = await _sendToPlatform(
                p,
                val,
                usePickerForContacts: true,
              );
              if (!mounted) return;

              if (recipient != null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Sent using ${_platformLabel(p)}'),
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    backgroundColor: _platformColor(p),
                    duration: const Duration(seconds: 2),
                  ),
                );

                _inputController.clear();

                // Save sent message to history
                setState(() {
                  _allSentMessages.add(SentMessage(
                    message: val,
                    timestamp: DateTime.now(),
                    recipients: [recipient],
                  ));
                });
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Sent using ${_platformLabel(p)}'),
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    backgroundColor: _platformColor(p),
                  ),
                );
                _inputController.clear();
              }
            } catch (e) {
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Failed to send to ${_platformLabel(p)}: $e'),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  backgroundColor: Colors.red,
                ),
              );
            } finally {
              if (mounted) setState(() => _isProcessing = false);
            }
          },
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _platformColor(p).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    _platformIcon(p),
                    color: _platformColor(p),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _platformLabel(p),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color:
                              isSelected ? _platformColor(p) : Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Tap to send individually',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                Checkbox(
                  value: isSelected,
                  onChanged: (v) => setState(() => _selected[p] = v ?? false),
                  activeColor: _platformColor(p),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
                  color: Colors.grey.shade400,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPlatformButton(SharePlatform p, {bool showToggle = true}) {
    return _buildModernPlatformButton(p);
  }

  /// Build "All Sent Messages" button to show all sent messages
  Widget _buildAllSentMessagesButton() {
    final totalMessages = _allSentMessages.length;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.purple.shade300,
          width: 2,
        ),
        color: Colors.purple.shade50,
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withOpacity(0.2),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            if (_allSentMessages.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('No messages sent yet'),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  backgroundColor: Colors.orange,
                ),
              );
              return;
            }

            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => AllSentMessagesScreen(
                  sentMessages: List.from(_allSentMessages),
                ),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.purple.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.history,
                    color: Colors.purple,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'All Sent Messages',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.purple,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        totalMessages > 0
                            ? 'View all $totalMessages sent message${totalMessages > 1 ? 's' : ''}'
                            : 'No messages sent yet',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
                  color: Colors.grey.shade400,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Build "All Contacts" button to show all sent messages
  Widget _buildAllContactsButton() {
    final totalContacts = _allSentMessages.fold<int>(
      0,
      (sum, msg) => sum + msg.recipients.length,
    );
    final totalAvailableContacts =
        _whatsappContacts.length + _instagramContacts.length;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.blue.shade300,
          width: 2,
        ),
        color: Colors.blue.shade50,
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withOpacity(0.2),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () async {
            // Load phone contacts first before opening All Contacts screen
            await _loadPhoneContacts();

            final updatedMessages =
                await Navigator.of(context).push<List<SentMessage>>(
              MaterialPageRoute(
                builder: (context) => AllContactsScreen(
                  sentMessages: List.from(_allSentMessages),
                  whatsappContacts: _whatsappContacts,
                  instagramContacts: _instagramContacts,
                ),
              ),
            );

            // Update the sent messages list if any new messages were added
            if (updatedMessages != null && mounted) {
              setState(() {
                _allSentMessages.clear();
                _allSentMessages.addAll(updatedMessages);
              });
            }
          },
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.contacts,
                    color: Colors.blue,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'All Contacts',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        totalContacts > 0
                            ? 'View $totalContacts sent contact${totalContacts > 1 ? 's' : ''} from ${_allSentMessages.length} message${_allSentMessages.length > 1 ? 's' : ''}'
                            : 'View all $totalAvailableContacts available contacts',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
                  color: Colors.grey.shade400,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<Map<String, dynamic>> _loadHomeProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString('profile_name') ?? '';
    final imagePath = prefs.getString('profile_image_path');
    File? image;
    if (imagePath != null && File(imagePath).existsSync()) {
      image = File(imagePath);
    }
    return {'name': name, 'image': image};
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.black,
                Colors.grey.shade800,
              ],
            ),
          ),
        ),
        title: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 12),
              const Text(
                'Message Hub',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 28, // Reduced slightly for better fit
                  letterSpacing: 1.0,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: IconButton(
              onPressed: () =>
                  _showBackendSettingsDialog(), // Assuming _showBackendSettingsDialog is defined
              icon: const Icon(Icons.settings, color: Colors.white),
              tooltip: 'Backend Settings',
            ),
          ),
          Container(
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: IconButton(
              onPressed: () => _logout(context),
              icon: const Icon(Icons.logout, color: Colors.white),
              tooltip: 'Logout',
            ),
          ),
        ],
      ),
      drawer: _buildDrawer(context),
      body: SafeArea(
        child: Column(
          children: [
            // Header Section with Gradient
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24.0),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.black,
                    Colors.grey.shade900,
                  ],
                ),
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(30),
                  bottomRight: Radius.circular(30),
                ),
              ),
              child: FutureBuilder<Map<String, dynamic>>(
                future: _loadHomeProfile(),
                builder: (context, snapshot) {
                  final profileName = snapshot.data?['name'] ?? '';
                  final profileImage = snapshot.data?['image'] as File?;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 24,
                            backgroundColor: Colors.white.withOpacity(0.2),
                            backgroundImage: profileImage != null
                                ? FileImage(profileImage)
                                : null,
                            child: profileImage == null
                                ? const Icon(
                                    Icons.person,
                                    color: Colors.white,
                                    size: 24,
                                  )
                                : null,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Welcome Back!',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  profileName.isNotEmpty
                                      ? profileName
                                      : 'Guest User',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w300,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),

            // Main Content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Message Input Card
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.edit_note_rounded,
                                  color: Colors.black,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: 12),
                              const Text(
                                'Compose Message',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          TextField(
                            controller: _inputController,
                            maxLines: 4,
                            decoration: InputDecoration(
                              hintText: 'Type your message here...',
                              filled: true,
                              fillColor: Colors.grey.shade50,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide.none,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide(
                                  color: Colors.grey.shade200,
                                  width: 1,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: const BorderSide(
                                  color: Colors.black,
                                  width: 2,
                                ),
                              ),
                              contentPadding: const EdgeInsets.all(16),
                            ),
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => _onSendPressed(),
                          ),
                          const SizedBox(height: 16),
                          // Attachment row (image/PDF)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: _attachedFile == null
                                    ? Text(
                                        'No attachment selected',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey.shade600,
                                        ),
                                      )
                                    : Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 8,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.grey.shade100,
                                          borderRadius:
                                              BorderRadius.circular(999),
                                          border: Border.all(
                                            color: Colors.grey.shade300,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              _attachedFile!.path
                                                      .toLowerCase()
                                                      .endsWith('.pdf')
                                                  ? Icons.picture_as_pdf
                                                  : Icons.image,
                                              size: 18,
                                              color: Colors.black,
                                            ),
                                            const SizedBox(width: 6),
                                            Flexible(
                                              child: Text(
                                                _attachedFile!.name,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            InkWell(
                                              onTap: _isProcessing
                                                  ? null
                                                  : _clearAttachment,
                                              child: const Padding(
                                                padding: EdgeInsets.all(2.0),
                                                child: Icon(
                                                  Icons.close,
                                                  size: 16,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                              ),
                              const SizedBox(width: 8),
                              OutlinedButton.icon(
                                onPressed: _isProcessing
                                    ? null
                                    : () => _pickAttachment(),
                                icon: const Icon(
                                  Icons.attach_file,
                                  size: 18,
                                ),
                                label: const Text(
                                  'Attach',
                                  style: TextStyle(fontSize: 13),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            height: 56,
                            child: ElevatedButton.icon(
                              onPressed: _isProcessing ? null : _onSendPressed,
                              icon: _isProcessing
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.send_rounded, size: 22),
                              label: Text(
                                _isProcessing
                                    ? 'Sending...'
                                    : 'Send to Selected Platforms',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor:
                                    Theme.of(context).colorScheme.primary,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                elevation: 4,
                                shadowColor: Theme.of(context)
                                    .colorScheme
                                    .primary
                                    .withOpacity(0.4),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Platform Selection Section
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      Theme.of(context).colorScheme.primary,
                                      Theme.of(context)
                                          .colorScheme
                                          .primary
                                          .withOpacity(0.7),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.share_rounded,
                                  color: Colors.white,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: 12),
                              const Expanded(
                                child: Text(
                                  'Share Platforms',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Padding(
                            padding: const EdgeInsets.only(left: 52),
                            child: Text(
                              'Select platforms or send individually',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          ...SharePlatform.values
                              .map((p) => _buildModernPlatformButton(p)),
                          const SizedBox(height: 12),
                          // All Contacts button
                          _buildAllContactsButton(),
                          const SizedBox(height: 12),
                          // All Sent Messages button
                          _buildAllSentMessagesButton(),
                        ],
                      ),
                    ),

                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<String> _getProfileName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('profile_name') ?? '';
  }

  Future<File?> _getProfileImage() async {
    final prefs = await SharedPreferences.getInstance();
    final imagePath = prefs.getString('profile_image_path');
    if (imagePath != null && File(imagePath).existsSync()) {
      return File(imagePath);
    }
    return null;
  }

  Drawer _buildDrawer(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    return Drawer(
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Theme.of(context).colorScheme.primary.withOpacity(0.1),
              Colors.white,
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Enhanced Header
              FutureBuilder<Map<String, dynamic>>(
                future: _loadDrawerProfile(),
                builder: (context, snapshot) {
                  final profileName = snapshot.data?['name'] ?? '';
                  final profileImage = snapshot.data?['image'] as File?;

                  return Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Theme.of(context).colorScheme.primary,
                          Theme.of(context)
                              .colorScheme
                              .primary
                              .withOpacity(0.7),
                        ],
                      ),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 28,
                              backgroundColor: Colors.white.withOpacity(0.2),
                              backgroundImage: profileImage != null
                                  ? FileImage(profileImage)
                                  : null,
                              child: profileImage == null
                                  ? const Icon(
                                      Icons.person,
                                      color: Colors.white,
                                      size: 32,
                                    )
                                  : null,
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Welcome!',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    profileName.isNotEmpty
                                        ? profileName
                                        : (user?.phoneNumber ?? 'Guest User'),
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.9),
                                      fontSize: 14,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  children: [
                    _buildDrawerTile(
                      context,
                      icon: Icons.person_outline,
                      title: 'Profile',
                      subtitle: 'Edit your profile details',
                      color: Colors.blue,
                      onTap: () async {
                        Navigator.pop(context);
                        await Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const ProfilePage()),
                        );
                        // Refresh drawer after returning
                        if (mounted) {
                          setState(() {});
                        }
                      },
                    ),
                    _buildDrawerTile(
                      context,
                      icon: Icons.chat_outlined,
                      title: 'WhatsApp Web',
                      subtitle: 'Dumb WhatsApp — chat in-app',
                      color: const Color(0xFF25D366),
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const WhatsAppWebViewScreen(),
                          ),
                        );
                      },
                    ),
                    _buildDrawerTile(
                      context,
                      icon: Icons.contact_mail_outlined,
                      title: 'Contact Us',
                      subtitle: 'Get help or send feedback',
                      color: Colors.green,
                      onTap: () => _openPage(context, const ContactUsPage()),
                    ),
                    _buildDrawerTile(
                      context,
                      icon: Icons.list_alt_outlined,
                      title: 'Requirements',
                      subtitle: 'View and manage requirements',
                      color: Colors.orange,
                      onTap: () => _openPage(context, const RequirementsPage()),
                    ),
                    _buildDrawerTile(
                      context,
                      icon: Icons.new_releases_outlined,
                      title: 'New Unique Things',
                      subtitle: 'Latest unique features',
                      color: Colors.purple,
                      onTap: () => _openPage(context, const NewFeaturesPage()),
                    ),
                    _buildDrawerTile(
                      context,
                      icon: Icons.system_update_alt,
                      title: 'Updates',
                      subtitle: 'App updates & changelog',
                      color: Colors.teal,
                      onTap: () => _openPage(context, const UpdatePage()),
                    ),
                  ],
                ),
              ),
              // Logout Button
              Container(
                margin: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.red.withOpacity(0.2),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    _logout(context);
                  },
                  icon: const Icon(Icons.exit_to_app),
                  label: const Text('Logout'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.shade600,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDrawerTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    String? subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),
        subtitle: subtitle != null
            ? Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              )
            : null,
        trailing: Icon(
          Icons.chevron_right,
          color: color,
        ),
        onTap: () {
          Navigator.pop(context);
          onTap();
        },
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  Future<Map<String, dynamic>> _loadDrawerProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString('profile_name') ?? '';
    final imagePath = prefs.getString('profile_image_path');
    File? image;
    if (imagePath != null && File(imagePath).existsSync()) {
      image = File(imagePath);
    }
    return {'name': name, 'image': image};
  }

  void _openPage(BuildContext context, Widget page) {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => page))
        .then((_) {
      // Refresh drawer when returning from profile page
      if (mounted) {
        setState(() {});
      }
    });
  }
}

/// Screen to show all sent messages and contacts
class AllContactsScreen extends StatefulWidget {
  final List<SentMessage> sentMessages;
  final List<_Contact> whatsappContacts;
  final List<_Contact> instagramContacts;

  const AllContactsScreen({
    super.key,
    required this.sentMessages,
    required this.whatsappContacts,
    required this.instagramContacts,
  });

  @override
  State<AllContactsScreen> createState() => _AllContactsScreenState();
}

class _AllContactsScreenState extends State<AllContactsScreen> {
  late List<SentMessage> _sentMessages;

  @override
  void initState() {
    super.initState();
    _sentMessages = List.from(widget.sentMessages);
  }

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

  Future<void> _sendMessageToContact(MessageRecipient contact) async {
    final messageController = TextEditingController();

    final result = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _platformColor(contact.platform).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  _platformIcon(contact.platform),
                  color: _platformColor(contact.platform),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Send to ${contact.name}',
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      contact.contactValue,
                      style:
                          TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    ),
                  ],
                ),
              ),
            ],
          ),
          content: TextField(
            controller: messageController,
            maxLines: 4,
            decoration: InputDecoration(
              hintText: 'Type your message...',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              filled: true,
              fillColor: Colors.grey.shade50,
            ),
            autofocus: true,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final message = messageController.text.trim();
                if (message.isNotEmpty) {
                  Navigator.of(context).pop(message);
                }
              },
              style: FilledButton.styleFrom(
                backgroundColor: _platformColor(contact.platform),
              ),
              child: const Text('Send'),
            ),
          ],
        );
      },
    );

    if (result == null || result.isEmpty) return;

    // Send the message
    try {
      if (contact.platform == SharePlatform.whatsapp) {
        await _sendViaWhatsApp(result, phoneNumber: contact.contactValue);
      } else if (contact.platform == SharePlatform.instagram) {
        await _sendViaInstagram(result, contactName: contact.name);
      } else {
        return;
      }

      // Add to sent messages
      setState(() {
        _sentMessages.add(SentMessage(
          message: result,
          timestamp: DateTime.now(),
          recipients: [contact],
        ));
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Message sent to ${contact.name}'),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to send: $e'),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Format phone number for WhatsApp (international format without +)
  String _formatPhoneForWhatsApp(String phone) {
    // Remove all non-digit characters
    String cleaned = phone.replaceAll(RegExp(r'[^\d]'), '');

    // If it starts with 0, remove it (local format)
    if (cleaned.startsWith('0')) {
      cleaned = cleaned.substring(1);
    }

    // WhatsApp requires international format without + sign
    return cleaned;
  }

  Future<void> _sendViaWhatsApp(String message, {String? phoneNumber}) async {
    final encoded = Uri.encodeComponent(message);

    Uri native;
    Uri waMe;

    if (phoneNumber != null && phoneNumber.isNotEmpty) {
      // Format phone number for WhatsApp (international format without +)
      final formattedPhone = _formatPhoneForWhatsApp(phoneNumber);

      // WhatsApp native URI format (Android): whatsapp://send?phone=COUNTRYCODE&text=MESSAGE
      // This format ensures the message appears directly in the chat
      native = Uri.parse('whatsapp://send?phone=$formattedPhone&text=$encoded');

      // WhatsApp web/fallback format: https://wa.me/PHONE?text=MESSAGE
      // This also ensures messages appear in WhatsApp chats
      waMe = Uri.parse('https://wa.me/$formattedPhone?text=$encoded');
    } else {
      // Open WhatsApp without specific contact
      native = Uri.parse('whatsapp://send?text=$encoded');
      waMe = Uri.parse('https://wa.me/?text=$encoded');
    }

    // Try native WhatsApp first (Android), then web fallback
    // Note: canLaunchUrl can be unreliable, so we try to launch directly
    final preferred = Platform.isAndroid ? [native, waMe] : [waMe, native];

    bool launched = false;
    String? lastError;

    // Try to launch directly first (more reliable than canLaunchUrl)
    for (final uri in preferred) {
      try {
        await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
        launched = true;

        // Small delay to ensure WhatsApp opens and message is pre-filled
        await Future.delayed(const Duration(milliseconds: 500));
        return;
      } catch (e) {
        lastError = e.toString();
        // Continue to next URI if this one fails
        continue;
      }
    }

    // If direct launch failed, try with canLaunchUrl check as fallback
    if (!launched) {
      for (final uri in preferred) {
        try {
          if (await canLaunchUrl(uri)) {
            await launchUrl(
              uri,
              mode: LaunchMode.externalApplication,
            );
            launched = true;
            await Future.delayed(const Duration(milliseconds: 500));
            return;
          }
        } catch (e) {
          continue;
        }
      }
    }

    if (!launched) {
      throw 'WhatsApp may not be installed. Please install WhatsApp from Play Store or try again.';
    }
  }

  Future<void> _sendViaInstagram(String message, {String? contactName}) async {
    try {
      final text = contactName == null ? message : 'To $contactName:\n$message';
      await Share.share(text, subject: 'Shared via App');
    } catch (e) {
      throw 'Share sheet failed';
    }
  }

  @override
  Widget build(BuildContext context) {
    // Collect all unique contacts from all messages
    final Map<String, MessageRecipient> sentContactsMap = {};
    for (final msg in _sentMessages) {
      for (final recipient in msg.recipients) {
        // Use contactValue as key to avoid duplicates
        final key = '${recipient.contactValue}_${recipient.platform}';
        if (!sentContactsMap.containsKey(key)) {
          sentContactsMap[key] = recipient;
        }
      }
    }
    final sentContacts = sentContactsMap.values.toList();

    // Create list of all available contacts (WhatsApp + Instagram)
    final List<MessageRecipient> allAvailableContacts = [];
    for (final contact in widget.whatsappContacts) {
      allAvailableContacts.add(MessageRecipient(
        name: contact.name,
        contactValue: contact.value,
        platform: SharePlatform.whatsapp,
      ));
    }
    for (final contact in widget.instagramContacts) {
      allAvailableContacts.add(MessageRecipient(
        name: contact.name,
        contactValue: contact.value,
        platform: SharePlatform.instagram,
      ));
    }

    final totalSentContacts = sentContacts.length;
    final totalAvailableContacts = allAvailableContacts.length;

    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) {
        if (!didPop) {
          // Return updated messages list when screen is closed
          Navigator.of(context).pop(_sentMessages);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('All Contacts'),
          elevation: 0,
        ),
        body: Column(
          children: [
            // Summary header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20.0),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Theme.of(context).colorScheme.primary,
                    Theme.of(context).colorScheme.primary.withOpacity(0.7),
                  ],
                ),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.people,
                        color: Colors.white,
                        size: 32,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        '$totalAvailableContacts',
                        style: const TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Total Available Contacts',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.white.withOpacity(0.9),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    totalSentContacts > 0
                        ? '$totalSentContacts sent • ${_sentMessages.length} message${_sentMessages.length > 1 ? 's' : ''}'
                        : 'No messages sent yet',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withOpacity(0.8),
                    ),
                  ),
                ],
              ),
            ),
            // Tab bar for Contacts and Messages
            DefaultTabController(
              length: 3,
              child: Expanded(
                child: Column(
                  children: [
                    TabBar(
                      labelColor: Theme.of(context).colorScheme.primary,
                      unselectedLabelColor: Colors.grey,
                      indicatorColor: Theme.of(context).colorScheme.primary,
                      tabs: const [
                        Tab(
                          icon: Icon(Icons.contacts),
                          text: 'All Contacts',
                        ),
                        Tab(
                          icon: Icon(Icons.send),
                          text: 'Sent Contacts',
                        ),
                        Tab(
                          icon: Icon(Icons.message),
                          text: 'Messages',
                        ),
                      ],
                    ),
                    Expanded(
                      child: TabBarView(
                        children: [
                          // All Contacts Tab - Shows all available contacts
                          ListView.builder(
                            padding: const EdgeInsets.all(16.0),
                            itemCount: allAvailableContacts.length,
                            itemBuilder: (context, index) {
                              final contact = allAvailableContacts[index];
                              // Check if this contact has received a message
                              final hasReceivedMessage = sentContacts.any(
                                  (sc) =>
                                      sc.contactValue == contact.contactValue &&
                                      sc.platform == contact.platform);
                              return Card(
                                margin: const EdgeInsets.only(bottom: 12),
                                elevation: 2,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: () => _sendMessageToContact(contact),
                                  child: ListTile(
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 8,
                                    ),
                                    leading: Container(
                                      width: 50,
                                      height: 50,
                                      decoration: BoxDecoration(
                                        color: _platformColor(contact.platform)
                                            .withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(25),
                                      ),
                                      child: Icon(
                                        _platformIcon(contact.platform),
                                        color: _platformColor(contact.platform),
                                        size: 24,
                                      ),
                                    ),
                                    title: Text(
                                      contact.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                    subtitle: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const SizedBox(height: 4),
                                        Text(
                                          contact.contactValue,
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
                                            color:
                                                _platformColor(contact.platform)
                                                    .withOpacity(0.1),
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          child: Text(
                                            _platformLabel(contact.platform),
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w500,
                                              color: _platformColor(
                                                  contact.platform),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.send,
                                          color:
                                              _platformColor(contact.platform),
                                          size: 20,
                                        ),
                                        const SizedBox(width: 8),
                                        hasReceivedMessage
                                            ? Icon(
                                                Icons.check_circle,
                                                color: Colors.green.shade600,
                                                size: 24,
                                              )
                                            : Icon(
                                                Icons.radio_button_unchecked,
                                                color: Colors.grey.shade400,
                                                size: 24,
                                              ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                          // Sent Contacts Tab - Shows contacts with all their sent message details
                          sentContacts.isEmpty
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
                                        'No contacts sent to yet',
                                        style: TextStyle(
                                          fontSize: 16,
                                          color: Colors.grey.shade600,
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              : ListView.builder(
                                  padding: const EdgeInsets.all(16.0),
                                  itemCount: sentContacts.length,
                                  itemBuilder: (context, index) {
                                    final contact = sentContacts[index];

                                    // Find all messages sent to this contact
                                    final messagesToContact =
                                        _sentMessages.where((msg) {
                                      return msg.recipients.any((r) =>
                                          r.contactValue ==
                                              contact.contactValue &&
                                          r.platform == contact.platform);
                                    }).toList();

                                    // Sort by timestamp (newest first)
                                    messagesToContact.sort((a, b) =>
                                        b.timestamp.compareTo(a.timestamp));

                                    return Card(
                                      margin: const EdgeInsets.only(bottom: 16),
                                      elevation: 3,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      child: ExpansionTile(
                                        leading: Container(
                                          width: 50,
                                          height: 50,
                                          decoration: BoxDecoration(
                                            color:
                                                _platformColor(contact.platform)
                                                    .withOpacity(0.1),
                                            borderRadius:
                                                BorderRadius.circular(25),
                                          ),
                                          child: Icon(
                                            _platformIcon(contact.platform),
                                            color: _platformColor(
                                                contact.platform),
                                            size: 24,
                                          ),
                                        ),
                                        title: Text(
                                          contact.name,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                          ),
                                        ),
                                        subtitle: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const SizedBox(height: 4),
                                            Text(
                                              contact.contactValue,
                                              style: TextStyle(
                                                fontSize: 14,
                                                color: Colors.grey.shade700,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Row(
                                              children: [
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 8,
                                                    vertical: 4,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: _platformColor(
                                                            contact.platform)
                                                        .withOpacity(0.1),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            12),
                                                  ),
                                                  child: Text(
                                                    _platformLabel(
                                                        contact.platform),
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                      color: _platformColor(
                                                          contact.platform),
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Icon(
                                                  Icons.message,
                                                  size: 14,
                                                  color: Colors.grey.shade600,
                                                ),
                                                const SizedBox(width: 4),
                                                Text(
                                                  '${messagesToContact.length} message${messagesToContact.length > 1 ? 's' : ''}',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color: Colors.grey.shade600,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                        trailing: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.send,
                                              color: _platformColor(
                                                  contact.platform),
                                              size: 20,
                                            ),
                                            const SizedBox(width: 8),
                                            Icon(
                                              Icons.check_circle,
                                              color: Colors.green.shade600,
                                              size: 24,
                                            ),
                                          ],
                                        ),
                                        children: [
                                          // Show messages or empty state
                                          if (messagesToContact.isEmpty)
                                            Padding(
                                              padding:
                                                  const EdgeInsets.all(24.0),
                                              child: Center(
                                                child: Column(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Icon(
                                                      Icons.message_outlined,
                                                      size: 48,
                                                      color:
                                                          Colors.grey.shade400,
                                                    ),
                                                    const SizedBox(height: 12),
                                                    Text(
                                                      'No messages sent yet',
                                                      style: TextStyle(
                                                        fontSize: 14,
                                                        color: Colors
                                                            .grey.shade600,
                                                        fontWeight:
                                                            FontWeight.w500,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Text(
                                                      'Send a message to see it here',
                                                      style: TextStyle(
                                                        fontSize: 12,
                                                        color: Colors
                                                            .grey.shade500,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            )
                                          else
                                            Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                // Header for messages section
                                                Padding(
                                                  padding:
                                                      const EdgeInsets.fromLTRB(
                                                          16, 16, 16, 8),
                                                  child: Row(
                                                    children: [
                                                      Icon(
                                                        Icons.history,
                                                        size: 18,
                                                        color: Colors
                                                            .grey.shade700,
                                                      ),
                                                      const SizedBox(width: 8),
                                                      Text(
                                                        'Sent Messages (${messagesToContact.length})',
                                                        style: TextStyle(
                                                          fontSize: 14,
                                                          fontWeight:
                                                              FontWeight.bold,
                                                          color: Colors
                                                              .grey.shade700,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                // Show all messages sent to this contact
                                                ...messagesToContact.map((msg) {
                                                  return Container(
                                                    margin: const EdgeInsets
                                                        .symmetric(
                                                      horizontal: 16,
                                                      vertical: 6,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: Colors.white,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              12),
                                                      border: Border.all(
                                                        color: _platformColor(
                                                                contact
                                                                    .platform)
                                                            .withOpacity(0.3),
                                                        width: 1.5,
                                                      ),
                                                      boxShadow: [
                                                        BoxShadow(
                                                          color: Colors.black
                                                              .withOpacity(
                                                                  0.05),
                                                          blurRadius: 4,
                                                          offset: const Offset(
                                                              0, 2),
                                                        ),
                                                      ],
                                                    ),
                                                    child: Padding(
                                                      padding:
                                                          const EdgeInsets.all(
                                                              14),
                                                      child: Column(
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .start,
                                                        children: [
                                                          // Message content with better styling
                                                          Row(
                                                            crossAxisAlignment:
                                                                CrossAxisAlignment
                                                                    .start,
                                                            children: [
                                                              Container(
                                                                padding:
                                                                    const EdgeInsets
                                                                        .all(8),
                                                                decoration:
                                                                    BoxDecoration(
                                                                  color: _platformColor(
                                                                          contact
                                                                              .platform)
                                                                      .withOpacity(
                                                                          0.1),
                                                                  borderRadius:
                                                                      BorderRadius
                                                                          .circular(
                                                                              8),
                                                                ),
                                                                child: Icon(
                                                                  Icons
                                                                      .message_rounded,
                                                                  size: 20,
                                                                  color: _platformColor(
                                                                      contact
                                                                          .platform),
                                                                ),
                                                              ),
                                                              const SizedBox(
                                                                  width: 12),
                                                              Expanded(
                                                                child: Column(
                                                                  crossAxisAlignment:
                                                                      CrossAxisAlignment
                                                                          .start,
                                                                  children: [
                                                                    Text(
                                                                      msg.message,
                                                                      style:
                                                                          const TextStyle(
                                                                        fontSize:
                                                                            15,
                                                                        fontWeight:
                                                                            FontWeight.w500,
                                                                        height:
                                                                            1.4,
                                                                      ),
                                                                    ),
                                                                    const SizedBox(
                                                                        height:
                                                                            10),
                                                                    // Timestamp and platform in a row
                                                                    Row(
                                                                      children: [
                                                                        Icon(
                                                                          Icons
                                                                              .access_time,
                                                                          size:
                                                                              14,
                                                                          color: Colors
                                                                              .grey
                                                                              .shade600,
                                                                        ),
                                                                        const SizedBox(
                                                                            width:
                                                                                4),
                                                                        Text(
                                                                          _formatTimestamp(
                                                                              msg.timestamp),
                                                                          style:
                                                                              TextStyle(
                                                                            fontSize:
                                                                                12,
                                                                            color:
                                                                                Colors.grey.shade600,
                                                                          ),
                                                                        ),
                                                                        const SizedBox(
                                                                            width:
                                                                                12),
                                                                        Container(
                                                                          padding:
                                                                              const EdgeInsets.symmetric(
                                                                            horizontal:
                                                                                8,
                                                                            vertical:
                                                                                4,
                                                                          ),
                                                                          decoration:
                                                                              BoxDecoration(
                                                                            color:
                                                                                _platformColor(contact.platform).withOpacity(0.15),
                                                                            borderRadius:
                                                                                BorderRadius.circular(8),
                                                                          ),
                                                                          child:
                                                                              Row(
                                                                            mainAxisSize:
                                                                                MainAxisSize.min,
                                                                            children: [
                                                                              Icon(
                                                                                _platformIcon(contact.platform),
                                                                                size: 14,
                                                                                color: _platformColor(contact.platform),
                                                                              ),
                                                                              const SizedBox(width: 4),
                                                                              Text(
                                                                                _platformLabel(contact.platform),
                                                                                style: TextStyle(
                                                                                  fontSize: 11,
                                                                                  fontWeight: FontWeight.w600,
                                                                                  color: _platformColor(contact.platform),
                                                                                ),
                                                                              ),
                                                                            ],
                                                                          ),
                                                                        ),
                                                                      ],
                                                                    ),
                                                                  ],
                                                                ),
                                                              ),
                                                            ],
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  );
                                                }).toList(),
                                              ],
                                            ),
                                          // Send new message button
                                          Padding(
                                            padding: const EdgeInsets.all(16.0),
                                            child: SizedBox(
                                              width: double.infinity,
                                              child: ElevatedButton.icon(
                                                onPressed: () =>
                                                    _sendMessageToContact(
                                                        contact),
                                                icon: const Icon(Icons.send,
                                                    size: 18),
                                                label: const Text(
                                                    'Send New Message'),
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor:
                                                      _platformColor(
                                                          contact.platform),
                                                  foregroundColor: Colors.white,
                                                  padding: const EdgeInsets
                                                      .symmetric(vertical: 12),
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            12),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                          // Messages Tab
                          ListView.builder(
                            padding: const EdgeInsets.all(16.0),
                            itemCount: _sentMessages.length,
                            itemBuilder: (context, index) {
                              final sentMessage = _sentMessages[
                                  _sentMessages.length -
                                      1 -
                                      index]; // Show newest first
                              return Card(
                                margin: const EdgeInsets.only(bottom: 16),
                                elevation: 3,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(16),
                                  onTap: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (context) => ContactListScreen(
                                          sentMessage: sentMessage,
                                        ),
                                      ),
                                    );
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.all(16.0),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        // Message preview
                                        Row(
                                          children: [
                                            Icon(
                                              Icons.message,
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .primary,
                                              size: 20,
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                sentMessage.message,
                                                style: const TextStyle(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 12),
                                        // Recipients count and timestamp
                                        Row(
                                          children: [
                                            Icon(
                                              Icons.people,
                                              size: 16,
                                              color: Colors.grey.shade600,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              '${sentMessage.recipients.length} contact${sentMessage.recipients.length > 1 ? 's' : ''}',
                                              style: TextStyle(
                                                fontSize: 14,
                                                color: Colors.grey.shade700,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                            const Spacer(),
                                            Text(
                                              _formatTimestamp(
                                                  sentMessage.timestamp),
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: Colors.grey.shade600,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 12),
                                        // Platform badges
                                        Wrap(
                                          spacing: 8,
                                          runSpacing: 8,
                                          children: sentMessage.recipients
                                              .map((r) => r.platform)
                                              .toSet()
                                              .map((platform) {
                                            return Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 10,
                                                vertical: 6,
                                              ),
                                              decoration: BoxDecoration(
                                                color: _platformColor(platform)
                                                    .withOpacity(0.1),
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                                border: Border.all(
                                                  color:
                                                      _platformColor(platform)
                                                          .withOpacity(0.3),
                                                  width: 1,
                                                ),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                    _platformIcon(platform),
                                                    size: 16,
                                                    color: _platformColor(
                                                        platform),
                                                  ),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    _platformLabel(platform),
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                      color: _platformColor(
                                                          platform),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            );
                                          }).toList(),
                                        ),
                                        const SizedBox(height: 8),
                                        // View details hint
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.end,
                                          children: [
                                            Text(
                                              'Tap to view details',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .primary,
                                                fontStyle: FontStyle.italic,
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            Icon(
                                              Icons.arrow_forward,
                                              size: 14,
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .primary,
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Enhanced Profile page with edit functionality
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _bioController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  bool _isEditing = false;
  File? _profileImage;

  @override
  void initState() {
    super.initState();
    final user = FirebaseAuth.instance.currentUser;
    _phoneController.text = user?.phoneNumber ?? '';

    // Load saved profile data
    _loadProfile();

    // Listen to name changes to update display
    _nameController.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );
      if (image != null) {
        setState(() {
          _profileImage = File(image.path);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile photo updated!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error picking image: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showImageSourceDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select Photo Source'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Camera'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Gallery'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _nameController.text = prefs.getString('profile_name') ?? '';
      _emailController.text = prefs.getString('profile_email') ?? '';
      _bioController.text = prefs.getString('profile_bio') ?? '';
      final imagePath = prefs.getString('profile_image_path');
      if (imagePath != null && File(imagePath).existsSync()) {
        _profileImage = File(imagePath);
      }
    });
  }

  Future<void> _saveProfile() async {
    if (_formKey.currentState!.validate()) {
      final prefs = await SharedPreferences.getInstance();

      // Save profile data
      await prefs.setString('profile_name', _nameController.text);
      await prefs.setString('profile_email', _emailController.text);
      await prefs.setString('profile_bio', _bioController.text);

      // Save profile image path if exists
      if (_profileImage != null) {
        // Copy image to app directory for persistence
        try {
          final appDir = await getApplicationDocumentsDirectory();
          final imageDir = Directory('${appDir.path}/profile_images');
          if (!await imageDir.exists()) {
            await imageDir.create(recursive: true);
          }

          final fileName =
              'profile_${DateTime.now().millisecondsSinceEpoch}.jpg';
          final savedImage = File('${imageDir.path}/$fileName');
          await _profileImage!.copy(savedImage.path);

          // Save the path
          await prefs.setString('profile_image_path', savedImage.path);

          // Delete old profile images (keep only the latest)
          final oldFiles = imageDir.listSync();
          for (var file in oldFiles) {
            if (file.path != savedImage.path && file is File) {
              await file.delete();
            }
          }
        } catch (e) {
          // If saving fails, still save the current path
          await prefs.setString('profile_image_path', _profileImage!.path);
        }
      }

      setState(() {
        _isEditing = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile updated successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          if (!_isEditing)
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () => setState(() => _isEditing = true),
              tooltip: 'Edit Profile',
            )
          else
            IconButton(
              icon: const Icon(Icons.check),
              onPressed: _saveProfile,
              tooltip: 'Save',
            ),
          if (_isEditing)
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => setState(() => _isEditing = false),
              tooltip: 'Cancel',
            ),
        ],
      ),
      body: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              // Profile Header
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(30),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Theme.of(context).colorScheme.primary,
                      Theme.of(context).colorScheme.primary.withOpacity(0.7),
                    ],
                  ),
                ),
                child: Column(
                  children: [
                    Stack(
                      children: [
                        GestureDetector(
                          onTap: _isEditing ? _showImageSourceDialog : null,
                          child: CircleAvatar(
                            radius: 50,
                            backgroundColor: Colors.white,
                            child: CircleAvatar(
                              radius: 48,
                              backgroundColor: Colors.white.withOpacity(0.2),
                              backgroundImage: _profileImage != null
                                  ? FileImage(_profileImage!)
                                  : null,
                              child: _profileImage == null
                                  ? const Icon(
                                      Icons.person,
                                      size: 50,
                                      color: Colors.white,
                                    )
                                  : null,
                            ),
                          ),
                        ),
                        if (_isEditing)
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: GestureDetector(
                              onTap: _showImageSourceDialog,
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.camera_alt,
                                  size: 20,
                                  color: Colors.blue,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _nameController.text.isEmpty
                          ? 'Your Name'
                          : _nameController.text,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      user?.phoneNumber ?? 'Guest',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.9),
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
              // Form Fields
              Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildTextField(
                      controller: _nameController,
                      label: 'Full Name',
                      icon: Icons.person,
                      enabled: _isEditing,
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(
                      controller: _emailController,
                      label: 'Email',
                      icon: Icons.email,
                      enabled: _isEditing,
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(
                      controller: _phoneController,
                      label: 'Phone Number',
                      icon: Icons.phone,
                      enabled: false,
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(
                      controller: _bioController,
                      label: 'Bio',
                      icon: Icons.description,
                      enabled: _isEditing,
                      maxLines: 3,
                    ),
                    if (_isEditing) ...[
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _saveProfile,
                          icon: const Icon(Icons.save),
                          label: const Text('Save Changes'),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required bool enabled,
    TextInputType? keyboardType,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      enabled: enabled,
      keyboardType: keyboardType,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        filled: true,
        fillColor: enabled ? Colors.white : Colors.grey.shade100,
      ),
      validator: (value) {
        if (label == 'Email' && value!.isNotEmpty) {
          if (!value.contains('@')) {
            return 'Please enter a valid email';
          }
        }
        return null;
      },
    );
  }
}

/// Enhanced Contact Us page with edit functionality
class ContactUsPage extends StatefulWidget {
  const ContactUsPage({super.key});

  @override
  State<ContactUsPage> createState() => _ContactUsPageState();
}

class _ContactUsPageState extends State<ContactUsPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController(text: 'support@example.com');
  final _phoneController = TextEditingController(text: '+91-XXXXXXXXXX');
  final _addressController =
      TextEditingController(text: 'Your Company Address');
  final _messageController = TextEditingController();
  bool _isEditing = false;

  @override
  void dispose() {
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  void _saveContactInfo() {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isEditing = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Contact information updated!'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  void _sendMessage() {
    if (_messageController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a message'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Message sent successfully!'),
        backgroundColor: Colors.green,
      ),
    );
    _messageController.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Contact Us'),
        actions: [
          if (!_isEditing)
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () => setState(() => _isEditing = true),
              tooltip: 'Edit Contact Info',
            )
          else
            IconButton(
              icon: const Icon(Icons.check),
              onPressed: _saveContactInfo,
              tooltip: 'Save',
            ),
        ],
      ),
      body: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              // Header
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(30),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.green.shade600,
                      Colors.green.shade400,
                    ],
                  ),
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.contact_support,
                        size: 50,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Get in Touch',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'We\'re here to help!',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.9),
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Contact Information Cards
                    _buildContactCard(
                      icon: Icons.email,
                      title: 'Email',
                      child: _isEditing
                          ? TextFormField(
                              controller: _emailController,
                              enabled: _isEditing,
                              keyboardType: TextInputType.emailAddress,
                              decoration: InputDecoration(
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              validator: (value) {
                                if (value!.isEmpty) {
                                  return 'Please enter email';
                                }
                                if (!value.contains('@')) {
                                  return 'Invalid email';
                                }
                                return null;
                              },
                            )
                          : Text(
                              _emailController.text,
                              style: const TextStyle(fontSize: 16),
                            ),
                    ),
                    const SizedBox(height: 16),
                    _buildContactCard(
                      icon: Icons.phone,
                      title: 'Phone',
                      child: _isEditing
                          ? TextFormField(
                              controller: _phoneController,
                              enabled: _isEditing,
                              keyboardType: TextInputType.phone,
                              decoration: InputDecoration(
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              validator: (value) {
                                if (value!.isEmpty) {
                                  return 'Please enter phone number';
                                }
                                return null;
                              },
                            )
                          : Text(
                              _phoneController.text,
                              style: const TextStyle(fontSize: 16),
                            ),
                    ),
                    const SizedBox(height: 16),
                    _buildContactCard(
                      icon: Icons.location_on,
                      title: 'Address',
                      child: _isEditing
                          ? TextFormField(
                              controller: _addressController,
                              enabled: _isEditing,
                              maxLines: 2,
                              decoration: InputDecoration(
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            )
                          : Text(
                              _addressController.text,
                              style: const TextStyle(fontSize: 16),
                            ),
                    ),
                    const SizedBox(height: 32),
                    // Message Form
                    const Text(
                      'Send us a Message',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _messageController,
                      maxLines: 5,
                      decoration: InputDecoration(
                        hintText: 'Type your message here...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        filled: true,
                        fillColor: Colors.grey.shade50,
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _sendMessage,
                        icon: const Icon(Icons.send),
                        label: const Text('Send Message'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green.shade600,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContactCard({
    required IconData icon,
    required String title,
    required Widget child,
  }) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: Colors.green.shade600, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  child,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Enhanced Requirements page with add/edit/delete
class RequirementsPage extends StatefulWidget {
  const RequirementsPage({super.key});

  @override
  State<RequirementsPage> createState() => _RequirementsPageState();
}

class _RequirementsPageState extends State<RequirementsPage> {
  List<Map<String, String>> _requirements = [
    {
      'title': 'Requirement 1',
      'description': 'Description of requirement 1',
    },
    {
      'title': 'Requirement 2',
      'description': 'Description of requirement 2',
    },
    {
      'title': 'Requirement 3',
      'description': 'Description of requirement 3',
    },
  ];

  void _showAddEditDialog({int? index}) {
    final titleController = TextEditingController(
      text: index != null ? _requirements[index]['title'] : '',
    );
    final descController = TextEditingController(
      text: index != null ? _requirements[index]['description'] : '',
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(index == null ? 'Add Requirement' : 'Edit Requirement'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleController,
              decoration: const InputDecoration(
                labelText: 'Title',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: descController,
              decoration: const InputDecoration(
                labelText: 'Description',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (titleController.text.isNotEmpty &&
                  descController.text.isNotEmpty) {
                setState(() {
                  if (index == null) {
                    _requirements.add({
                      'title': titleController.text,
                      'description': descController.text,
                    });
                  } else {
                    _requirements[index] = {
                      'title': titleController.text,
                      'description': descController.text,
                    };
                  }
                });
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      index == null
                          ? 'Requirement added!'
                          : 'Requirement updated!',
                    ),
                    backgroundColor: Colors.green,
                  ),
                );
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _deleteRequirement(int index) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Requirement'),
        content:
            const Text('Are you sure you want to delete this requirement?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _requirements.removeAt(index);
              });
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Requirement deleted!'),
                  backgroundColor: Colors.red,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Requirements'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _showAddEditDialog(index: null),
            tooltip: 'Add Requirement',
          ),
        ],
      ),
      body: _requirements.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.list_alt,
                    size: 64,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No requirements yet',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    onPressed: () => _showAddEditDialog(index: null),
                    icon: const Icon(Icons.add),
                    label: const Text('Add First Requirement'),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                // Header
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.orange.shade600,
                        Colors.orange.shade400,
                      ],
                    ),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.checklist,
                        size: 40,
                        color: Colors.white,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${_requirements.length} Requirements',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                // Requirements List
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _requirements.length,
                    itemBuilder: (context, index) {
                      final req = _requirements[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        elevation: 3,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ListTile(
                          leading: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.orange.shade50,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${index + 1}',
                              style: TextStyle(
                                color: Colors.orange.shade700,
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
                          ),
                          title: Text(
                            req['title']!,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(req['description']!),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit),
                                color: Colors.blue,
                                onPressed: () =>
                                    _showAddEditDialog(index: index),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete),
                                color: Colors.red,
                                onPressed: () => _deleteRequirement(index),
                              ),
                            ],
                          ),
                          isThreeLine: true,
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddEditDialog(index: null),
        icon: const Icon(Icons.add),
        label: const Text('Add Requirement'),
        backgroundColor: Colors.orange.shade600,
      ),
    );
  }
}

/// Enhanced New Features page with edit functionality
class NewFeaturesPage extends StatefulWidget {
  const NewFeaturesPage({super.key});

  @override
  State<NewFeaturesPage> createState() => _NewFeaturesPageState();
}

class _NewFeaturesPageState extends State<NewFeaturesPage> {
  List<Map<String, String>> _features = [
    {
      'title': 'Feature A',
      'description': 'Amazing new feature description',
    },
    {
      'title': 'Feature B',
      'description': 'Another unique offering',
    },
    {
      'title': 'Feature C',
      'description': 'Improvements and experiments',
    },
  ];

  void _showAddEditDialog({int? index}) {
    final titleController = TextEditingController(
      text: index != null ? _features[index]['title'] : '',
    );
    final descController = TextEditingController(
      text: index != null ? _features[index]['description'] : '',
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(index == null ? 'Add Feature' : 'Edit Feature'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleController,
              decoration: const InputDecoration(
                labelText: 'Feature Title',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: descController,
              decoration: const InputDecoration(
                labelText: 'Description',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (titleController.text.isNotEmpty &&
                  descController.text.isNotEmpty) {
                setState(() {
                  if (index == null) {
                    _features.add({
                      'title': titleController.text,
                      'description': descController.text,
                    });
                  } else {
                    _features[index] = {
                      'title': titleController.text,
                      'description': descController.text,
                    };
                  }
                });
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      index == null ? 'Feature added!' : 'Feature updated!',
                    ),
                    backgroundColor: Colors.green,
                  ),
                );
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _deleteFeature(int index) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Feature'),
        content: const Text('Are you sure you want to delete this feature?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _features.removeAt(index);
              });
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Feature deleted!'),
                  backgroundColor: Colors.red,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('New Unique Things'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _showAddEditDialog(index: null),
            tooltip: 'Add Feature',
          ),
        ],
      ),
      body: Column(
        children: [
          // Header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(30),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.purple.shade600,
                  Colors.purple.shade400,
                ],
              ),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.stars,
                    size: 50,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Unique Features',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${_features.length} amazing features',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
          // Features List
          Expanded(
            child: _features.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.stars,
                          size: 64,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No features yet',
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ElevatedButton.icon(
                          onPressed: () => _showAddEditDialog(index: null),
                          icon: const Icon(Icons.add),
                          label: const Text('Add First Feature'),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _features.length,
                    itemBuilder: (context, index) {
                      final feature = _features[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 16),
                        elevation: 4,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Colors.purple.shade50,
                                Colors.purple.shade100.withOpacity(0.3),
                              ],
                            ),
                          ),
                          child: ListTile(
                            leading: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.purple.shade600,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.star,
                                color: Colors.white,
                                size: 24,
                              ),
                            ),
                            title: Text(
                              feature['title']!,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                feature['description']!,
                                style: const TextStyle(fontSize: 14),
                              ),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit),
                                  color: Colors.blue,
                                  onPressed: () =>
                                      _showAddEditDialog(index: index),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete),
                                  color: Colors.red,
                                  onPressed: () => _deleteFeature(index),
                                ),
                              ],
                            ),
                            isThreeLine: true,
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddEditDialog(index: null),
        icon: const Icon(Icons.add),
        label: const Text('Add Feature'),
        backgroundColor: Colors.purple.shade600,
      ),
    );
  }
}

/// WhatsApp Contact List Screen with Search Functionality
class _WhatsAppContactListScreen extends StatefulWidget {
  final String message;
  final List<_Contact> contacts;
  final Map<_Contact, bool> selectedContacts;
  final bool selectAll;

  const _WhatsAppContactListScreen({
    required this.message,
    required this.contacts,
    required this.selectedContacts,
    required this.selectAll,
  });

  @override
  State<_WhatsAppContactListScreen> createState() =>
      _WhatsAppContactListScreenState();
}

class _WhatsAppContactListScreenState
    extends State<_WhatsAppContactListScreen> {
  late Map<_Contact, bool> _selectedContacts;
  late bool _selectAll;
  final TextEditingController _searchController = TextEditingController();
  List<_Contact> _filteredContacts = [];
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _selectedContacts = Map.from(widget.selectedContacts);
    _selectAll = widget.selectAll;
    _filteredContacts = List.from(widget.contacts);
    _searchController.addListener(_filterContacts);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _filterContacts() {
    final query = _searchController.text.toLowerCase().trim();
    setState(() {
      _searchQuery = _searchController.text;
      if (query.isEmpty) {
        _filteredContacts = List.from(widget.contacts);
      } else {
        _filteredContacts = widget.contacts.where((contact) {
          return contact.name.toLowerCase().contains(query) ||
              contact.value.contains(query);
        }).toList();
      }
    });
  }

  void _toggleSelectAll(bool value) {
    setState(() {
      _selectAll = value;
      for (final contact in _selectedContacts.keys) {
        _selectedContacts[contact] = value;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Select WhatsApp Contacts'),
        actions: [
          TextButton(
            onPressed: () {
              final selected = _selectedContacts.entries
                  .where((e) => e.value)
                  .map((e) => e.key)
                  .toList();
              Navigator.of(context).pop(selected);
            },
            child: const Text(
              'Send',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Message preview
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              border: Border(
                bottom: BorderSide(color: Colors.grey.shade300),
              ),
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
                      'Message:',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  widget.message,
                  style: const TextStyle(fontSize: 14),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          // Search bar
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(
                bottom: BorderSide(color: Colors.grey.shade200),
              ),
            ),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search contacts by name or number...',
                prefixIcon: const Icon(Icons.search, color: Color(0xFF25D366)),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:
                      const BorderSide(color: Color(0xFF25D366), width: 2),
                ),
                filled: true,
                fillColor: Colors.grey.shade50,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
            ),
          ),
          // Select all checkbox
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(
                bottom: BorderSide(color: Colors.grey.shade200),
              ),
            ),
            child: CheckboxListTile(
              value: _selectAll,
              onChanged: (v) => _toggleSelectAll(v ?? false),
              title: const Text(
                'Select All',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              controlAffinity: ListTileControlAffinity.leading,
            ),
          ),
          // Contacts list
          Expanded(
            child: _filteredContacts.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.search_off,
                          size: 64,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No contacts found',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey.shade600,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Try a different search term',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: _filteredContacts.length,
                    itemBuilder: (context, index) {
                      final contact = _filteredContacts[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 6,
                        ),
                        elevation: 1,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: InkWell(
                          onLongPress: () {
                            // Quick single send address request
                            _sendAddressRequest(context, contact);
                          },
                          child: CheckboxListTile(
                            value: _selectedContacts[contact] ?? false,
                            onChanged: (v) {
                              setState(() {
                                _selectedContacts[contact] = v ?? false;
                                _selectAll =
                                    _selectedContacts.values.every((x) => x);
                              });
                            },
                            title: Text(
                              contact.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            subtitle: Text(
                              contact.value,
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey.shade700,
                              ),
                            ),
                            secondary: Container(
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(
                                color: const Color(0xFF25D366).withOpacity(0.1),
                                borderRadius: BorderRadius.circular(25),
                              ),
                              child: const Icon(
                                Icons.chat,
                                color: Color(0xFF25D366),
                                size: 24,
                              ),
                            ),
                            activeColor: const Color(0xFF25D366),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            controlAffinity: ListTileControlAffinity.leading,
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          final selected = _selectedContacts.entries
              .where((e) => e.value)
              .map((e) => e.key)
              .toList();
          if (selected.isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                  content: Text('Please select at least one contact')),
            );
            return;
          }
          _sendBulkAddressRequest(context, selected);
        },
        label: const Text('Request Addresses'),
        icon: const Icon(Icons.location_on),
        backgroundColor: const Color(0xFF25D366),
      ),
    );
  }

  void _sendAddressRequest(BuildContext context, _Contact contact) async {
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      await WhatsAppBackendService.sendAddressRequest(
        phone: contact.value,
        message: widget.message,
      );

      if (mounted) {
        Navigator.of(context).pop(); // Close loader
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Address request sent to ${contact.name}')),
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context).pop(); // Close loader
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _sendBulkAddressRequest(
      BuildContext context, List<_Contact> selected) async {
    int successCount = 0;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('Sending Address Requests'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const LinearProgressIndicator(),
                const SizedBox(height: 16),
                Text('Sending to ${selected.length} contacts...'),
              ],
            ),
          );
        },
      ),
    );

    for (var contact in selected) {
      try {
        await WhatsAppBackendService.sendAddressRequest(
          phone: contact.value,
          message: widget.message,
        );
        successCount++;
      } catch (e) {
        debugPrint('Error sending to ${contact.value}: $e');
      }
    }

    if (mounted) {
      Navigator.of(context).pop(); // Close dialog
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Completed! Sent $successCount address requests.')),
      );
      Navigator.of(context).pop(selected); // Return selected to original caller
    }
  }
}

/// Dialog to show sending progress with message and recipients
class _SendingProgressDialog extends StatelessWidget {
  final String message;
  final int totalContacts;
  final String? currentContact;
  final int? currentIndex;

  const _SendingProgressDialog({
    required this.message,
    required this.totalContacts,
    this.currentContact,
    this.currentIndex,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 20),
            Text(
              currentContact != null
                  ? 'Sending to $currentContact...'
                  : 'Preparing to send...',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            if (currentIndex != null && totalContacts > 1) ...[
              const SizedBox(height: 8),
              Text(
                'Contact ${currentIndex!} of $totalContacts',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.message,
                        size: 18,
                        color: Colors.grey.shade700,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Message:',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    message,
                    style: const TextStyle(fontSize: 14),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (currentContact != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF25D366).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.person,
                      color: Color(0xFF25D366),
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'To: $currentContact',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Screen to show all sent messages
class AllSentMessagesScreen extends StatelessWidget {
  final List<SentMessage> sentMessages;

  const AllSentMessagesScreen({
    super.key,
    required this.sentMessages,
  });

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

  @override
  Widget build(BuildContext context) {
    // Sort messages by timestamp (newest first)
    final sortedMessages = List<SentMessage>.from(sentMessages)
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));

    return Scaffold(
      appBar: AppBar(
        title: const Text('All Sent Messages'),
        elevation: 0,
      ),
      body: sortedMessages.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.message_outlined,
                    size: 64,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No messages sent yet',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey.shade600,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Start sending messages to see them here',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade500,
                    ),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                // Summary header
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20.0),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Theme.of(context).colorScheme.primary,
                        Theme.of(context).colorScheme.primary.withOpacity(0.7),
                      ],
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.history,
                            color: Colors.white,
                            size: 32,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            '${sortedMessages.length}',
                            style: const TextStyle(
                              fontSize: 36,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Total Sent Messages',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.white.withOpacity(0.9),
                        ),
                      ),
                    ],
                  ),
                ),
                // Messages list
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16.0),
                    itemCount: sortedMessages.length,
                    itemBuilder: (context, index) {
                      final sentMessage = sortedMessages[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 16),
                        elevation: 3,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (context) => ContactListScreen(
                                  sentMessage: sentMessage,
                                ),
                              ),
                            );
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Message content
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary
                                            .withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Icon(
                                        Icons.message_rounded,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary,
                                        size: 24,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            sentMessage.message,
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w600,
                                              height: 1.4,
                                            ),
                                          ),
                                          const SizedBox(height: 12),
                                          // Timestamp
                                          Row(
                                            children: [
                                              Icon(
                                                Icons.access_time,
                                                size: 14,
                                                color: Colors.grey.shade600,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                _formatTimestamp(
                                                    sentMessage.timestamp),
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.grey.shade600,
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              Icon(
                                                Icons.people,
                                                size: 14,
                                                color: Colors.grey.shade600,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                '${sentMessage.recipients.length} contact${sentMessage.recipients.length > 1 ? 's' : ''}',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.grey.shade600,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                // Recipients section
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.grey.shade50,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: Colors.grey.shade200,
                                      width: 1,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.person_outline,
                                            size: 16,
                                            color: Colors.grey.shade700,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            'Sent to ${sentMessage.recipients.length} contact${sentMessage.recipients.length > 1 ? 's' : ''}:',
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.grey.shade700,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      // List all recipients
                                      ...sentMessage.recipients
                                          .map((recipient) {
                                        return Padding(
                                          padding:
                                              const EdgeInsets.only(bottom: 8),
                                          child: Row(
                                            children: [
                                              Container(
                                                width: 36,
                                                height: 36,
                                                decoration: BoxDecoration(
                                                  color: _platformColor(
                                                          recipient.platform)
                                                      .withOpacity(0.1),
                                                  borderRadius:
                                                      BorderRadius.circular(18),
                                                ),
                                                child: Icon(
                                                  _platformIcon(
                                                      recipient.platform),
                                                  size: 18,
                                                  color: _platformColor(
                                                      recipient.platform),
                                                ),
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      recipient.name,
                                                      style: const TextStyle(
                                                        fontSize: 14,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 2),
                                                    Text(
                                                      recipient.contactValue,
                                                      style: TextStyle(
                                                        fontSize: 12,
                                                        color: Colors
                                                            .grey.shade600,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 4,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: _platformColor(
                                                          recipient.platform)
                                                      .withOpacity(0.15),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Icon(
                                                      _platformIcon(
                                                          recipient.platform),
                                                      size: 12,
                                                      color: _platformColor(
                                                          recipient.platform),
                                                    ),
                                                    const SizedBox(width: 4),
                                                    Text(
                                                      _platformLabel(
                                                          recipient.platform),
                                                      style: TextStyle(
                                                        fontSize: 10,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: _platformColor(
                                                            recipient.platform),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      }).toList(),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 12),
                                // Platform badges summary
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: sentMessage.recipients
                                      .map((r) => r.platform)
                                      .toSet()
                                      .map((platform) {
                                    return Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _platformColor(platform)
                                            .withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: _platformColor(platform)
                                              .withOpacity(0.3),
                                          width: 1,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            _platformIcon(platform),
                                            size: 16,
                                            color: _platformColor(platform),
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            _platformLabel(platform),
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w500,
                                              color: _platformColor(platform),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  }).toList(),
                                ),
                                const SizedBox(height: 8),
                                // View details hint
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    Text(
                                      'Tap to view full details',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary,
                                        fontStyle: FontStyle.italic,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Icon(
                                      Icons.arrow_forward,
                                      size: 14,
                                      color:
                                          Theme.of(context).colorScheme.primary,
                                    ),
                                  ],
                                ),
                              ],
                            ),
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

/// Enhanced Updates page with edit functionality
class UpdatePage extends StatefulWidget {
  const UpdatePage({super.key});

  @override
  State<UpdatePage> createState() => _UpdatePageState();
}

class _UpdatePageState extends State<UpdatePage> {
  List<Map<String, String>> _updates = [
    {
      'version': 'v1.0.1',
      'description': 'Bug fixes and performance improvements',
      'date': '2024-01-15',
    },
    {
      'version': 'v1.0.0',
      'description': 'Initial release with OTP login',
      'date': '2024-01-01',
    },
  ];

  void _showAddEditDialog({int? index}) {
    final versionController = TextEditingController(
      text: index != null ? _updates[index]['version'] : '',
    );
    final descController = TextEditingController(
      text: index != null ? _updates[index]['description'] : '',
    );
    final dateController = TextEditingController(
      text: index != null ? _updates[index]['date'] : '',
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(index == null ? 'Add Update' : 'Edit Update'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: versionController,
              decoration: const InputDecoration(
                labelText: 'Version',
                hintText: 'e.g., v1.0.2',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: descController,
              decoration: const InputDecoration(
                labelText: 'Description',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: dateController,
              decoration: const InputDecoration(
                labelText: 'Date',
                hintText: 'YYYY-MM-DD',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (versionController.text.isNotEmpty &&
                  descController.text.isNotEmpty &&
                  dateController.text.isNotEmpty) {
                setState(() {
                  if (index == null) {
                    _updates.insert(0, {
                      'version': versionController.text,
                      'description': descController.text,
                      'date': dateController.text,
                    });
                  } else {
                    _updates[index] = {
                      'version': versionController.text,
                      'description': descController.text,
                      'date': dateController.text,
                    };
                  }
                });
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      index == null ? 'Update added!' : 'Update updated!',
                    ),
                    backgroundColor: Colors.green,
                  ),
                );
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _deleteUpdate(int index) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Update'),
        content: const Text('Are you sure you want to delete this update?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _updates.removeAt(index);
              });
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Update deleted!'),
                  backgroundColor: Colors.red,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Updates'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _showAddEditDialog(index: null),
            tooltip: 'Add Update',
          ),
        ],
      ),
      body: Column(
        children: [
          // Header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(30),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.teal.shade600,
                  Colors.teal.shade400,
                ],
              ),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.system_update,
                    size: 50,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'App Updates',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Latest version: ${_updates.isNotEmpty ? _updates[0]['version'] : 'N/A'}',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
          // Updates List
          Expanded(
            child: _updates.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.system_update,
                          size: 64,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No updates yet',
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ElevatedButton.icon(
                          onPressed: () => _showAddEditDialog(index: null),
                          icon: const Icon(Icons.add),
                          label: const Text('Add First Update'),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _updates.length,
                    itemBuilder: (context, index) {
                      final update = _updates[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 16),
                        elevation: 4,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Colors.teal.shade50,
                                Colors.teal.shade100.withOpacity(0.3),
                              ],
                            ),
                          ),
                          child: ListTile(
                            leading: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.teal.shade600,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.update,
                                color: Colors.white,
                                size: 24,
                              ),
                            ),
                            title: Row(
                              children: [
                                Text(
                                  update['version']!,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.teal.shade600,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    update['date']!,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                update['description']!,
                                style: const TextStyle(fontSize: 14),
                              ),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit),
                                  color: Colors.blue,
                                  onPressed: () =>
                                      _showAddEditDialog(index: index),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete),
                                  color: Colors.red,
                                  onPressed: () => _deleteUpdate(index),
                                ),
                              ],
                            ),
                            isThreeLine: true,
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddEditDialog(index: null),
        icon: const Icon(Icons.add),
        label: const Text('Add Update'),
        backgroundColor: Colors.teal.shade600,
      ),
    );
  }
}
