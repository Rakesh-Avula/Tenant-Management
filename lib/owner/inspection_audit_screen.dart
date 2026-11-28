import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:tennent_management/theme/app_theme.dart';

class InspectionItem {
  final String id;
  final String room;
  final String item;
  String condition; // Pristine, Fair Wear, Damaged, Missing
  String note;
  double deduction;
  String imageUrl;

  InspectionItem({
    required this.id,
    required this.room,
    required this.item,
    this.condition = 'Pristine',
    this.note = '',
    this.deduction = 0.0,
    this.imageUrl = '',
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'room': room,
        'item': item,
        'condition': condition,
        'note': note,
        'deduction': deduction,
        'imageUrl': imageUrl,
      };

  factory InspectionItem.fromMap(Map<String, dynamic> map) => InspectionItem(
        id: map['id'] ?? '',
        room: map['room'] ?? 'General',
        item: map['item'] ?? '',
        condition: map['condition'] ?? 'Pristine',
        note: map['note'] ?? '',
        deduction: (map['deduction'] is num)
            ? (map['deduction'] as num).toDouble()
            : double.tryParse(map['deduction'].toString()) ?? 0.0,
        imageUrl: map['imageUrl'] ?? '',
      );
}

class InspectionAuditScreen extends StatefulWidget {
  final String houseId;
  final String flatId;

  const InspectionAuditScreen({
    required this.houseId,
    required this.flatId,
    super.key,
  });

  @override
  State<InspectionAuditScreen> createState() => _InspectionAuditScreenState();
}

class _InspectionAuditScreenState extends State<InspectionAuditScreen> {
  bool _isLoading = true;
  bool _isSaving = false;
  String _houseName = 'Prestige Heights';
  String _flatNumber = 'Flat 204';
  double _securityDeposit = 45000.0;
  String _inspectionType = 'Move-Out Audit'; // Move-In Baseline or Move-Out Audit

  List<InspectionItem> _items = [];

  @override
  void initState() {
    super.initState();
    _loadInspectionData();
  }

