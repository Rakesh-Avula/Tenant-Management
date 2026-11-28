import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:file_picker/file_picker.dart';
import 'package:go_router/go_router.dart';
import 'package:tennent_management/theme/app_theme.dart';

class AddHouseScreen extends StatefulWidget {
  const AddHouseScreen({super.key});

  @override
  State<AddHouseScreen> createState() => _AddHouseScreenState();
}

class _AddHouseScreenState extends State<AddHouseScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _houseNameController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final List<Map<String, dynamic>> _houseImages = [];
  bool _isLoading = false;

  @override
  void dispose() {
    _houseNameController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  /// Pick multiple images for the house
  Future<void> _pickHouseImages() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: true,
      withData: true,
    );

    if (result != null) {
      setState(() {
        _houseImages.addAll(result.files.map((file) => {
              'fileBytes': file.bytes,
              'fileName': file.name,
              'uploadProgress': 0.0,
            }));
      });
    }
  }

  /// Remove an image from the pick list
  void _removeImage(int index) {
    setState(() {
      _houseImages.removeAt(index);
    });
  }

  /// Save the house to Firestore with graceful storage fallback
  Future<void> _saveHouse() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    bool quotaExceeded = false;

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('User is not signed in');
      }
      final userId = user.uid;
      final houseDoc = FirebaseFirestore.instance.collection('houses').doc();
      final List<String> houseImageUrls = [];

      // Try uploading house images with graceful error handling
      for (var image in _houseImages) {
        try {
          final imageUrl = await _uploadImage(
            'house_images/${houseDoc.id}/${image['fileName']}',
            image,
          );
          houseImageUrls.add(imageUrl);
        } catch (storageError) {
          debugPrint('Storage error: $storageError');
          quotaExceeded = true;
          // Retain the user's actual picked photo via Base64 data URL
          if (image['fileBytes'] != null) {
            final b64 =
                'data:image/jpeg;base64,${base64Encode(image['fileBytes'])}';
            houseImageUrls.add(b64);
          } else {
            houseImageUrls.add(
              'https://images.unsplash.com/photo-1568605117036-5fe5e7bab0b7?w=800&auto=format&fit=crop&q=60',
            );
          }
        }
      }

      // Save house data to Firestore
      await houseDoc.set({
        'ownerId': userId,
        'name': _houseNameController.text.trim(),
        'address': _addressController.text.trim(),
        'imageUrls': houseImageUrls,
        'createdAt': FieldValue.serverTimestamp(),
        'flats': [],
      });

      if (mounted) {
        if (quotaExceeded) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: const [
                  Icon(Icons.check_circle_outline, color: Colors.white),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'House saved with your property photo! (To enable cloud storage, publish rules in Firebase Storage Console)',
                    ),
                  ),
                ],
              ),
              backgroundColor: AppColors.accentTeal,
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 5),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: const [
                  Icon(Icons.check_circle_outline, color: Colors.white),
                  SizedBox(width: 12),
                  Text('House created successfully!'),
                ],
              ),
              backgroundColor: AppColors.accentTeal,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        context.go('/owner-dashboard');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save house: $e'),
            backgroundColor: AppColors.accentRose,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Upload a single image to Firebase Storage
  Future<String> _uploadImage(String path, Map<String, dynamic> image) async {
    final storageRef = FirebaseStorage.instance.ref().child(path);

    final uploadTask = storageRef.putData(
      image['fileBytes'],
      SettableMetadata(contentType: 'image/jpeg'),
    );

    final snapshot = await uploadTask.whenComplete(() => {});
    return await snapshot.ref.getDownloadURL();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back to Dashboard',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/owner-dashboard');
            }
          },
        ),
        title: const Text('Register New Property'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: AppColors.border, height: 1),
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Card(
              elevation: 0,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: const BorderSide(color: AppColors.border),
              ),
              child: Padding(
                padding: const EdgeInsets.all(28.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.add_home_work_rounded,
                              color: AppColors.primary,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text(
                                'Property Details',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                'Enter name, location, and upload property photos',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // House Name
                      const Text(
                        'Property / House Name',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _houseNameController,
                        decoration: const InputDecoration(
                          hintText: 'e.g. Prestige Heights, Sunshine Residency',
                          prefixIcon: Icon(Icons.apartment_rounded,
                              size: 20, color: AppColors.textMuted),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter a property name';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 20),

                      // Address
                      const Text(
                        'Full Address',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _addressController,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          hintText: 'Street, Sector, City, State, PIN',
                          prefixIcon: Icon(Icons.place_outlined,
                              size: 20, color: AppColors.textMuted),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter the property address';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 24),

                      // Images section
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Property Photos',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: _pickHouseImages,
                            icon: const Icon(Icons.add_photo_alternate_outlined,
                                size: 16),
                            label: const Text('Add Photos',
                                style: TextStyle(fontSize: 12)),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // Image List / Preview
                      if (_houseImages.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceSecondary,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            children: _houseImages.asMap().entries.map((entry) {
                              final index = entry.key;
                              final image = entry.value;
                              return Padding(
                                padding: const EdgeInsets.symmetric(vertical: 4),
                                child: Row(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: image['fileBytes'] != null
                                          ? Image.memory(
                                              image['fileBytes'],
                                              width: 44,
                                              height: 44,
                                              fit: BoxFit.cover,
                                            )
                                          : Container(
                                              width: 44,
                                              height: 44,
                                              color: Colors.grey.shade300,
                                              child: const Icon(Icons.image),
                                            ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        image['fileName'] ?? 'Image',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Remove',
                                      icon: const Icon(Icons.close_rounded,
                                          size: 18, color: AppColors.accentRose),
                                      onPressed: () => _removeImage(index),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        )
                      else
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceSecondary,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: AppColors.border,
                                style: BorderStyle.solid),
                          ),
                          child: const Center(
                            child: Text(
                              'Optional: Click "Add Photos" to attach property images',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: 32),

                      // Submit Button
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _saveHouse,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor:
                                        AlwaysStoppedAnimation<Color>(
                                            Colors.white),
                                  ),
                                )
                              : const Text(
                                  'Save Property',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
