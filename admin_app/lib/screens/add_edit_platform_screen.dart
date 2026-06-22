import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../services/firebase_service.dart';
import '../models/platform_model.dart';

class AddEditPlatformScreen extends StatefulWidget {
  final PlatformModel? platform;

  const AddEditPlatformScreen({super.key, this.platform});

  @override
  State<AddEditPlatformScreen> createState() => _AddEditPlatformScreenState();
}

class _AddEditPlatformScreenState extends State<AddEditPlatformScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _colorController;
  String _selectedIcon = 'share';
  String _selectedContactType = 'phone';
  bool _enabled = true;
  bool _isLoading = false;

  final List<String> _availableIcons = [
    'chat',
    'camera_alt_outlined',
    'alternate_email',
    'facebook',
    'sms',
    'email',
    'share',
    'telegram',
    'whatsapp',
    'message',
  ];

  final List<String> _contactTypes = ['phone', 'email', 'username'];

  @override
  void initState() {
    super.initState();
    if (widget.platform != null) {
      _nameController = TextEditingController(text: widget.platform!.name);
      _colorController = TextEditingController(text: widget.platform!.color);
      _selectedIcon = widget.platform!.icon;
      _selectedContactType = widget.platform!.contactType;
      _enabled = widget.platform!.enabled;
    } else {
      _nameController = TextEditingController();
      _colorController = TextEditingController(text: '#000000');
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _colorController.dispose();
    super.dispose();
  }

  IconData _getIconData(String iconName) {
    final iconMap = {
      'chat': Icons.chat,
      'camera_alt_outlined': Icons.camera_alt_outlined,
      'alternate_email': Icons.alternate_email,
      'facebook': Icons.facebook,
      'sms': Icons.sms,
      'email': Icons.email,
      'share': Icons.share,
      'telegram': Icons.telegram,
      'whatsapp': Icons.chat_bubble,
      'message': Icons.message,
    };
    return iconMap[iconName] ?? Icons.share;
  }

  Color _getColorFromString(String colorString) {
    try {
      return Color(int.parse(colorString.replaceFirst('#', '0xFF')));
    } catch (e) {
      return Colors.grey;
    }
  }

  Future<void> _savePlatform() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final firebaseService = Provider.of<FirebaseService>(context, listen: false);
      
      final platform = PlatformModel(
        id: widget.platform?.id,
        name: _nameController.text.trim(),
        icon: _selectedIcon,
        color: _colorController.text.trim(),
        contactType: _selectedContactType,
        enabled: _enabled,
      );

      if (widget.platform != null && widget.platform!.id != null) {
        await firebaseService.updatePlatform(widget.platform!.id!, platform);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Platform updated successfully'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        await firebaseService.addPlatform(platform);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Platform added successfully'),
              backgroundColor: Colors.green,
            ),
          );
        }
      }

      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.platform == null ? 'Add Platform' : 'Edit Platform'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Platform Icon Preview
              Center(
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: _getColorFromString(_colorController.text)
                        .withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    _getIconData(_selectedIcon),
                    size: 64,
                    color: _getColorFromString(_colorController.text),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              
              // Platform Name
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: 'Platform Name',
                  prefixIcon: const Icon(Icons.apps),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter platform name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Icon Selection
              DropdownButtonFormField<String>(
                value: _selectedIcon,
                decoration: InputDecoration(
                  labelText: 'Icon',
                  prefixIcon: const Icon(Icons.emoji_emotions),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                items: _availableIcons.map((icon) {
                  return DropdownMenuItem(
                    value: icon,
                    child: Row(
                      children: [
                        Icon(_getIconData(icon)),
                        const SizedBox(width: 8),
                        Text(icon),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _selectedIcon = value);
                  }
                },
              ),
              const SizedBox(height: 16),

              // Color Selection
              TextFormField(
                controller: _colorController,
                decoration: InputDecoration(
                  labelText: 'Color (Hex)',
                  prefixIcon: const Icon(Icons.color_lens),
                  suffixIcon: Container(
                    margin: const EdgeInsets.all(8),
                    width: 40,
                    decoration: BoxDecoration(
                      color: _getColorFromString(_colorController.text),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^#[0-9A-Fa-f]{0,6}$')),
                ],
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter color hex code';
                  }
                  if (!value.startsWith('#') || value.length != 7) {
                    return 'Invalid color format (e.g., #FF5733)';
                  }
                  return null;
                },
                onChanged: (value) {
                  setState(() {});
                },
              ),
              const SizedBox(height: 16),

              // Contact Type
              DropdownButtonFormField<String>(
                value: _selectedContactType,
                decoration: InputDecoration(
                  labelText: 'Contact Type',
                  prefixIcon: const Icon(Icons.contact_page),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                items: _contactTypes.map((type) {
                  return DropdownMenuItem(
                    value: type,
                    child: Text(type.toUpperCase()),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _selectedContactType = value);
                  }
                },
              ),
              const SizedBox(height: 16),

              // Enabled Toggle
              SwitchListTile(
                title: const Text('Enable Platform'),
                subtitle: const Text('Platform will be visible in main app'),
                value: _enabled,
                onChanged: (value) {
                  setState(() => _enabled = value);
                },
              ),
              const SizedBox(height: 24),

              // Save Button
              ElevatedButton(
                onPressed: _isLoading ? null : _savePlatform,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : Text(
                        widget.platform == null ? 'Add Platform' : 'Update Platform',
                        style: const TextStyle(fontSize: 16),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