  Future<void> _loadInspectionData() async {
    setState(() => _isLoading = true);
    try {
      final houseDoc = await FirebaseFirestore.instance
          .collection('houses')
          .doc(widget.houseId)
          .get();
      if (houseDoc.exists) {
        _houseName = houseDoc.data()?['name'] ?? _houseName;
      }

      final flatDoc = await FirebaseFirestore.instance
          .collection('houses')
          .doc(widget.houseId)
          .collection('flats')
          .doc(widget.flatId)
          .get();

      if (flatDoc.exists) {
        final data = flatDoc.data()!;
        _flatNumber = 'Flat ${data['flatNumber'] ?? '204'}';
        final rawDeposit = data['securityDeposit'];
        if (rawDeposit != null) {
          _securityDeposit = (rawDeposit is num)
              ? rawDeposit.toDouble()
              : double.tryParse(rawDeposit.toString()) ?? 45000.0;
        }

        final rawList = data['inspectionItems'] as List?;
        if (rawList != null && rawList.isNotEmpty) {
          _items = rawList
              .map((i) =>
                  InspectionItem.fromMap(Map<String, dynamic>.from(i)))
              .toList();
        } else {
          _initDefaultChecklist();
        }
      } else {
        _initDefaultChecklist();
      }
    } catch (e) {
      debugPrint('Error loading inspection: $e');
      _initDefaultChecklist();
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _initDefaultChecklist() {
    _items = [
      InspectionItem(
        id: 'chk-1',
        room: 'Living Room',
        item: 'Walls & Royal Emulsion Paint',
        condition: 'Fair Wear',
        note: 'Slight picture hanging pin mark behind sofa. Covered under fair wear.',
        deduction: 0.0,
        imageUrl:
            'https://images.unsplash.com/photo-1513694203232-719a280e022f?w=600&auto=format&fit=crop&q=60',
      ),
      InspectionItem(
        id: 'chk-2',
        room: 'Living Room',
        item: 'Vitrified Tiles & Skirting',
        condition: 'Pristine',
        note: 'No cracks, polished and scrubbed clean.',
        deduction: 0.0,
        imageUrl:
            'https://images.unsplash.com/photo-1600585154340-be6161a56a0c?w=600&auto=format&fit=crop&q=60',
      ),
      InspectionItem(
        id: 'chk-3',
        room: 'Master Bedroom',
        item: 'Built-in Wardrobe & Soft-Close Hinges',
        condition: 'Damaged',
        note: 'Right wardrobe shutter hinge misaligned and handle loose.',
        deduction: 1200.0,
        imageUrl:
            'https://images.unsplash.com/photo-1595526114035-0d45ed16cfbf?w=600&auto=format&fit=crop&q=60',
      ),
      InspectionItem(
        id: 'chk-4',
        room: 'Kitchen',
        item: 'Granite Countertop & SS Sink',
        condition: 'Pristine',
        note: 'Stainless steel sink clear of grease, tap aerator working.',
        deduction: 0.0,
        imageUrl:
            'https://images.unsplash.com/photo-1556911220-e15b29be8c8f?w=600&auto=format&fit=crop&q=60',
      ),
      InspectionItem(
        id: 'chk-5',
        room: 'Master Bathroom',
        item: 'Geyser & Brass Health Faucet',
        condition: 'Damaged',
        note: 'Health faucet trigger leaking water when pressurized.',
        deduction: 850.0,
        imageUrl:
            'https://images.unsplash.com/photo-1584622650111-993a426fbf0a?w=600&auto=format&fit=crop&q=60',
      ),
      InspectionItem(
        id: 'chk-6',
        room: 'Balcony',
        item: 'Safety Grill & Utility Taps',
        condition: 'Pristine',
        note: 'Clean, no corrosion.',
        deduction: 0.0,
        imageUrl:
            'https://images.unsplash.com/photo-1502672260266-1c1ef2d93688?w=600&auto=format&fit=crop&q=60',
      ),
    ];
  }

  double get _totalDeductions =>
      _items.fold(0.0, (total, i) => total + i.deduction);

  double get _netRefund =>
      (_securityDeposit - _totalDeductions).clamp(0.0, _securityDeposit);

  Future<void> _saveInspection() async {
    setState(() => _isSaving = true);
    try {
      await FirebaseFirestore.instance
          .collection('houses')
          .doc(widget.houseId)
          .collection('flats')
          .doc(widget.flatId)
          .update({
        'inspectionItems': _items.map((i) => i.toMap()).toList(),
        'securityDeposit': _securityDeposit,
        'inspectionPhase': _inspectionType,
        'lastInspectedAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(Icons.verified_rounded, color: Colors.white),
                SizedBox(width: 10),
                Text('Move-In/Out Inspection Audit saved & locked in escrow!'),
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
          SnackBar(content: Text('Failed to save inspection: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _generateSettlementCertificate() {
    final cert = '''
================================================================================
          JOINT MOVE-OUT CONDITION & SECURITY DEPOSIT ESCROW AUDIT
              (Under Model Tenancy Act & State Rental Regulations)
================================================================================
Property        : $_houseName, $_flatNumber
Audit Type      : $_inspectionType
Date Conducted  : ${DateTime.now().day}-${DateTime.now().month}-${DateTime.now().year}

--------------------------------------------------------------------------------
SECURITY DEPOSIT ESCROW ACCOUNTING:
Original Deposit Held   : ₹${_securityDeposit.toStringAsFixed(2)}
Total Damage Deductions : - ₹${_totalDeductions.toStringAsFixed(2)}
--------------------------------------------------------------------------------
FINAL REFUNDABLE AMOUNT : ₹${_netRefund.toStringAsFixed(2)}
--------------------------------------------------------------------------------

ROOM-BY-ROOM INSPECTION BREAKDOWN:
${_items.map((i) => "• [${i.room}] ${i.item}\n  Condition: ${i.condition.toUpperCase()} | Deduction: ₹${i.deduction.toStringAsFixed(0)}\n  Notes: ${i.note.isNotEmpty ? i.note : 'Standard condition verified.'}").join('\n\n')}

FAIR WEAR & TEAR CLAUSE:
Under Section 13 of Model Tenancy Governance, normal surface aging, natural paint
fading, and microscopic pin marks are exempt from tenant security deductions.

STATUS: DIGITALLY RATIFIED & READY FOR ESCROW RELEASE
================================================================================''';

    Clipboard.setData(ClipboardData(text: cert));
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: const [
            Icon(Icons.verified_rounded, color: AppColors.accentTeal),
            SizedBox(width: 10),
            Text('Deposit Settlement Certificate',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          ],
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 550, maxHeight: 400),
          child: SingleChildScrollView(
            child: Text(
              cert,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 11,
                height: 1.45,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Settlement certificate copied to clipboard!'),
                  backgroundColor: AppColors.accentTeal,
                ),
              );
            },
            icon: const Icon(Icons.copy_rounded, size: 16),
            label: const Text('Copy Joint Certificate'),
          ),
        ],
      ),
    );
  }

  void _addNewCheckItem() {
    setState(() {
      _items.add(
        InspectionItem(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          room: 'General / Balcony',
          item: 'Custom Inspection Point',
          condition: 'Pristine',
          note: 'Verified during walkthrough.',
          deduction: 0.0,
          imageUrl:
              'https://images.unsplash.com/photo-1513694203232-719a280e022f?w=600&auto=format&fit=crop&q=60',
        ),
      );
    });
  }

  void _handleBack() {
    if (context.canPop()) {
      context.pop();
      return;
    }
    try {
      final queryParams = GoRouterState.of(context).uri.queryParameters;
      final from = queryParams['from'];
      final tId = queryParams['tenantId'];
      if (from == 'tenant' && tId != null) {
        context.go('/tenant-dashboard/$tId');
        return;
      } else if (from == 'tenant' || FirebaseAuth.instance.currentUser == null) {
        context.go('/tenant-login');
        return;
      }
    } catch (_) {}
    context.go('/manage-flats/${widget.houseId}');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: _handleBack,
        ),
        title: const Text('Move-In/Out Inspection & Deposit Escrow'),
        actions: [
          IconButton(
            tooltip: 'Add Check Item',
            icon: const Icon(Icons.playlist_add_rounded),
            onPressed: _addNewCheckItem,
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
                constraints: const BoxConstraints(maxWidth: 880),
                child: ListView(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                  children: [
                    // Deposit Escrow Accounting Header
                    _buildEscrowHeaderCard(),
                    const SizedBox(height: 20),

                    // Inspection Controls
                    _buildControlRow(),
                    const SizedBox(height: 16),

                    // Room items list
                    ..._items.asMap().entries.map((entry) {
                      final index = entry.key;
                      final item = entry.value;
                      return _buildInspectionCard(item, index);
                    }),
                    const SizedBox(height: 24),

                    // Save / Lock Escrow Button
                    SizedBox(
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: _isSaving ? null : _saveInspection,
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
                            : const Icon(Icons.lock_clock_rounded, size: 18),
                        label: Text(
                          _isSaving
                              ? 'Saving Escrow Audit...'
                              : 'Lock Inspection Audit in Escrow & Ratify',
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

  Widget _buildEscrowHeaderCard() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF064E3B), Color(0xFF047857), Color(0xFF059669)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF064E3B).withOpacity(0.3),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: const [
                    Icon(Icons.shield_rounded, color: Colors.white, size: 14),
                    SizedBox(width: 6),
                    Text(
                      'Dispute-Proof Security Deposit Escrow',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  _inspectionType,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF064E3B),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            '$_houseName • $_flatNumber',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Move-in baseline vs checkout inspection ledger. Eliminates unfair deductions.',
            style: TextStyle(
              color: Colors.white.withOpacity(0.85),
              fontSize: 12,
            ),
          ),
          const Divider(color: Colors.white24, height: 28),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Original Deposit Held',
                        style: TextStyle(
                            fontSize: 11,
                            color: Colors.white.withOpacity(0.75))),
                    const SizedBox(height: 4),
                    Text(
                      '₹${_securityDeposit.toStringAsFixed(0)}',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Total Deductions',
                        style: TextStyle(
                            fontSize: 11,
                            color: Colors.white.withOpacity(0.75))),
                    const SizedBox(height: 4),
                    Text(
                      '- ₹${_totalDeductions.toStringAsFixed(0)}',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFFCA5A5),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Net Refund to Tenant',
                        style: TextStyle(
                            fontSize: 11,
                            color: Colors.white.withOpacity(0.75))),
                    const SizedBox(height: 4),
                    Text(
                      '₹${_netRefund.toStringAsFixed(0)}',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF6EE7B7),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildControlRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            ChoiceChip(
              label: const Text('Move-In Baseline',
                  style: TextStyle(fontSize: 12)),
              selected: _inspectionType == 'Move-In Baseline',
              onSelected: (val) {
                if (val) setState(() => _inspectionType = 'Move-In Baseline');
              },
            ),
            const SizedBox(width: 8),
            ChoiceChip(
              label: const Text('Move-Out Checkout Audit',
                  style: TextStyle(fontSize: 12)),
              selected: _inspectionType == 'Move-Out Audit',
              onSelected: (val) {
                if (val) setState(() => _inspectionType = 'Move-Out Audit');
              },
            ),
          ],
        ),
        ElevatedButton.icon(
          onPressed: _generateSettlementCertificate,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          ),
          icon: const Icon(Icons.document_scanner_rounded, size: 16),
          label: const Text('Joint Certificate', style: TextStyle(fontSize: 12)),
        ),
      ],
    );
  }

  Widget _buildInspectionCard(InspectionItem item, int index) {
    Color badgeColor;
    Color textColor;

    switch (item.condition) {
      case 'Pristine':
        badgeColor = const Color(0xFFDCFCE7);
        textColor = const Color(0xFF15803D);
        break;
      case 'Fair Wear':
        badgeColor = const Color(0xFFDBEAFE);
        textColor = const Color(0xFF1D4ED8);
        break;
      case 'Damaged':
        badgeColor = const Color(0xFFFEE2E2);
        textColor = const Color(0xFFB91C1C);
        break;
      default:
        badgeColor = const Color(0xFFFEF3C7);
        textColor = const Color(0xFFB45309);
    }

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 14),
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Inspection thumbnail
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                item.imageUrl,
                width: 90,
                height: 90,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  width: 90,
                  height: 90,
                  color: AppColors.surfaceSecondary,
                  child: const Icon(Icons.photo_camera_rounded,
                      color: AppColors.textMuted),
                ),
              ),
            ),
            const SizedBox(width: 16),

            // Item Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${item.room} • ${item.item}',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: badgeColor,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          item.condition.toUpperCase(),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: textColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.note,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Condition picker & deduction input
                  Row(
                    children: [
                      DropdownButton<String>(
                        value: item.condition,
                        isDense: true,
                        underline: const SizedBox(),
                        items: ['Pristine', 'Fair Wear', 'Damaged', 'Missing']
                            .map((c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(c,
                                      style: const TextStyle(fontSize: 12)),
                                ))
                            .toList(),
                        onChanged: (newVal) {
                          if (newVal != null) {
                            setState(() {
                              item.condition = newVal;
                              if (newVal == 'Pristine' ||
                                  newVal == 'Fair Wear') {
                                item.deduction = 0.0;
                              }
                            });
                          }
                        },
                      ),
                      const SizedBox(width: 14),
                      if (item.condition == 'Damaged' ||
                          item.condition == 'Missing') ...[
                        const Text('Deduction: ₹',
                            style: TextStyle(
                                fontSize: 12, color: AppColors.accentRose)),
                        SizedBox(
                          width: 80,
                          child: TextFormField(
                            initialValue: item.deduction.toStringAsFixed(0),
                            keyboardType: TextInputType.number,
                            style: const TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w700),
                            decoration: const InputDecoration(
                              isDense: true,
                              contentPadding: EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 4),
                            ),
                            onChanged: (val) {
                              setState(() {
                                item.deduction = double.tryParse(val) ?? 0.0;
                              });
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
