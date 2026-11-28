import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:tennent_management/services/hra_receipt_service.dart';
import 'package:tennent_management/tenant/hra_receipt_dialog.dart';
import 'package:tennent_management/theme/app_theme.dart';

class RoommateShareItem {
  String id;
  String name;
  String phone;
  String roomDescription;
  double shareAmount;
  bool isPaid;
  String transactionId;

  RoommateShareItem({
    required this.id,
    required this.name,
    required this.phone,
    required this.roomDescription,
    required this.shareAmount,
    this.isPaid = false,
    this.transactionId = '',
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'phone': phone,
        'roomDescription': roomDescription,
        'shareAmount': shareAmount,
        'isPaid': isPaid,
        'transactionId': transactionId,
      };

  factory RoommateShareItem.fromMap(Map<String, dynamic> map) =>
      RoommateShareItem(
        id: map['id'] ?? DateTime.now().millisecondsSinceEpoch.toString(),
        name: map['name'] ?? '',
        phone: map['phone'] ?? '',
        roomDescription: map['roomDescription'] ?? 'Standard Room',
        shareAmount: (map['shareAmount'] is num)
            ? (map['shareAmount'] as num).toDouble()
            : double.tryParse(map['shareAmount'].toString()) ?? 0.0,
        isPaid: map['isPaid'] ?? false,
        transactionId: map['transactionId'] ?? '',
      );
}

class RoommateSplitScreen extends StatefulWidget {
  final String houseId;
  final String flatId;

  const RoommateSplitScreen({
    required this.houseId,
    required this.flatId,
    super.key,
  });

  @override
  State<RoommateSplitScreen> createState() => _RoommateSplitScreenState();
}

class _RoommateSplitScreenState extends State<RoommateSplitScreen> {
  bool _isLoading = true;
  bool _isSaving = false;
  String _houseName = 'Property';
  String _flatNumber = 'Flat';
  double _totalFlatRent = 30000.0;
  List<RoommateShareItem> _roommates = [];

  @override
  void initState() {
    super.initState();
    _loadFlatData();
  }

