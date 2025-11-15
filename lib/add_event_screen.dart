import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:untitled/event.dart';

class AddEventScreen extends StatefulWidget {
  const AddEventScreen({super.key});

  @override
  State<AddEventScreen> createState() => _AddEventScreenState();
}

class _AddEventScreenState extends State<AddEventScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _locationController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  final _categoryController = TextEditingController();
  DateTime? _selectedDate;
  String? _selectedRegion;
  XFile? _imageXFile;
  bool _isLoading = false;

  final List<String> _regions = [
    'Pomurska', 'Podravska', 'Koroška', 'Savinjska', 'Zasavska', 'Posavska',
    'Jugovzhodna Slovenija', 'Osrednjeslovenska', 'Gorenjska', 'Primorsko-notranjska',
    'Goriška', 'Obalno-kraška'
  ];

  Future<void> _pickImage() async {
    final pickedImage = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 50, maxWidth: 150);
    if (pickedImage == null) return;
    setState(() {
      _imageXFile = pickedImage;
    });
  }

  Future<void> _presentDatePicker() async {
    final now = DateTime.now();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: now,
      lastDate: DateTime(now.year + 10, now.month, now.day),
    );
    setState(() {
      _selectedDate = pickedDate;
    });
  }

  void _submitEvent() async {
    final isValid = _formKey.currentState!.validate();
    if (!isValid || _selectedDate == null || _selectedRegion == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please fill all fields.')));
      return;
    }

    setState(() { _isLoading = true; });

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('User not logged in');

      final userRef = FirebaseDatabase.instance.ref('users/${user.uid}');
      final userSnapshot = await userRef.get();
      final userData = Map<String, dynamic>.from(userSnapshot.value as Map);
      final organizerName = '${userData['firstName'] ?? ''} ${userData['lastName'] ?? ''}';

      String? imageUrl;
      if (_imageXFile != null) {
        final storageRef = FirebaseStorage.instance.ref().child('event_images').child('${user.uid}-${DateTime.now().toIso8601String()}.jpg');
        await storageRef.putData(await _imageXFile!.readAsBytes());
        imageUrl = await storageRef.getDownloadURL();
      }

      await FirebaseDatabase.instance.ref('events').push().set({
        'title': _titleController.text,
        'location': _locationController.text,
        'description': _descriptionController.text,
        'date': _selectedDate!.toIso8601String(),
        'region': _selectedRegion!,
        'organizerName': organizerName,
        'organizerId': user.uid,
        'imageUrl': imageUrl,
        'price': _priceController.text, // SPREMEMBA: Shranimo kot besedilo
        'category': _categoryController.text,
      });

      if (mounted) Navigator.of(context).pop();

    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to add event: ${e.toString()}')));
      }
    } finally {
      if (mounted) setState(() { _isLoading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add New Event')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              children: [
                TextFormField(controller: _titleController, decoration: const InputDecoration(labelText: 'Title'), validator: (v) => v!.isEmpty ? 'Enter a title' : null),
                TextFormField(controller: _categoryController, decoration: const InputDecoration(labelText: 'Category (e.g., concert, party)'), validator: (v) => v!.isEmpty ? 'Enter a category' : null),
                // SPREMEMBA: Tipkovnica je sedaj tekstovna in labela je posodobljena
                TextFormField(controller: _priceController, decoration: const InputDecoration(labelText: 'Price (e.g., 25 or 20-25)'), keyboardType: TextInputType.text, validator: (v) => v!.isEmpty ? 'Enter a price' : null),
                TextFormField(controller: _descriptionController, decoration: const InputDecoration(labelText: 'Description'), maxLines: 3, validator: (v) => v!.isEmpty ? 'Enter a description' : null),
                TextFormField(controller: _locationController, decoration: const InputDecoration(labelText: 'Location'), validator: (v) => v!.isEmpty ? 'Enter a location' : null),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      width: 100, height: 100, margin: const EdgeInsets.only(right: 10),
                      decoration: BoxDecoration(border: Border.all(width: 1, color: Colors.grey)),
                      child: _imageXFile != null
                          ? (kIsWeb
                              ? Image.network(_imageXFile!.path, fit: BoxFit.cover)
                              : Image.file(File(_imageXFile!.path), fit: BoxFit.cover))
                          : const Center(child: Text('No Image')),
                    ),
                    Expanded(
                      child: TextButton.icon(
                        icon: const Icon(Icons.image), label: const Text('Select Image'),
                        onPressed: _pickImage,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(value: _selectedRegion, hint: const Text('Select Region'), onChanged: (v) => setState(() => _selectedRegion = v), items: _regions.map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(), validator: (v) => v == null ? 'Select a region' : null),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(child: Text(_selectedDate == null ? 'No date chosen!' : 'Date: ${_selectedDate!.toLocal()}'.split(' ')[0])),
                    TextButton(onPressed: _presentDatePicker, child: const Text('Choose Date')),
                  ],
                ),
                const SizedBox(height: 20),
                if (_isLoading) const CircularProgressIndicator() else ElevatedButton(onPressed: _submitEvent, child: const Text('Add Event')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
