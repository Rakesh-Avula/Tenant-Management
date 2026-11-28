import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';

class ManageFlatsScreen extends StatefulWidget {
  final String houseId;

  const ManageFlatsScreen({required this.houseId, super.key});

  @override
  State<ManageFlatsScreen> createState() => _ManageFlatsScreenState();
}

class _ManageFlatsScreenState extends State<ManageFlatsScreen> {
  bool _isLoading = true;
  List<DocumentSnapshot> _flats = [];

  @override
  void initState() {
    super.initState();
    _fetchFlats();
  }

  /// Fetch flats for the selected house
  Future<void> _fetchFlats() async {
    setState(() => _isLoading = true);

    try {
      // Debug: Log the houseId being used
      debugPrint('Fetching flats for houseId: ${widget.houseId}');

      final flatsSnapshot = await FirebaseFirestore.instance
          .collection('houses')
          .doc(widget.houseId)
          .collection('flats')
          .get();

      if (flatsSnapshot.docs.isNotEmpty) {
        debugPrint('Flats fetched successfully: ${flatsSnapshot.docs.length}');
      } else {
        debugPrint('No flats found for this house.');
      }

      setState(() {
        _flats = flatsSnapshot.docs;
      });
    } catch (e) {
      debugPrint('Error fetching flats: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to fetch flats: $e')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  /// Delete a flat and its images
  Future<void> _deleteFlat(String flatId) async {
    final bool? confirm = await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete Flat'),
          content: const Text('Are you sure you want to delete this flat?'),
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
        debugPrint('Deleting flat with ID: $flatId');
        await FirebaseFirestore.instance
            .collection('houses')
            .doc(widget.houseId)
            .collection('flats')
            .doc(flatId)
            .delete();

        final storageRef = FirebaseStorage.instance
            .ref()
            .child('flat_images/${widget.houseId}/$flatId');
        await storageRef.listAll().then((result) {
          for (var file in result.items) {
            file.delete();
          }
        });

        await _fetchFlats();

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Flat deleted successfully!')),
        );
      } catch (e) {
        debugPrint('Error deleting flat: $e');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to delete flat: $e')),
        );
      }
    }
  }

  /// Navigate to the Add Flat Screen
  void _addFlat() {
    context.go('/add-flat/${widget.houseId}');
  }

  /// Navigate to the Edit Flat Screen
  void _editFlat(String flatId) {
    context.go('/edit-flat/${widget.houseId}/$flatId');
  }

  /// Navigate to the assign tenant to Flat Screen
  void _assignTenant(String flatId) {
    context.go('/assign-tenant/${widget.houseId}/$flatId');
  }

  /// Navigate to the Roommate Split Engine
  void _openRoommateSplit(String flatId) {
    context.go('/roommate-split/${widget.houseId}/$flatId');
  }

  /// Navigate to Move-In/Out Inspection Audit
  void _openInspection(String flatId) {
    context.go('/inspection/${widget.houseId}/$flatId');
  }

  /// Navigate to Sub-Meter Utility Calculator
  void _openUtilityCalculator(String flatId) {
    context.go('/utility-calculator/${widget.houseId}/$flatId');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back to Houses',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/view-houses');
            }
          },
        ),
        title: const Text('Manage Flats'),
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
          : _flats.isEmpty
              ? const Center(
                  child: Text(
                    'No flats found. Add a flat to manage them here.',
                    style: TextStyle(fontSize: 18, color: Colors.blueAccent),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16.0),
                  itemCount: _flats.length,
                  itemBuilder: (context, index) {
                    final flat = _flats[index];
                    return Card(
                      elevation: 5,
                      margin: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Flat: ${flat['flatNumber'] ?? 'Unnamed Flat'}',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.blueAccent,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Rent: ₹${flat['rent'] ?? 0.0}',
                              style: const TextStyle(fontSize: 16),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              flat['description'] ?? 'No description available',
                              style: const TextStyle(fontSize: 16),
                            ),
                            const SizedBox(height: 16),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                ElevatedButton.icon(
                                  onPressed: () => _openRoommateSplit(flat.id),
                                  icon: const Icon(Icons.people_alt_rounded, size: 16),
                                  label: const Text('Roommate Split'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF4F46E5),
                                    foregroundColor: Colors.white,
                                  ),
                                ),
                                ElevatedButton.icon(
                                  onPressed: () => _openInspection(flat.id),
                                  icon: const Icon(Icons.verified_rounded, size: 16),
                                  label: const Text('Inspection Audit'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF047857),
                                    foregroundColor: Colors.white,
                                  ),
                                ),
                                ElevatedButton.icon(
                                  onPressed: () => _openUtilityCalculator(flat.id),
                                  icon: const Icon(Icons.bolt_rounded, size: 16),
                                  label: const Text('Utility Calculator'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFFD97706),
                                    foregroundColor: Colors.white,
                                  ),
                                ),
                                ElevatedButton.icon(
                                  onPressed: () => _assignTenant(flat.id),
                                  icon: const Icon(Icons.person, size: 16),
                                  label: const Text('Assign Tenant'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.blueAccent,
                                    foregroundColor: Colors.white,
                                  ),
                                ),
                                ElevatedButton.icon(
                                  onPressed: () => _editFlat(flat.id),
                                  icon: const Icon(Icons.edit, size: 16),
                                  label: const Text('Edit'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.blueAccent,
                                    foregroundColor: Colors.white,
                                  ),
                                ),
                                ElevatedButton.icon(
                                  onPressed: () => _deleteFlat(flat.id),
                                  icon: const Icon(Icons.delete, size: 16),
                                  label: const Text('Delete'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.redAccent,
                                    foregroundColor: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addFlat,
        backgroundColor: Colors.blueAccent,
        child: const Icon(Icons.add),
      ),
    );
  }
}
