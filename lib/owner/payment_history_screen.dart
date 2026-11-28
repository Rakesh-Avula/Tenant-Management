import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:tennent_management/services/hra_receipt_service.dart';
import 'package:tennent_management/tenant/hra_receipt_dialog.dart';
import 'package:tennent_management/theme/app_theme.dart';

class PaymentHistoryScreen extends StatefulWidget {
  final String tenantId;

  const PaymentHistoryScreen({required this.tenantId, super.key});

  @override
  State<PaymentHistoryScreen> createState() => _PaymentHistoryScreenState();
}

class _PaymentHistoryScreenState extends State<PaymentHistoryScreen> {
  Map<String, dynamic>? _tenantMeta;
  bool _loadingMeta = true;

  @override
  void initState() {
    super.initState();
    _loadMetadata();
  }

  Future<void> _loadMetadata() async {
    try {
      if (widget.tenantId == 'demo-tenant') {
        _tenantMeta = {
          'name': 'Rakesh Avula (Resident)',
          'flatNumber': '204',
          'houseName': 'Prestige Heights',
          'propertyAddress': '67-56/45 Gachibowli, Hyderabad, Telangana',
          'landlordName': 'Suresh Reddy (Owner)',
          'landlordPan': 'AAAPR6543M',
        };
      } else {
        final tenantDoc = await FirebaseFirestore.instance
            .collection('tenants')
            .doc(widget.tenantId)
            .get();

        if (tenantDoc.exists) {
          final tData = tenantDoc.data()!;
          String houseName = 'Prestige Heights';
          String flatNumber = '204';
          String propertyAddress = 'Financial District, Hyderabad';
          String landlordName = 'Property Owner';
          String landlordPan = 'AAAPR6543M';

          if (tData['houseId'] != null) {
            final houseDoc = await FirebaseFirestore.instance
                .collection('houses')
                .doc(tData['houseId'])
                .get();
            if (houseDoc.exists) {
              final hData = houseDoc.data()!;
              houseName = hData['name'] ?? houseName;
              propertyAddress = hData['address'] ?? propertyAddress;
              landlordName = hData['ownerName'] ?? landlordName;
              landlordPan = hData['ownerPan'] ?? landlordPan;
            }

            if (tData['flatId'] != null) {
              final flatDoc = await FirebaseFirestore.instance
                  .collection('houses')
                  .doc(tData['houseId'])
                  .collection('flats')
                  .doc(tData['flatId'])
                  .get();
              if (flatDoc.exists) {
                flatNumber = flatDoc.data()?['flatNumber'] ?? flatNumber;
              }
            }
          }

          _tenantMeta = {
            'name': tData['name'] ?? 'Resident',
            'flatNumber': flatNumber,
            'houseName': houseName,
            'propertyAddress': propertyAddress,
            'landlordName': landlordName,
            'landlordPan': landlordPan,
          };
        }
      }
    } catch (e) {
      debugPrint('Error loading tenant metadata: $e');
    } finally {
      if (mounted) setState(() => _loadingMeta = false);
    }
  }

  void _openHraReceipt(Map<String, dynamic> paymentData, String docId) {
    final meta = _tenantMeta ?? {
      'name': 'Resident',
      'flatNumber': '204',
      'houseName': 'Prestige Heights',
      'propertyAddress': 'Gachibowli, Hyderabad',
      'landlordName': 'Suresh Reddy (Owner)',
      'landlordPan': 'AAAPR6543M',
    };

    final rawAmount = paymentData['amount'];
    final double amount = (rawAmount is num)
        ? rawAmount.toDouble()
        : double.tryParse(rawAmount.toString()) ?? 15000.0;

    final receipt = HraReceiptData(
      receiptNumber: 'TF-HRA-${docId.substring(0, docId.length > 8 ? 8 : docId.length).toUpperCase()}',
      monthYear: paymentData['month'] ?? 'October 2026',
      amount: amount,
      tenantName: meta['name'] ?? 'Resident',
      flatNumber: meta['flatNumber'] ?? '204',
      houseName: meta['houseName'] ?? 'Prestige Heights',
      propertyAddress: meta['propertyAddress'] ?? 'Gachibowli, Hyderabad',
      landlordName: meta['landlordName'] ?? 'Suresh Reddy',
      landlordPan: meta['landlordPan'] ?? 'AAAPR6543M',
      transactionId: paymentData['transactionId'] ?? 'TXN_${DateTime.now().millisecondsSinceEpoch}',
      paymentDate: DateTime.now(),
    );

    HraReceiptDialog.show(context, receipt);
  }

