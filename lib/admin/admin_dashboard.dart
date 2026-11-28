import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:tennent_management/theme/app_theme.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Admin Sign Out'),
        content: const Text('Are you sure you want to end your admin session?'),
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

    if (confirm == true) {
      await FirebaseAuth.instance.signOut();
      if (mounted) context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back to Portal',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/login');
            }
          },
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.accentRose.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.shield_rounded,
                color: AppColors.accentRose,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  'TenantFlow Admin',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                Text(
                  'System & Data Administration',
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
          Container(
            margin: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.accentTeal.withOpacity(0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Icon(Icons.check_circle_rounded,
                    size: 14, color: AppColors.accentTeal),
                SizedBox(width: 6),
                Text(
                  'Live Firestore',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.accentTeal,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Sign Out',
            icon: const Icon(Icons.logout_rounded),
            onPressed: _logout,
          ),
          const SizedBox(width: 8),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: AppColors.primary,
          indicatorWeight: 3,
          labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          tabs: const [
            Tab(icon: Icon(Icons.apartment_rounded, size: 18), text: 'Properties'),
            Tab(icon: Icon(Icons.support_agent_rounded, size: 18), text: 'Complaints'),
            Tab(icon: Icon(Icons.group_rounded, size: 18), text: 'Tenants Directory'),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1180),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Global Platform Metrics
                _buildPlatformMetrics(),
                const SizedBox(height: 24),

                // Search & Filter Bar
                _buildSearchBar(),
                const SizedBox(height: 16),

                // Tab Content Area
                SizedBox(
                  height: 600,
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildPropertiesTab(),
                      _buildComplaintsTab(),
                      _buildTenantsTab(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPlatformMetrics() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 700;
        return StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance.collection('houses').snapshots(),
          builder: (context, houseSnap) {
            final houseCount = houseSnap.hasData ? houseSnap.data!.docs.length : 0;

            return StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('house_owners')
                  .snapshots(),
              builder: (context, ownerSnap) {
                final ownerCount =
                    ownerSnap.hasData ? ownerSnap.data!.docs.length : 0;

                return StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('tenants')
                      .snapshots(),
                  builder: (context, tenantSnap) {
                    final tenantCount =
                        tenantSnap.hasData ? tenantSnap.data!.docs.length : 0;

                    return StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('complaints')
                          .snapshots(),
                      builder: (context, complaintSnap) {
                        final complaintCount = complaintSnap.hasData
                            ? complaintSnap.data!.docs.length
                            : 0;

                        return GridView.count(
                          crossAxisCount: isWide ? 4 : 2,
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          childAspectRatio: isWide ? 1.7 : 1.3,
                          children: [
                            _buildStatCard(
                              title: 'Total Houses',
                              value: '$houseCount',
                              icon: Icons.domain_rounded,
                              color: AppColors.primary,
                              bgColor: AppColors.primaryLight,
                            ),
                            _buildStatCard(
                              title: 'Registered Owners',
                              value: '$ownerCount',
                              icon: Icons.person_pin_rounded,
                              color: AppColors.secondary,
                              bgColor: AppColors.secondaryLight,
                            ),
                            _buildStatCard(
                              title: 'Total Tenants',
                              value: '$tenantCount',
                              icon: Icons.groups_rounded,
                              color: AppColors.accentTeal,
                              bgColor: const Color(0xFFCCFBF1),
                            ),
                            _buildStatCard(
                              title: 'Logged Complaints',
                              value: '$complaintCount',
                              icon: Icons.warning_amber_rounded,
                              color: AppColors.accentAmber,
                              bgColor: const Color(0xFFFEF3C7),
                            ),
                          ],
                        );
                      },
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required Color bgColor,
  }) {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: color, size: 18),
                ),
              ],
            ),
            Text(
              value,
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: color,
                letterSpacing: -0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return TextField(
      decoration: InputDecoration(
        hintText: 'Search properties, complaints, or tenant names...',
        prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textMuted),
        suffixIcon: _searchQuery.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.clear_rounded, size: 18),
                onPressed: () => setState(() => _searchQuery = ''),
              )
            : null,
      ),
      onChanged: (val) => setState(() => _searchQuery = val.trim().toLowerCase()),
    );
  }

  Widget _buildPropertiesTab() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('houses').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return _buildEmptyState(
            icon: Icons.apartment_rounded,
            title: 'No properties registered',
            subtitle: 'No houses currently found in the Firestore database.',
          );
        }

        final houses = snapshot.data!.docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          final name = (data['name'] ?? '').toString().toLowerCase();
          final address = (data['address'] ?? '').toString().toLowerCase();
          return name.contains(_searchQuery) || address.contains(_searchQuery);
        }).toList();

        return ListView.separated(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: houses.length,
          separatorBuilder: (context, index) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final house = houses[index];
            final data = house.data() as Map<String, dynamic>;
            final name = data['name'] ?? 'Unnamed House';
            final address = data['address'] ?? 'No address';
            final ownerId = data['ownerId'] ?? 'N/A';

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
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.home_work_rounded,
                      color: AppColors.primary, size: 22),
                ),
                title: Text(name,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('$address • Owner ID: $ownerId',
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: Text(
                  'ID: ${house.id.substring(0, house.id.length > 6 ? 6 : house.id.length)}...',
                  style: const TextStyle(
                    fontSize: 11,
                    fontFamily: 'monospace',
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildComplaintsTab() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('complaints')
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return _buildEmptyState(
            icon: Icons.verified_rounded,
            title: 'No complaints logged',
            subtitle: 'Great news! All properties are running without issues.',
          );
        }

        final complaints = snapshot.data!.docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          final title = (data['title'] ?? '').toString().toLowerCase();
          final desc = (data['description'] ?? '').toString().toLowerCase();
          return title.contains(_searchQuery) || desc.contains(_searchQuery);
        }).toList();

        return ListView.separated(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: complaints.length,
          separatorBuilder: (context, index) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final complaint = complaints[index];
            final data = complaint.data() as Map<String, dynamic>;
            final title = data['title'] ?? 'Complaint';
            final desc = data['description'] ?? 'No description provided';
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
                leading: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: isResolved
                        ? const Color(0xFFCCFBF1)
                        : const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    isResolved
                        ? Icons.check_circle_rounded
                        : Icons.warning_rounded,
                    color: isResolved
                        ? AppColors.accentTeal
                        : AppColors.accentAmber,
                    size: 22,
                  ),
                ),
                title: Text(title,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(desc, maxLines: 2, overflow: TextOverflow.ellipsis),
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
        );
      },
    );
  }

  Widget _buildTenantsTab() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('tenants').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return _buildEmptyState(
            icon: Icons.person_off_rounded,
            title: 'No tenants found',
            subtitle: 'No tenant accounts registered yet.',
          );
        }

        final tenants = snapshot.data!.docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          final name = (data['name'] ?? '').toString().toLowerCase();
          final phone = (data['phone'] ?? '').toString().toLowerCase();
          return name.contains(_searchQuery) || phone.contains(_searchQuery);
        }).toList();

        return ListView.separated(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: tenants.length,
          separatorBuilder: (context, index) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final tenant = tenants[index];
            final data = tenant.data() as Map<String, dynamic>;
            final name = data['name'] ?? 'Unnamed Tenant';
            final phone = data['phone'] ?? 'No phone';
            final flatId = data['flatId'] ?? 'Unassigned';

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
                    color: AppColors.secondaryLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.person_rounded,
                      color: AppColors.secondary, size: 22),
                ),
                title: Text(name,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('Phone: $phone • Flat: $flatId'),
                trailing: Text(
                  'ID: ${tenant.id.substring(0, tenant.id.length > 6 ? 6 : tenant.id.length)}...',
                  style: const TextStyle(
                    fontSize: 11,
                    fontFamily: 'monospace',
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surfaceSecondary,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 40, color: AppColors.textMuted),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
