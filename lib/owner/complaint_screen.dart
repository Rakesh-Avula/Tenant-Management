import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:tennent_management/services/ai_maintenance_service.dart';
import 'package:tennent_management/theme/app_theme.dart';

class OwnerComplaintScreen extends StatefulWidget {
  const OwnerComplaintScreen({super.key});

  @override
  State<OwnerComplaintScreen> createState() => _OwnerComplaintScreenState();
}

class _OwnerComplaintScreenState extends State<OwnerComplaintScreen> {
  String _selectedFilter = 'All';
  final List<String> _statuses = ['All', 'Pending', 'In Progress', 'Resolved'];
  final String _userId = FirebaseAuth.instance.currentUser?.uid ?? '';

  Future<List<Map<String, dynamic>>> _fetchComplaints() async {
    try {
      if (_userId.isEmpty) return [];

      // Step 1: Fetch all tenants assigned to the owner
      final tenantSnapshot = await FirebaseFirestore.instance
          .collection('tenants')
          .where('ownerId', isEqualTo: _userId)
          .get();

      final tenantIds = tenantSnapshot.docs.map((doc) => doc.id).toList();

      if (tenantIds.isEmpty) return [];

      // Step 2: Fetch complaints raised by these tenants
      // Firestore 'whereIn' supports up to 30 elements
      final safeTenantIds = tenantIds.take(30).toList();
      final complaintsSnapshot = await FirebaseFirestore.instance
          .collection('complaints')
          .where('tenantId', whereIn: safeTenantIds)
          .get();

      return complaintsSnapshot.docs
          .map((doc) => {...doc.data(), 'id': doc.id})
          .toList();
    } catch (e) {
      debugPrint('Error fetching complaints: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>?> _fetchComplaintDetails(String tenantId) async {
    try {
      final tenantSnapshot = await FirebaseFirestore.instance
          .collection('tenants')
          .doc(tenantId)
          .get();

      if (!tenantSnapshot.exists) return null;

      final tenantData = tenantSnapshot.data()!;
      final houseId = tenantData['houseId'];
      final flatId = tenantData['flatId'];

      String houseName = 'Unknown House';
      String flatNumber = 'N/A';

      if (houseId != null) {
        final houseSnapshot = await FirebaseFirestore.instance
            .collection('houses')
            .doc(houseId)
            .get();
        if (houseSnapshot.exists) {
          houseName = houseSnapshot.data()?['name'] ?? houseName;
        }

        if (flatId != null) {
          final flatSnapshot = await FirebaseFirestore.instance
              .collection('houses')
              .doc(houseId)
              .collection('flats')
              .doc(flatId)
              .get();
          if (flatSnapshot.exists) {
            flatNumber = flatSnapshot.data()?['flatNumber'] ?? flatNumber;
          }
        }
      }

      return {
        'tenantName': tenantData['name'] ?? 'Unnamed Tenant',
        'tenantPhone': tenantData['phone'] ?? 'No phone',
        'houseName': houseName,
        'flatNumber': flatNumber,
      };
    } catch (e) {
      debugPrint('Error fetching complaint details: $e');
      return null;
    }
  }

  Future<void> _updateComplaintStatus(String complaintId, String newStatus) async {
    try {
      await FirebaseFirestore.instance
          .collection('complaints')
          .doc(complaintId)
          .update({'status': newStatus});

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Status updated to $newStatus'),
            backgroundColor: AppColors.accentTeal,
            behavior: SnackBarBehavior.floating,
          ),
        );
        setState(() {});
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update: $e'),
            backgroundColor: AppColors.accentRose,
          ),
        );
      }
    }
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
        title: const Text('Tenant Complaints Desk'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: AppColors.border, height: 1),
        ),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _fetchComplaints(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final complaints = snapshot.data ?? [];

          final filteredComplaints = _selectedFilter == 'All'
              ? complaints
              : complaints
                  .where((c) => (c['status'] ?? 'Pending') == _selectedFilter)
                  .toList();

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Filter Chips Header
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 16),
                    child: Wrap(
                      spacing: 8,
                      children: _statuses.map((status) {
                        final isSelected = _selectedFilter == status;
                        return ChoiceChip(
                          label: Text(status),
                          selected: isSelected,
                          onSelected: (selected) {
                            if (selected) {
                              setState(() => _selectedFilter = status);
                            }
                          },
                          selectedColor: AppColors.primary,
                          labelStyle: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : AppColors.textSecondary,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            fontSize: 12,
                          ),
                        );
                      }).toList(),
                    ),
                  ),

                  // Content
                  Expanded(
                    child: filteredComplaints.isEmpty
                        ? _buildEmptyState()
                        : ListView.separated(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 8),
                            itemCount: filteredComplaints.length,
                            separatorBuilder: (context, index) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final complaint = filteredComplaints[index];
                              return _buildComplaintCard(complaint);
                            },
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildComplaintCard(Map<String, dynamic> complaint) {
    final title = complaint['title'] ?? 'Ticket';
    final desc = complaint['description'] ?? 'No description provided';
    final category = complaint['category'] ?? 'Maintenance';
    final status = complaint['status'] ?? 'Pending';
    final isResolved = status == 'Resolved';

    // Retrieve stored AI diagnosis or generate on the fly
    final MaintenanceDiagnosis diag = complaint['aiDiagnosis'] != null
        ? MaintenanceDiagnosis.fromMap(
            Map<String, dynamic>.from(complaint['aiDiagnosis']))
        : AIMaintenanceService.diagnose(
            title: title,
            description: desc,
            category: category,
          );

    return FutureBuilder<Map<String, dynamic>?>(
      future: _fetchComplaintDetails(complaint['tenantId']),
      builder: (context, detailsSnap) {
        final details = detailsSnap.data;
        final tenantName = details?['tenantName'] ?? 'Resident';
        final tenantPhone = details?['tenantPhone'] ?? 'N/A';
        final houseName = details?['houseName'] ?? 'Property';
        final flatNum = details?['flatNumber'] ?? 'N/A';

        Color badgeColor = AppColors.primary;
        Color badgeBg = AppColors.primaryLight;
        if (diag.severity == 'Emergency') {
          badgeColor = AppColors.accentRose;
          badgeBg = const Color(0xFFFFE4E6);
        } else if (diag.severity == 'High') {
          badgeColor = AppColors.accentAmber;
          badgeBg = const Color(0xFFFEF3C7);
        }

        return Card(
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppColors.border),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              title,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: badgeBg,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              diag.severity,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: badgeColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: isResolved
                            ? const Color(0xFFCCFBF1)
                            : const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        status,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: isResolved
                              ? AppColors.accentTeal
                              : AppColors.accentAmber,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  desc,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),

                // Location & Resident Banner
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSecondary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.home_outlined,
                          size: 16, color: AppColors.textMuted),
                      const SizedBox(width: 6),
                      Text(
                        '$houseName (Flat $flatNum)',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      const Icon(Icons.person_outline,
                          size: 16, color: AppColors.textMuted),
                      const SizedBox(width: 6),
                      Text(
                        '$tenantName ($tenantPhone)',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // AI Smart Triage Box
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.auto_awesome,
                              color: Color(0xFF7C3AED), size: 16),
                          const SizedBox(width: 6),
                          const Text(
                            'AI Smart Diagnosis & Benchmark',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF6D28D9),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            'Est: ${diag.estimatedCostRange}',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.accentTeal,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Root Cause: ${diag.likelyCause}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Pro: ${diag.specialistType} • Time: ${diag.estimatedDuration}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Action Buttons
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Copy Work Order
                    OutlinedButton.icon(
                      onPressed: () {
                        final workOrder = diag.formatJobCard(
                          ticketTitle: title,
                          houseName: houseName,
                          flatNumber: flatNum,
                          tenantName: tenantName,
                          tenantPhone: tenantPhone,
                        );
                        Clipboard.setData(ClipboardData(text: workOrder));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Row(
                              children: const [
                                Icon(Icons.content_copy_rounded,
                                    color: Colors.white, size: 18),
                                SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Work order copied! Ready to paste into WhatsApp for your technician.',
                                  ),
                                ),
                              ],
                            ),
                            backgroundColor: AppColors.primary,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      icon: const Icon(Icons.share_outlined, size: 15),
                      label: const Text('Copy Dispatch Order',
                          style: TextStyle(fontSize: 11)),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 8),
                      ),
                    ),

                    Row(
                      children: [
                        if (!isResolved) ...[
                          OutlinedButton(
                            onPressed: () => _updateComplaintStatus(
                                complaint['id'], 'In Progress'),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                            ),
                            child: const Text('In Progress',
                                style: TextStyle(fontSize: 12)),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: () => _updateComplaintStatus(
                                complaint['id'], 'Resolved'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.accentTeal,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 8),
                            ),
                            child: const Text('Mark Resolved',
                                style: TextStyle(fontSize: 12)),
                          ),
                        ] else
                          OutlinedButton(
                            onPressed: () => _updateComplaintStatus(
                                complaint['id'], 'In Progress'),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                            ),
                            child: const Text('Reopen Ticket',
                                style: TextStyle(fontSize: 11)),
                          ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: AppColors.surfaceSecondary,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.verified_outlined,
                size: 40,
                color: AppColors.accentTeal,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'No complaints in this category',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Any issues reported by your tenants will appear here.',
              style: TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}