  Future<void> _loadFlatData() async {
    setState(() => _isLoading = true);
    try {
      final houseDoc = await FirebaseFirestore.instance
          .collection('houses')
          .doc(widget.houseId)
          .get();
      if (houseDoc.exists) {
        _houseName = houseDoc.data()?['name'] ?? 'Property';
      }

      final flatDoc = await FirebaseFirestore.instance
          .collection('houses')
          .doc(widget.houseId)
          .collection('flats')
          .doc(widget.flatId)
          .get();

      if (flatDoc.exists) {
        final flatData = flatDoc.data()!;
        _flatNumber = flatData['flatNumber']?.toString() ?? 'Flat';
        final rawRent = flatData['rent'];
        _totalFlatRent = (rawRent is num)
            ? rawRent.toDouble()
            : double.tryParse(rawRent.toString()) ?? 30000.0;

        final rawList = flatData['roommateSplits'] as List?;
        if (rawList != null && rawList.isNotEmpty) {
          _roommates = rawList
              .map((item) =>
                  RoommateShareItem.fromMap(Map<String, dynamic>.from(item)))
              .toList();
        } else {
          // Default initial 3-roommate demo split for immediate exploration
          _roommates = [
            RoommateShareItem(
              id: 'rm-1',
              name: 'Rakesh Avula',
              phone: '+91 98765 43210',
              roomDescription: 'Master Bedroom with Attached Balcony',
              shareAmount: (_totalFlatRent * 0.40).roundToDouble(),
              isPaid: true,
              transactionId: 'TXN_UPI_98231',
            ),
            RoommateShareItem(
              id: 'rm-2',
              name: 'Vikram Sen',
              phone: '+91 98111 22334',
              roomDescription: 'Bedroom 2 (Attached Bath)',
              shareAmount: (_totalFlatRent * 0.35).roundToDouble(),
              isPaid: false,
            ),
            RoommateShareItem(
              id: 'rm-3',
              name: 'Priya Sharma',
              phone: '+91 98999 55667',
              roomDescription: 'Bedroom 3 (Garden View)',
              shareAmount: (_totalFlatRent * 0.25).roundToDouble(),
              isPaid: false,
            ),
          ];
        }
      }
    } catch (e) {
      debugPrint('Error loading flat data: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  double get _currentAllocatedSum =>
      _roommates.fold(0.0, (total, rm) => total + rm.shareAmount);

  double get _unallocatedAmount => _totalFlatRent - _currentAllocatedSum;

  void _applyEqualSplit() {
    if (_roommates.isEmpty) return;
    final equalShare = (_totalFlatRent / _roommates.length).roundToDouble();
    setState(() {
      for (var rm in _roommates) {
        rm.shareAmount = equalShare;
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
            'Equal split applied: ₹${equalShare.toStringAsFixed(0)} each across ${_roommates.length} roommates.'),
        backgroundColor: AppColors.accentTeal,
      ),
    );
  }

  void _addNewRoommate() {
    setState(() {
      _roommates.add(
        RoommateShareItem(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          name: 'New Roommate ${_roommates.length + 1}',
          phone: '+91 90000 00000',
          roomDescription: 'Room ${_roommates.length + 1}',
          shareAmount: _unallocatedAmount > 0 ? _unallocatedAmount : 5000.0,
          isPaid: false,
        ),
      );
    });
  }

  Future<void> _saveSplits() async {
    setState(() => _isSaving = true);
    try {
      await FirebaseFirestore.instance
          .collection('houses')
          .doc(widget.houseId)
          .collection('flats')
          .doc(widget.flatId)
          .update({
        'roommateSplits': _roommates.map((rm) => rm.toMap()).toList(),
        'hasRoommateSplits': true,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle_rounded, color: Colors.white),
                SizedBox(width: 10),
                Text('Roommate rent splits saved successfully!'),
              ],
            ),
            backgroundColor: AppColors.accentTeal,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save splits: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _generateWhatsAppReminder(RoommateShareItem rm) {
    final message = '''
👋 Hi ${rm.name}!
This is a gentle rent reminder from your flat management for Flat $_flatNumber, $_houseName.

🏠 Room Allocated: ${rm.roomDescription}
💰 Your Monthly Share: ₹${rm.shareAmount.toStringAsFixed(0)}
📅 Status: ${rm.isPaid ? 'PAID ✅' : 'PENDING ⏳ Due this week'}

Please settle your share directly via TenantFlow digital portal or UPI to ensure timely flat rental clearance. Thank you!''';

    Clipboard.setData(ClipboardData(text: message));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.mark_chat_unread_rounded, color: Colors.white),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'WhatsApp reminder for ${rm.name} copied to clipboard!',
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF10B981),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showIndividualHraReceipt(RoommateShareItem rm) {
    final receipt = HraReceiptData(
      receiptNumber: 'TF-HRA-RM-${rm.id.substring(rm.id.length > 6 ? rm.id.length - 6 : 0).toUpperCase()}',
      monthYear: 'Current Financial Month',
      amount: rm.shareAmount,
      tenantName: '${rm.name} (Roommate Share)',
      flatNumber: '$_flatNumber (${rm.roomDescription})',
      houseName: _houseName,
      propertyAddress: '67-56/45 Gachibowli, Hyderabad, Telangana',
      landlordName: 'Suresh Reddy (Owner)',
      landlordPan: 'AAAPR6543M',
      transactionId: rm.transactionId.isNotEmpty ? rm.transactionId : 'TXN_SPLIT_PAID',
      paymentDate: DateTime.now(),
    );

    HraReceiptDialog.show(context, receipt);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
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
        title: const Text('Roommate Multi-Payer Split Engine'),
        actions: [
          IconButton(
            tooltip: 'Add Roommate',
            icon: const Icon(Icons.person_add_rounded),
            onPressed: _addNewRoommate,
          ),
          const SizedBox(width: 8),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: AppColors.border, height: 1),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 860),
                child: ListView(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                  children: [
                    // Overview & Allocation Balancer Banner
                    _buildBalancerCard(),
                    const SizedBox(height: 20),

                    // Quick Actions Bar
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Roommates & Split Ratios (${_roommates.length})',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Row(
                          children: [
                            OutlinedButton.icon(
                              onPressed: _applyEqualSplit,
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 8),
                              ),
                              icon: const Icon(Icons.balance_rounded, size: 16),
                              label: const Text('Equal Split',
                                  style: TextStyle(fontSize: 12)),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton.icon(
                              onPressed: _addNewRoommate,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 8),
                              ),
                              icon: const Icon(Icons.add, size: 16),
                              label: const Text('Add Roommate',
                                  style: TextStyle(fontSize: 12)),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Roommate Cards
                    ..._roommates.asMap().entries.map((entry) {
                      final index = entry.key;
                      final rm = entry.value;
                      return _buildRoommateCard(rm, index);
                    }),

                    const SizedBox(height: 24),

                    // Save Button
                    SizedBox(
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: _isSaving ? null : _saveSplits,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0F172A),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: _isSaving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.save_rounded, size: 18),
                        label: Text(
                          _isSaving
                              ? 'Saving Splits...'
                              : 'Save Split Configuration & Notify Roommates',
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildBalancerCard() {
    final isBalanced = (_unallocatedAmount.abs() < 1.0);
    final isOver = _unallocatedAmount < -1.0;

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isBalanced
              ? const Color(0xFF86EFAC)
              : (isOver ? const Color(0xFFFCA5A5) : const Color(0xFFFDE68A)),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.people_alt_rounded,
                            color: AppColors.primary, size: 18),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '$_houseName • Flat $_flatNumber',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Multi-Tenant Shared Living Ledger',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                ],
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: isBalanced
                      ? const Color(0xFFDCFCE7)
                      : (isOver
                          ? const Color(0xFFFEE2E2)
                          : const Color(0xFFFEF3C7)),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Icon(
                      isBalanced
                          ? Icons.check_circle_rounded
                          : (isOver
                              ? Icons.error_rounded
                              : Icons.warning_rounded),
                      size: 16,
                      color: isBalanced
                          ? const Color(0xFF15803D)
                          : (isOver
                              ? const Color(0xFFB91C1C)
                              : const Color(0xFFB45309)),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isBalanced
                          ? '100% Balanced'
                          : (isOver
                              ? 'Over by ₹${(-_unallocatedAmount).toStringAsFixed(0)}'
                              : '₹${_unallocatedAmount.toStringAsFixed(0)} Remaining'),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: isBalanced
                            ? const Color(0xFF15803D)
                            : (isOver
                                ? const Color(0xFFB91C1C)
                                : const Color(0xFFB45309)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 28),
          Row(
            children: [
              Expanded(
                child: _buildMetricItem(
                  'Total Flat Rent',
                  '₹${_totalFlatRent.toStringAsFixed(0)}',
                  AppColors.textPrimary,
                ),
              ),
              Container(width: 1, height: 40, color: AppColors.border),
              Expanded(
                child: _buildMetricItem(
                  'Allocated Sum',
                  '₹${_currentAllocatedSum.toStringAsFixed(0)}',
                  AppColors.primary,
                ),
              ),
              Container(width: 1, height: 40, color: AppColors.border),
              Expanded(
                child: _buildMetricItem(
                  'Paid Collection',
                  '₹${_roommates.where((r) => r.isPaid).fold(0.0, (s, r) => s + r.shareAmount).toStringAsFixed(0)}',
                  AppColors.accentTeal,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricItem(String label, String value, Color valueColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: valueColor,
              letterSpacing: -0.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoommateCard(RoommateShareItem rm, int index) {
    final percent = _totalFlatRent > 0
        ? ((rm.shareAmount / _totalFlatRent) * 100).toStringAsFixed(0)
        : '0';

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 14),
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
              children: [
                CircleAvatar(
                  backgroundColor: AppColors.primary.withOpacity(0.12),
                  child: Text(
                    rm.name.isNotEmpty ? rm.name[0].toUpperCase() : 'R',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        rm.name,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${rm.roomDescription} • ${rm.phone}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: rm.isPaid
                        ? const Color(0xFFDCFCE7)
                        : const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    rm.isPaid ? 'PAID ✅' : 'PENDING ⏳',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: rm.isPaid
                          ? const Color(0xFF15803D)
                          : const Color(0xFFB45309),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Remove Roommate',
                  icon: const Icon(Icons.close_rounded,
                      size: 18, color: AppColors.textMuted),
                  onPressed: () {
                    setState(() {
                      _roommates.removeAt(index);
                    });
                  },
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Share amount editor row
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    initialValue: rm.shareAmount.toStringAsFixed(0),
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Monthly Share (₹)',
                      suffixText: '($percent% of flat)',
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onChanged: (val) {
                      final parsed = double.tryParse(val) ?? 0.0;
                      setState(() {
                        rm.shareAmount = parsed;
                      });
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    initialValue: rm.roomDescription,
                    decoration: InputDecoration(
                      labelText: 'Assigned Room',
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onChanged: (val) {
                      rm.roomDescription = val;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Action Row
            Row(
              children: [
                // Mark Paid / Pending Toggle
                OutlinedButton.icon(
                  onPressed: () {
                    setState(() {
                      rm.isPaid = !rm.isPaid;
                      if (rm.isPaid && rm.transactionId.isEmpty) {
                        rm.transactionId =
                            'TXN_SPLIT_${DateTime.now().millisecondsSinceEpoch}';
                      }
                    });
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: rm.isPaid
                        ? AppColors.accentTeal
                        : AppColors.textSecondary,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 6),
                  ),
                  icon: Icon(
                    rm.isPaid
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 16,
                  ),
                  label: Text(
                    rm.isPaid ? 'Marked as Paid' : 'Mark as Paid',
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
                const SizedBox(width: 8),

                // WhatsApp Reminder Action
                ElevatedButton.icon(
                  onPressed: () => _generateWhatsAppReminder(rm),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF25D366), // WhatsApp green
                    foregroundColor: Colors.white,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 14),
                  label: const Text(
                    'WhatsApp Reminder',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                  ),
                ),

                if (rm.isPaid) ...[
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: () => _showIndividualHraReceipt(rm),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    icon: const Icon(Icons.receipt_long_rounded, size: 14),
                    label: const Text(
                      'HRA Receipt',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
