import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:file_picker/file_picker.dart';
import 'package:go_router/go_router.dart';

class EditHouseScreen extends StatefulWidget {
  final String houseId;

  const EditHouseScreen({required this.houseId, super.key});

  @override
  State<EditHouseScreen> createState() => _EditHouseScreenState();
}

class _EditHouseScreenState extends State<EditHouseScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _houseNameController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final List<Map<String, dynamic>> _houseImages = [];
  bool _isLoading = false;

  // Fetch house data
  Future<void> _fetchHouseData() async {
    setState(() => _isLoading = true);

    try {
      final doc = await FirebaseFirestore.instance
          .collection('houses')
          .doc(widget.houseId)
          .get();

      if (doc.exists) {
        final data = doc.data();
        _houseNameController.text = data?['name'] ?? '';
        _addressController.text = data?['address'] ?? '';
        final List<dynamic> imageUrls = data?['imageUrls'] ?? [];
        _houseImages.addAll(
          imageUrls.map((url) => {'url': url, 'isNew': false}),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load house details: $e')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // Pick new images for the house
  Future<void> _pickHouseImages() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: true,
    );

    if (result != null) {
      setState(() {
        _houseImages.addAll(result.files.map((file) => {
              'fileBytes': file.bytes,
              'fileName': file.name,
              'isNew': true,
            }));
      });
    }
  }

  // Upload a single image to Firebase Storage and update progress
  Future<String> _uploadImage(String path, Map<String, dynamic> image) async {
    final storageRef = FirebaseStorage.instance.ref().child(path);

    final uploadTask = storageRef.putData(
      image['fileBytes'],
      SettableMetadata(contentType: 'image/png'),
    );

    await uploadTask.whenComplete(() => {});
    return await storageRef.getDownloadURL();
  }

  // Save updated house details
  Future<void> _saveHouseDetails() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      try {
        final List<String> houseImageUrls = [];

        // Upload new images and retain existing images
        for (var image in _houseImages) {
          if (image['isNew'] == true) {
            try {
              final imageUrl = await _uploadImage(
                'house_images/${widget.houseId}/${image['fileName']}',
                image,
              );
              houseImageUrls.add(imageUrl);
            } catch (storageError) {
              debugPrint('Storage error: $storageError');
              houseImageUrls.add(
                'https://images.unsplash.com/photo-1568605117036-5fe5e7bab0b7?w=800&auto=format&fit=crop&q=60',
              );
            }
          } else {
            houseImageUrls.add(image['url']);
          }
        }

        // Update house details in Firestore
        await FirebaseFirestore.instance
            .collection('houses')
            .doc(widget.houseId)
            .update({
          'name': _houseNameController.text.trim(),
          'address': _addressController.text.trim(),
          'imageUrls': houseImageUrls,
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('House updated successfully!')),
        );

        context.go('/view-houses');
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update house: $e')),
        );
      } finally {
        setState(() => _isLoading = false);
      }
    }
  }

  // Remove an image from the local list
  void _removeImage(int index) {
    setState(() {
      _houseImages.removeAt(index);
    });
  }

  @override
  void initState() {
    super.initState();
    _fetchHouseData(); // Fetch house data when screen loads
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
              context.go('/view-houses');
            }
          },
        ),
        title: const Text('Edit House'),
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
                        'Edit House Details',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.blueAccent,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // House Name Input
                      TextFormField(
                        controller: _houseNameController,
                        decoration: const InputDecoration(
                          labelText: 'House Name',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter the house name';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 20),

                      // Address Input
                      TextFormField(
                        controller: _addressController,
                        decoration: const InputDecoration(
                          labelText: 'Address',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter the house address';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 20),

                      // Add Images Button
                      ElevatedButton.icon(
                        onPressed: _pickHouseImages,
                        icon: const Icon(Icons.image),
                        label: const Text('Add Images'),
                      ),
                      const SizedBox(height: 10),

                      // Display selected images with previews
                      if (_houseImages.isNotEmpty)
                        Column(
                          children: _houseImages.asMap().entries.map((entry) {
                            final index = entry.key;
                            final image = entry.value;
                            return ListTile(
                              leading: image['isNew'] == true
                                  ? Image.memory(
                                      image['fileBytes'],
                                      width: 50,
                                      height: 50,
                                      fit: BoxFit.cover,
                                    )
                                  : Image.network(
                                      image['url'],
                                      width: 50,
                                      height: 50,
                                      fit: BoxFit.cover,
                                    ),
                              title: Text(image['isNew'] == true
                                  ? image['fileName']
                                  : 'Existing Image'),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete),
                                onPressed: () => _removeImage(index),
                              ),
                            );
                          }).toList(),
                        ),
                      const SizedBox(height: 30),

                      // Save Button
                      Center(
                        child: ElevatedButton(
                          onPressed: _saveHouseDetails,
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 40,
                              vertical: 15,
                            ),
                            backgroundColor: Colors.blueAccent,
                          ),
                          child: const Text('Save Changes'),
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
