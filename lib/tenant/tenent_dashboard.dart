import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import 'package:tennent_management/theme/app_theme.dart';

class TenantDashboard extends StatefulWidget {
  final String tenantId;

  const TenantDashboard({required this.tenantId, super.key});

  @override
  State<TenantDashboard> createState() => _TenantDashboardState();
}

class _TenantDashboardState extends State<TenantDashboard> {
  late Future<Map<String, dynamic>?> _tenantDetailsFuture;

  @override
  void initState() {
    super.initState();
    _tenantDetailsFuture = _fetchTenantDetails();
  }

  Future<Map<String, dynamic>?> _fetchTenantDetails() async {
    if (widget.tenantId == 'demo-tenant') {
      return {
        'name': 'Rakesh Avula (Demo Resident)',
        'phone': '+91 98765 43210',
        'houseId': 'demo-house',
        'flatId': 'demo-flat',
      };
    }
    try {
      final tenantSnapshot = await FirebaseFirestore.instance
          .collection('tenants')
          .doc(widget.tenantId)
          .get();

      if (tenantSnapshot.exists) {
        return tenantSnapshot.data();
      }
    } catch (e) {
      debugPrint('Error fetching tenant details: $e');
    }
    return null;
  }

  Future<Map<String, dynamic>?> _fetchHouseAndFlatDetails(
      String houseId, String flatId) async {
    if (houseId == 'demo-house' || flatId == 'demo-flat') {
      return {
        'houseName': 'Prestige Heights',
        'houseAddress': '67-56/45 Gachibowli, Hyderabad, Telangana',
        'houseImages': [
          'https://images.unsplash.com/photo-1568605117036-5fe5e7bab0b7?w=800&auto=format&fit=crop&q=60'
        ],
        'flatNumber': 'Flat 204',
        'rent': 16000,
        'flatDescription': '2 BHK East Facing Flat with dedicated parking',
        'flatImages': [
          'https://images.unsplash.com/photo-1502672260266-1c1ef2d93688?w=800&auto=format&fit=crop&q=60'
        ],
        'roommateSplits': [
          {
            'name': 'Rakesh Avula (You)',
            'roomDescription': 'Master Bedroom + Balcony',
            'shareAmount': 6400,
            'isPaid': true,
          },
          {
            'name': 'Vikram Sen',
            'roomDescription': 'Bedroom 2',
            'shareAmount': 5600,
            'isPaid': false,
          },
          {
            'name': 'Priya Sharma',
            'roomDescription': 'Bedroom 3',
            'shareAmount': 4000,
            'isPaid': false,
          },
        ],
        'lastMeterReading': 1685,
        'unitsConsumed': 265,
        'ratePerUnit': 8.5,
        'waterShare': 450,
        'lastUtilityBill': 2702,
      };
    }
    try {
      final houseSnapshot = await FirebaseFirestore.instance
          .collection('houses')
          .doc(houseId)
          .get();

      if (houseSnapshot.exists) {
        final houseData = houseSnapshot.data()!;
        final flatSnapshot = await FirebaseFirestore.instance
            .collection('houses')
            .doc(houseId)
            .collection('flats')
            .doc(flatId)
            .get();

        if (flatSnapshot.exists) {
          final flatData = flatSnapshot.data()!;
          return {
            'houseName': houseData['name'],
            'houseAddress': houseData['address'] ?? 'No address listed',
            'houseImages': houseData['imageUrls'] ?? [],
            'flatNumber': flatData['flatNumber'],
            'rent': flatData['rent'],
            'flatDescription': flatData['description'],
            'flatImages': flatData['imageUrls'] ?? [],
            'roommateSplits': flatData['roommateSplits'] ?? [],
            'lastMeterReading': flatData['lastMeterReading'] ?? 1685,
            'unitsConsumed': flatData['unitsConsumed'] ?? 240,
            'ratePerUnit': flatData['ratePerUnit'] ?? 8.5,
            'waterShare': flatData['waterShare'] ?? 450,
            'lastUtilityBill': flatData['lastUtilityBill'] ?? 2490,
          };
        }
      }
    } catch (e) {
      debugPrint('Error fetching house/flat details: $e');
    }
    return null;
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to exit the tenant portal?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accentRose,
              foregroundColor: Colors.white,
            ),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.accentTeal.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.person_pin_rounded,
                color: AppColors.accentTeal,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  'Tenant Portal',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                Text(
                  'Resident Lease & Billing',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Sign Out',
            icon: const Icon(Icons.logout_rounded),
            onPressed: _logout,
          ),
          const SizedBox(width: 8),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: AppColors.border, height: 1),
        ),
      ),
      body: FutureBuilder<Map<String, dynamic>?>(
        future: _tenantDetailsFuture,
        builder: (context, tenantSnapshot) {
          if (tenantSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!tenantSnapshot.hasData || tenantSnapshot.data == null) {
            return _buildErrorState('Unable to load tenant details.');
          }

          final tenantData = tenantSnapshot.data!;
          final houseId = tenantData['houseId'];
          final flatId = tenantData['flatId'];
          final tenantName = tenantData['name'] ?? 'Resident';

          if (houseId == null || flatId == null) {
            return _buildUnassignedState(tenantName);
          }

          return FutureBuilder<Map<String, dynamic>?>(
            future: _fetchHouseAndFlatDetails(houseId, flatId),
            builder: (context, houseFlatSnapshot) {
              if (houseFlatSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (!houseFlatSnapshot.hasData || houseFlatSnapshot.data == null) {
                return _buildErrorState('Failed to load property lease records.');
              }

              final houseFlatData = houseFlatSnapshot.data!;
              final houseImages = (houseFlatData['houseImages'] as List?) ?? [];
              final flatImages = (houseFlatData['flatImages'] as List?) ?? [];

              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1000),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Welcome & Lease Card
                        _buildLeaseOverviewCard(tenantName, houseFlatData),
                        const SizedBox(height: 24),

                        // Quick Actions (Raise complaint, view history, move-in audit)
                        _buildActionRow(flatId, houseId),
                        const SizedBox(height: 28),

                        // Roommate Multi-Payer Split Tracker
                        _buildRoommateSplitCard(houseFlatData),

                        // Sub-Meter Utility Card
                        _buildUtilityCard(houseFlatData),

                        // Pending Payments Stream
                        _buildPendingPaymentsSection(),
                        const SizedBox(height: 28),

                        // My Active Complaints Stream
                        _buildMyComplaintsSection(),
                        const SizedBox(height: 28),

                        // Photo Gallery
                        if (houseImages.isNotEmpty || flatImages.isNotEmpty)
                          _buildGallerySection(houseImages, flatImages),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildLeaseOverviewCard(
      String name, Map<String, dynamic> houseFlatData) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F766E), Color(0xFF0D9488), Color(0xFF14B8A6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F766E).withOpacity(0.3),
            blurRadius: 20,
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
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Active Lease',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '₹${houseFlatData['rent'] ?? '0'}/mo',
                  style: const TextStyle(
                    color: Color(0xFF0F766E),
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Welcome, $name',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${houseFlatData['houseName']} • Flat ${houseFlatData['flatNumber']}',
            style: TextStyle(
              color: Colors.white.withOpacity(0.9),
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            '${houseFlatData['houseAddress']}',
            style: TextStyle(
              color: Colors.white.withOpacity(0.75),
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionRow(String flatId, String houseId) {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () =>
                context.push('/raise-complaint/${widget.tenantId}'),
            icon: const Icon(Icons.report_problem_outlined, size: 16),
            label: const Text('Raise Complaint',
                style: TextStyle(fontSize: 12)),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accentRose,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () =>
                context.push('/payment-history/${widget.tenantId}?from=tenant'),
            icon: const Icon(Icons.receipt_long_rounded, size: 16),
            label: const Text('Payment & HRA',
                style: TextStyle(fontSize: 12)),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () =>
                context.push('/inspection/$houseId/$flatId?from=tenant&tenantId=${widget.tenantId}'),
            icon: const Icon(Icons.verified_rounded,
                size: 16, color: Color(0xFF047857)),
            label: const Text('Move-In Audit',
                style: TextStyle(fontSize: 12)),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRoommateSplitCard(Map<String, dynamic> houseFlatData) {
    final rawSplits = houseFlatData['roommateSplits'] as List?;
    if (rawSplits == null || rawSplits.isEmpty) return const SizedBox.shrink();

    double totalRent = 0;
    double collected = 0;
    for (var item in rawSplits) {
      final s = item['shareAmount'];
      final val =
          (s is num) ? s.toDouble() : (double.tryParse(s.toString()) ?? 0.0);
      totalRent += val;
      if (item['isPaid'] == true) collected += val;
    }

    final double progress =
        totalRent > 0 ? (collected / totalRent).clamp(0.0, 1.0) : 0.0;

    return Container(
      margin: const EdgeInsets.only(bottom: 28),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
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
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.group_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Roommate Rent Split Tracker',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        'Transparent monthly dues breakdown for your flat',
                        style: TextStyle(
                            fontSize: 11, color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ],
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: (progress >= 1.0)
                      ? const Color(0xFFDCFCE7)
                      : const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '₹${collected.toStringAsFixed(0)} / ₹${totalRent.toStringAsFixed(0)} Paid',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: (progress >= 1.0)
                        ? const Color(0xFF15803D)
                        : const Color(0xFFB45309),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: AppColors.surfaceSecondary,
              valueColor: AlwaysStoppedAnimation<Color>(
                progress >= 1.0 ? AppColors.accentTeal : AppColors.primary,
              ),
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 16),
          ...rawSplits.map((rm) {
            final isPaid = rm['isPaid'] == true;
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.surfaceSecondary,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        isPaid
                            ? Icons.check_circle_rounded
                            : Icons.pending_rounded,
                        color:
                            isPaid ? AppColors.accentTeal : AppColors.accentAmber,
                        size: 18,
                      ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            rm['name'] ?? 'Roommate',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            rm['roomDescription'] ?? 'Room',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  Text(
                    '₹${rm['shareAmount']}',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color:
                          isPaid ? AppColors.accentTeal : AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildUtilityCard(Map<String, dynamic> houseFlatData) {
    final reading = houseFlatData['lastMeterReading'] ?? 1685;
    final units = houseFlatData['unitsConsumed'] ?? 265;
    final bill = houseFlatData['lastUtilityBill'] ?? 2702;

    return Container(
      margin: const EdgeInsets.only(bottom: 28),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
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
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.bolt_rounded,
                      color: AppColors.accentAmber,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Sub-Meter Utility & Power Meter',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        'Transparent monthly electricity & water accounting',
                        style:
                            TextStyle(fontSize: 11, color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ],
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFBBF7D0)),
                ),
                child: const Text(
                  'Verified Meter',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF15803D),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSecondary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Last Dial Reading',
                          style: TextStyle(
                              fontSize: 11, color: AppColors.textMuted)),
                      const SizedBox(height: 4),
                      Text(
                        '$reading kWh',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSecondary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Units Consumed',
                          style: TextStyle(
                              fontSize: 11, color: AppColors.textMuted)),
                      const SizedBox(height: 4),
                      Text(
                        '$units Units',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0FDF4),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Utility Surcharge',
                          style: TextStyle(
                              fontSize: 11, color: Color(0xFF166534))),
                      const SizedBox(height: 4),
                      Text(
                        '₹$bill',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF15803D),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPendingPaymentsSection() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('tenants')
          .doc(widget.tenantId)
          .collection('payments')
          .where('status', isEqualTo: 'Pending')
          .snapshots(),
      builder: (context, snapshot) {
        final pendingDocs = snapshot.hasData ? snapshot.data!.docs : [];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Pending Dues',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (pendingDocs.isNotEmpty)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${pendingDocs.length} Pending',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.accentAmber,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (pendingDocs.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: const BoxDecoration(
                        color: Color(0xFFCCFBF1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.verified_rounded,
                        color: AppColors.accentTeal,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'All payments are clear! 🎉',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'You have no pending rent requests at this time.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: pendingDocs.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final doc = pendingDocs[index];
                  final data = doc.data() as Map<String, dynamic>;
                  final month = data['month'] ?? 'Current Month';
                  final amount = data['amount'] ?? 0;
                  final paymentId = doc.id;

                  return Card(
                    elevation: 0,
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: const BorderSide(color: AppColors.border),
                    ),
                    child: ListTile(
                      leading: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.currency_rupee_rounded,
                          color: AppColors.accentAmber,
                          size: 22,
                        ),
                      ),
                      title: Text(
                        'Rent for $month',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        'Amount: ₹$amount',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      trailing: ElevatedButton(
                        onPressed: () {
                          context.go(
                            '/razorpay-payment/${widget.tenantId}/$paymentId/$amount',
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.accentTeal,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                        ),
                        child: const Text('Pay Now', style: TextStyle(fontSize: 12)),
                      ),
                    ),
                  );
                },
              ),
          ],
        );
      },
    );
  }

  Widget _buildMyComplaintsSection() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('complaints')
          .where('tenantId', isEqualTo: widget.tenantId)
          .snapshots(),
      builder: (context, snapshot) {
        final complaints = snapshot.hasData ? snapshot.data!.docs : [];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'My Maintenance Requests',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                TextButton.icon(
                  onPressed: () =>
                      context.push('/raise-complaint/${widget.tenantId}'),
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: const Text('New Request'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (complaints.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Text(
                  'No maintenance requests raised yet.',
                  style: TextStyle(fontSize: 13, color: AppColors.textMuted),
                ),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: complaints.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final complaint = complaints[index];
                  final data = complaint.data() as Map<String, dynamic>;
                  final title = data['title'] ?? 'Complaint';
                  final desc = data['description'] ?? '';
                  final status = data['status'] ?? 'In Progress';
                  final isResolved = status == 'Resolved';

                  return Card(
                    elevation: 0,
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: const BorderSide(color: AppColors.border),
                    ),
                    child: ListTile(
                      leading: Icon(
                        isResolved
                            ? Icons.check_circle_rounded
                            : Icons.schedule_rounded,
                        color: isResolved
                            ? AppColors.accentTeal
                            : AppColors.accentAmber,
                      ),
                      title: Text(title,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(desc, maxLines: 1, overflow: TextOverflow.ellipsis),
                      trailing: Chip(
                        label: Text(
                          status,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: isResolved
                                ? AppColors.accentTeal
                                : AppColors.accentAmber,
                          ),
                        ),
                        backgroundColor: isResolved
                            ? const Color(0xFFCCFBF1)
                            : const Color(0xFFFEF3C7),
                        side: BorderSide.none,
                      ),
                    ),
                  );
                },
              ),
          ],
        );
      },
    );
  }

  Widget _buildGallerySection(List houseImages, List flatImages) {
    final allImages = [...houseImages, ...flatImages];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Property Photos',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 120,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: allImages.length,
            separatorBuilder: (context, index) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              return ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  allImages[index],
                  width: 140,
                  height: 120,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    width: 140,
                    color: AppColors.surfaceSecondary,
                    child: const Icon(Icons.broken_image_rounded,
                        color: AppColors.textMuted),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildErrorState(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline_rounded,
              size: 48, color: AppColors.accentRose),
          const SizedBox(height: 16),
          Text(message, style: const TextStyle(fontSize: 16)),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => context.go('/login'),
            child: const Text('Back to Login'),
          ),
        ],
      ),
    );
  }

  Widget _buildUnassignedState(String name) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.home_outlined, size: 54, color: AppColors.textMuted),
            const SizedBox(height: 16),
            Text(
              'Welcome, $name',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            const Text(
              'You are not currently assigned to an active flat. Please contact your property owner to finalize your unit assignment.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textMuted),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => context.go('/login'),
              child: const Text('Return to Portal'),
            ),
          ],
        ),
      ),
    );
  }
}
