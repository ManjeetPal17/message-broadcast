import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/firebase_service.dart';
import '../models/feature_model.dart';

class AddEditFeatureScreen extends StatefulWidget {
  final FeatureModel? feature;

  const AddEditFeatureScreen({super.key, this.feature});

  @override
  State<AddEditFeatureScreen> createState() => _AddEditFeatureScreenState();
}

class _AddEditFeatureScreenState extends State<AddEditFeatureScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _descriptionController;
  String _selectedIcon = 'star';
  bool _enabled = true;
  bool _isLoading = false;

  final List<String> _availableIcons = [
    'star',
    'attach_file',
    'image',
    'settings',
    'share',
    'notifications',
    'security',
    'sync',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.feature != null) {
      _nameController = TextEditingController(text: widget.feature!.name);
      _descriptionController =
          TextEditingController(text: widget.feature!.description);
      _selectedIcon = widget.feature!.icon;
      _enabled = widget.feature!.enabled;
    } else {
      _nameController = TextEditingController();
      _descriptionController = TextEditingController();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  IconData _getIconData(String iconName) {
    final iconMap = {
      'star': Icons.star,
      'attach_file': Icons.attach_file,
      'image': Icons.image,
      'settings': Icons.settings,
      'share': Icons.share,
      'notifications': Icons.notifications,
      'security': Icons.security,
      'sync': Icons.sync,
    };
    return iconMap[iconName] ?? Icons.star;
  }

  Future<void> _saveFeature() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final firebaseService = Provider.of<FirebaseService>(context, listen: false);

      final feature = FeatureModel(
        id: widget.feature?.id,
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim(),
        icon: _selectedIcon,
        enabled: _enabled,
      );

      if (widget.feature != null && widget.feature!.id != null) {
        await firebaseService.updateFeature(widget.feature!.id!, feature);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Feature updated successfully'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        await firebaseService.addFeature(feature);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Feature added successfully'),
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
        title: Text(widget.feature == null ? 'Add Feature' : 'Edit Feature'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Feature Icon Preview
              Center(
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    _getIconData(_selectedIcon),
                    size: 64,
                    color: Colors.orange,
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Feature Name
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: 'Feature Name',
                  prefixIcon: const Icon(Icons.star),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter feature name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Description
              TextFormField(
                controller: _descriptionController,
                decoration: InputDecoration(
                  labelText: 'Description',
                  prefixIcon: const Icon(Icons.description),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                maxLines: 3,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter description';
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

              // Enabled Toggle
              SwitchListTile(
                title: const Text('Enable Feature'),
                subtitle: const Text('Feature will be active in main app'),
                value: _enabled,
                onChanged: (value) {
                  setState(() => _enabled = value);
                },
              ),
              const SizedBox(height: 24),

              // Save Button
              ElevatedButton(
                onPressed: _isLoading ? null : _saveFeature,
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
                        widget.feature == null
                            ? 'Add Feature'
                            : 'Update Feature',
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