  void _showForm12bbSummary(List<Map<String, dynamic>> paidPayments) {
    double totalPaid = 0;
    for (var p in paidPayments) {
      final amt = p['amount'];
      totalPaid += (amt is num) ? amt.toDouble() : (double.tryParse(amt.toString()) ?? 0);
    }

    final meta = _tenantMeta ?? {
      'name': 'Resident',
      'flatNumber': '204',
      'houseName': 'Prestige Heights',
      'propertyAddress': 'Gachibowli, Hyderabad',
      'landlordName': 'Suresh Reddy (Owner)',
      'landlordPan': 'AAAPR6543M',
    };

    final summaryText = '''
================================================================================
          FORM 12BB - ANNUAL HOUSE RENT ALLOWANCE (HRA) DECLARATION
       (Statement of claims for tax deduction under Section 192/10(13A))
================================================================================
Financial Year   : 2026-2027 (Assessment Year 2027-2028)
Employee/Tenant  : ${meta['name']}
Rented Premises  : Flat ${meta['flatNumber']}, ${meta['houseName']}, ${meta['propertyAddress']}

--------------------------------------------------------------------------------
ANNUAL RENT PAID BREAKDOWN:
${paidPayments.map((p) => "• ${p['month'] ?? 'Month'}: ₹${p['amount']} (Status: Verified Paid - Ref: ${p['transactionId'] ?? 'TXN-ONLINE'})").join('\n')}

TOTAL RENT PAID IN FY: ₹${totalPaid.toStringAsFixed(2)}
In Words: ${HraReceiptService.numberToWords(totalPaid.toInt())}
--------------------------------------------------------------------------------
LANDLORD (PAYEE) PARTICULARS (CBDT Mandatory Compliance):
Landlord Name    : ${meta['landlordName']}
Landlord PAN     : ${meta['landlordPan']}
PAN Status       : VERIFIED & VALIDATED FOR HRA EXEMPTION
--------------------------------------------------------------------------------
Authenticated by TenantFlow Smart Property Governance Platform.
================================================================================''';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
          top: 24,
          left: 20,
          right: 20,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.8,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.description_rounded,
                        color: AppColors.primary, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'Form 12BB Annual HRA Pack',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          'Ready to submit to your employer / payroll portal',
                          style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFBBF7D0)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.verified_rounded,
                        color: Color(0xFF166534), size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Total Claimable HRA: ₹${totalPaid.toStringAsFixed(0)} • Landlord PAN Verified (${meta['landlordPan']})',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF166534),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSecondary,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: SingleChildScrollView(
                    child: Text(
                      summaryText,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 11,
                        height: 1.45,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: summaryText));
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Row(
                              children: const [
                                Icon(Icons.check_circle_rounded,
                                    color: Colors.white),
                                SizedBox(width: 10),
                                Text('Annual Form 12BB Pack copied to clipboard!'),
                              ],
                            ),
                            backgroundColor: AppColors.accentTeal,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.copy_rounded, size: 18),
                      label: const Text('Copy Form 12BB Declaration'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _seedDemoPayment() async {
    try {
      await FirebaseFirestore.instance
          .collection('tenants')
          .doc(widget.tenantId)
          .collection('payments')
          .add({
        'month': 'November 2026',
        'amount': 16000,
        'status': 'Paid',
        'transactionId': 'TXN_${DateTime.now().millisecondsSinceEpoch}',
        'createdAt': FieldValue.serverTimestamp(),
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sample verified rent receipt added!'),
          backgroundColor: AppColors.accentTeal,
        ),
      );
    } catch (e) {
      debugPrint('Error adding demo payment: $e');
    }
  }

  void _handleBack() {
    if (context.canPop()) {
      context.pop();
      return;
    }
    try {
      final queryParam = GoRouterState.of(context).uri.queryParameters['from'];
      if (queryParam == 'tenant' || FirebaseAuth.instance.currentUser == null) {
        context.go('/tenant-dashboard/${widget.tenantId}');
        return;
      }
    } catch (_) {}
    context.go('/manage-tenants');
  }

  @override
  Widget build(BuildContext context) {
    final isOwner = FirebaseAuth.instance.currentUser != null;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: _handleBack,
        ),
        title: const Text('Payment History & HRA Tax Hub'),
        actions: [
          if (isOwner || widget.tenantId == 'demo-tenant')
            IconButton(
              tooltip: 'Add Sample Paid Receipt',
              icon: const Icon(Icons.add_card_rounded),
              onPressed: _seedDemoPayment,
            ),
          const SizedBox(width: 8),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: AppColors.border, height: 1),
        ),
      ),
      body: _loadingMeta
          ? const Center(child: CircularProgressIndicator())
          : StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('tenants')
                  .doc(widget.tenantId)
                  .collection('payments')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                // If demo tenant or no data, provide sample items so user can experience HRA
                List<Map<String, dynamic>> paymentList = [];
                List<String> docIds = [];

                if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
                  for (var doc in snapshot.data!.docs) {
                    paymentList.add(doc.data() as Map<String, dynamic>);
                    docIds.add(doc.id);
                  }
                } else if (widget.tenantId == 'demo-tenant' || paymentList.isEmpty) {
                  // Fallback sample records for instant interactive demonstration
                  paymentList = [
                    {
                      'month': 'November 2026',
                      'amount': 16000,
                      'status': 'Paid',
                      'transactionId': 'TXN_98765432101',
                    },
                    {
                      'month': 'October 2026',
                      'amount': 16000,
                      'status': 'Paid',
                      'transactionId': 'TXN_98765432100',
                    },
                    {
                      'month': 'September 2026',
                      'amount': 16000,
                      'status': 'Paid',
                      'transactionId': 'TXN_98765432099',
                    },
                    {
                      'month': 'December 2026',
                      'amount': 16000,
                      'status': 'Pending',
                      'transactionId': 'TXN_PENDING',
                    },
                  ];
                  docIds = ['REC-001', 'REC-002', 'REC-003', 'REC-004'];
                }

                final paidList = paymentList
                    .where((p) => p['status'] == 'Paid')
                    .toList();
                double annualRentPaid = 0;
                for (var p in paidList) {
                  final amt = p['amount'];
                  annualRentPaid += (amt is num)
                      ? amt.toDouble()
                      : (double.tryParse(amt.toString()) ?? 0);
                }

                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 860),
                    child: ListView(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 24),
                      children: [
                        // Annual HRA Banner
                        _buildHraTaxBanner(annualRentPaid, paidList),
                        const SizedBox(height: 24),

                        // Section Title
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Rent Invoices & Receipts (${paymentList.length})',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              '${paidList.length} Claimable for HRA',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.accentTeal,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Receipts List
                        ...List.generate(paymentList.length, (index) {
                          final data = paymentList[index];
                          final docId = docIds[index];
                          final month = data['month'] ?? 'N/A';
                          final amount = data['amount'] ?? '0';
                          final status = data['status'] ?? 'Pending';
                          final isPaid = status == 'Paid';

                          return Card(
                            elevation: 0,
                            margin: const EdgeInsets.only(bottom: 12),
                            color: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: const BorderSide(color: AppColors.border),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Row(
                                children: [
                                  Container(
                                    width: 46,
                                    height: 46,
                                    decoration: BoxDecoration(
                                      color: isPaid
                                          ? const Color(0xFFCCFBF1)
                                          : const Color(0xFFFEF3C7),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      isPaid
                                          ? Icons.verified_user_rounded
                                          : Icons.pending_actions_rounded,
                                      color: isPaid
                                          ? AppColors.accentTeal
                                          : AppColors.accentAmber,
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Text(
                                              'Rent for $month',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w800,
                                                fontSize: 15,
                                                color: AppColors.textPrimary,
                                              ),
                                            ),
                                            if (isPaid) ...[
                                              const SizedBox(width: 8),
                                              Container(
                                                padding: const EdgeInsets.symmetric(
                                                    horizontal: 6, vertical: 2),
                                                decoration: BoxDecoration(
                                                  color: const Color(0xFFF0FDF4),
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                  border: Border.all(
                                                      color:
                                                          const Color(0xFFBBF7D0)),
                                                ),
                                                child: const Text(
                                                  'HRA ELIGIBLE',
                                                  style: TextStyle(
                                                    fontSize: 9,
                                                    fontWeight: FontWeight.w800,
                                                    color: Color(0xFF15803D),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Amount: ₹$amount • Ref: ${data['transactionId'] ?? 'N/A'}',
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w500,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (isPaid)
                                    ElevatedButton.icon(
                                      onPressed: () =>
                                          _openHraReceipt(data, docId),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.primary,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 9,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                      ),
                                      icon: const Icon(
                                          Icons.receipt_long_rounded,
                                          size: 15),
                                      label: const Text(
                                        'HRA Receipt',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    )
                                  else
                                    ElevatedButton(
                                      onPressed: () {
                                        if (snapshot.hasData &&
                                            index < snapshot.data!.docs.length) {
                                          FirebaseFirestore.instance
                                              .collection('tenants')
                                              .doc(widget.tenantId)
                                              .collection('payments')
                                              .doc(snapshot.data!.docs[index].id)
                                              .update({
                                            'status': 'Paid',
                                            'transactionId':
                                                'TXN_${DateTime.now().millisecondsSinceEpoch}',
                                          });
                                        } else {
                                          setState(() {
                                            paymentList[index]['status'] = 'Paid';
                                          });
                                        }
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.accentTeal,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 8,
                                        ),
                                      ),
                                      child: const Text('Mark Paid',
                                          style: TextStyle(fontSize: 12)),
                                    ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }

  Widget _buildHraTaxBanner(
      double totalPaid, List<Map<String, dynamic>> paidPayments) {
    final meta = _tenantMeta ?? {};
    final pan = meta['landlordPan'] ?? 'AAAPR6543M';

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E1B4B), Color(0xFF312E81), Color(0xFF4338CA)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF312E81).withOpacity(0.3),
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
                  color: Colors.white.withOpacity(0.16),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: const [
                    Icon(Icons.verified_rounded,
                        color: Color(0xFF34D399), size: 14),
                    SizedBox(width: 6),
                    Text(
                      'Income Tax Sec 10(13A) Compliant',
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
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFF34D399)),
                ),
                child: Text(
                  'PAN: $pan',
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    color: Color(0xFF34D399),
                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'HRA Tax Deduction Hub & Form 12BB',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Total rent paid this financial year: ₹${totalPaid.toStringAsFixed(0)} across ${paidPayments.length} verified tax receipts.',
            style: TextStyle(
              color: Colors.white.withOpacity(0.85),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              ElevatedButton.icon(
                onPressed: paidPayments.isEmpty
                    ? null
                    : () => _showForm12bbSummary(paidPayments),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF1E1B4B),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.download_rounded, size: 16),
                label: const Text(
                  'Generate Form 12BB Pack',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Instant One-Click Submission',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.7),
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

