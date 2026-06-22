import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/firebase_service.dart';
import '../models/contact_model.dart';
import '../models/platform_model.dart';

class AddEditContactScreen extends StatefulWidget {
  final ContactModel? contact;

  const AddEditContactScreen({super.key, this.contact});

  @override
  State<AddEditContactScreen> createState() => _AddEditContactScreenState();
}

class _AddEditContactScreenState extends State<AddEditContactScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _valueController;
  late TextEditingController _notesController;
  String? _selectedPlatformId;
  bool _isLoading = false;
  List<PlatformModel> _platforms = [];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.contact?.name ?? '');
    _valueController = TextEditingController(text: widget.contact?.value ?? '');
    _notesController = TextEditingController(text: widget.contact?.notes ?? '');
    _selectedPlatformId = widget.contact?.platformId;

    // Load platforms
    _loadPlatforms();
  }

  Future<void> _loadPlatforms() async {
    final firebaseService = Provider.of<FirebaseService>(context, listen: false);
    final platforms = await firebaseService.getPlatforms();
    setState(() {
      _platforms = platforms;
      if (_selectedPlatformId == null && platforms.isNotEmpty) {
        _selectedPlatformId = platforms.first.id;
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _valueController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _saveContact() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedPlatformId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a platform'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final firebaseService = Provider.of<FirebaseService>(context, listen: false);

      final contact = ContactModel(
        id: widget.contact?.id,
        name: _nameController.text.trim(),
        value: _valueController.text.trim(),
        platformId: _selectedPlatformId!,
        notes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
      );

      if (widget.contact != null && widget.contact!.id != null) {
        await firebaseService.updateContact(widget.contact!.id!, contact);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Contact updated successfully'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        await firebaseService.addContact(contact);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Contact added successfully'),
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
        title: Text(widget.contact == null ? 'Add Contact' : 'Edit Contact'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Platform Selection
              DropdownButtonFormField<String>(
                value: _selectedPlatformId,
                decoration: InputDecoration(
                  labelText: 'Platform',
                  prefixIcon: const Icon(Icons.apps),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                items: _platforms.map((platform) {
                  return DropdownMenuItem<String>(
                    value: platform.id,
                    child: Text(platform.name),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedPlatformId = value;
                  });
                },
                validator: (value) {
                  if (value == null) {
                    return 'Please select a platform';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Contact Name
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: 'Contact Name',
                  prefixIcon: const Icon(Icons.person),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter contact name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Contact Value
              TextFormField(
                controller: _valueController,
                decoration: InputDecoration(
                  labelText: 'Contact Value',
                  hintText: 'Phone/Email/Username',
                  prefixIcon: const Icon(Icons.contact_page),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter contact value';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Notes
              TextFormField(
                controller: _notesController,
                decoration: InputDecoration(
                  labelText: 'Notes (Optional)',
                  prefixIcon: const Icon(Icons.note),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 24),

              // Save Button
              ElevatedButton(
                onPressed: _isLoading ? null : _saveContact,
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
                        widget.contact == null
                            ? 'Add Contact'
                            : 'Update Contact',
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
