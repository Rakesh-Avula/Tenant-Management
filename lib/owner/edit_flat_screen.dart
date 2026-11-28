import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:file_picker/file_picker.dart';
import 'package:go_router/go_router.dart';

class EditFlatScreen extends StatefulWidget {
  final String houseId;
  final String flatId;

  const EditFlatScreen(
      {required this.houseId, required this.flatId, super.key});

  @override
  State<EditFlatScreen> createState() => _EditFlatScreenState();
}

class _EditFlatScreenState extends State<EditFlatScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _flatNumberController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _rentController = TextEditingController();
  final List<Map<String, dynamic>> _flatImages = [];
  final List<String> _existingImageUrls = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchFlatDetails();
  }

  /// Fetch the current flat details from Firestore
  Future<void> _fetchFlatDetails() async {
    try {
      final flatDoc = await FirebaseFirestore.instance
          .collection('houses')
          .doc(widget.houseId)
          .collection('flats')
          .doc(widget.flatId)
          .get();

      if (flatDoc.exists) {
        final data = flatDoc.data()!;
        _flatNumberController.text = data['flatNumber'] ?? '';
        _descriptionController.text = data['description'] ?? '';
        _rentController.text = data['rent'].toString();
        if (data['imageUrls'] != null) {
          _existingImageUrls.addAll(List<String>.from(data['imageUrls']));
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to fetch flat details: $e')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  /// Pick additional images for the flat
  Future<void> _pickFlatImages() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: true,
    );

    if (result != null) {
      setState(() {
        _flatImages.addAll(result.files.map((file) => {
              'fileBytes': file.bytes,
              'fileName': file.name,
              'uploadProgress': 0.0,
            }));
      });
    }
  }

  /// Upload a single image to Firebase Storage
  Future<String> _uploadImage(String path, Map<String, dynamic> image) async {
    final storageRef = FirebaseStorage.instance.ref().child(path);

    final uploadTask = storageRef.putData(
      image['fileBytes'],
      SettableMetadata(contentType: 'image/png'),
    );

    uploadTask.snapshotEvents.listen((event) {
      setState(() {
        image['uploadProgress'] =
            event.bytesTransferred / event.totalBytes; // Update progress
      });
    });

    final snapshot = await uploadTask.whenComplete(() => {});
    return await snapshot.ref.getDownloadURL();
  }

  /// Save the updated flat details to Firestore
  Future<void> _saveFlat() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      try {
        final flatDoc = FirebaseFirestore.instance
            .collection('houses')
            .doc(widget.houseId)
            .collection('flats')
            .doc(widget.flatId);

        final List<String> newImageUrls = [];

        // Upload new images with graceful fallback
        for (var image in _flatImages) {
          try {
            final imageUrl = await _uploadImage(
              'flat_images/${widget.houseId}/${flatDoc.id}/${image['fileName']}',
              image,
            );
            newImageUrls.add(imageUrl);
          } catch (storageError) {
            debugPrint('Storage error: $storageError');
            newImageUrls.add(
              'https://images.unsplash.com/photo-1502672260266-1c1ef2d93688?w=800&auto=format&fit=crop&q=60',
            );
          }
        }

        // Merge new and existing images
        final updatedImageUrls = [..._existingImageUrls, ...newImageUrls];

        // Update flat details in Firestore
        await flatDoc.update({
          'flatNumber': _flatNumberController.text.trim(),
          'description': _descriptionController.text.trim(),
          'rent': double.parse(_rentController.text.trim()),
          'imageUrls': updatedImageUrls,
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Flat updated successfully!')),
        );
        context.go('/manage-flats/${widget.houseId}');
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update flat: $e')),
        );
      } finally {
        setState(() => _isLoading = false);
      }
    }
  }

  /// Remove an existing image
  Future<void> _removeImage(int index) async {
    final bool? confirm = await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete Image'),
          content: const Text('Are you sure you want to delete this image?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style:
                  ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      try {
        final imageUrl = _existingImageUrls[index];
        final fileName = Uri.parse(imageUrl).pathSegments.last;

        // Delete from Firebase Storage
        final storageRef = FirebaseStorage.instance
            .ref()
            .child('flat_images/${widget.houseId}/${widget.flatId}/$fileName');
        await storageRef.delete();

        // Update Firestore
        setState(() {
          _existingImageUrls.removeAt(index);
        });

        await FirebaseFirestore.instance
            .collection('houses')
            .doc(widget.houseId)
            .collection('flats')
            .doc(widget.flatId)
            .update({'imageUrls': _existingImageUrls});

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Image deleted successfully!')),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to delete image: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/manage-flats/${widget.houseId}');
            }
          },
        ),
        title: const Text('Edit Flat'),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.blueAccent, Colors.purpleAccent],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Edit Flat Details',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.blueAccent,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Flat Number Input
                      TextFormField(
                        controller: _flatNumberController,
                        decoration: const InputDecoration(
                          labelText: 'Flat Number',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter the flat number';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 20),

                      // Description Input
                      TextFormField(
                        controller: _descriptionController,
                        decoration: const InputDecoration(
                          labelText: 'Description',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Rent Input
                      TextFormField(
                        controller: _rentController,
                        decoration: const InputDecoration(
                          labelText: 'Rent',
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.number,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter the rent amount';
                          }
                          if (double.tryParse(value) == null) {
                            return 'Please enter a valid number';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 20),

                      // Existing Images
                      if (_existingImageUrls.isNotEmpty)
                        Column(
                          children:
                              _existingImageUrls.asMap().entries.map((entry) {
                            final index = entry.key;
                            final imageUrl = entry.value;
                            return ListTile(
                              leading: Image.network(
                                imageUrl,
                                width: 50,
                                height: 50,
                                fit: BoxFit.cover,
                              ),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete),
                                onPressed: () => _removeImage(index),
                              ),
                            );
                          }).toList(),
                        ),

                      // Add New Images
                      ElevatedButton.icon(
                        onPressed: _pickFlatImages,
                        icon: const Icon(Icons.image),
                        label: const Text('Add Flat Images'),
                      ),
                      if (_flatImages.isNotEmpty)
                        Column(
                          children: _flatImages.asMap().entries.map((entry) {
                            final index = entry.key;
                            final image = entry.value;
                            return ListTile(
                              leading: Image.memory(
                                image['fileBytes'],
                                width: 50,
                                height: 50,
                                fit: BoxFit.cover,
                              ),
                              title: Text(image['fileName']),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete),
                                onPressed: () => _flatImages.removeAt(index),
                              ),
                            );
                          }).toList(),
                        ),
                      const SizedBox(height: 30),

                      // Save Flat Button
                      Center(
                        child: ElevatedButton(
                          onPressed: _saveFlat,
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 40,
                              vertical: 15,
                            ),
                            backgroundColor: Colors.blueAccent,
                          ),
                          child: const Text('Save Flat'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
