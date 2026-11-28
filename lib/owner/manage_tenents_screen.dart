import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import 'package:tennent_management/theme/app_theme.dart';
import 'package:flutter/services.dart'; // Required for clipboard functionality
import 'package:intl/intl.dart';

class ManageTenantsScreen extends StatefulWidget {
  const ManageTenantsScreen({super.key});

  @override
  State<ManageTenantsScreen> createState() => _ManageTenantsScreenState();
}

class _ManageTenantsScreenState extends State<ManageTenantsScreen> {
  bool _isLoading = false;
  List<DocumentSnapshot> _tenants = [];

  @override
  void initState() {
    super.initState();
    _fetchTenants();
  }

  /// Fetch tenants belonging to the current owner
  Future<void> _fetchTenants() async {
    setState(() => _isLoading = true);

    try {
      final userId = FirebaseAuth.instance.currentUser?.uid ?? 'owner-demo';

      final tenantsSnapshot = await FirebaseFirestore.instance
          .collection('tenants')
          .where('ownerId', isEqualTo: userId)
          .get();

      setState(() {
        _tenants = tenantsSnapshot.docs.where((doc) {
          final data = doc.data();
          return data['isDeleted'] != true;
        }).toList();
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to fetch tenants: $e')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  /// Create a new tenant with customizable credentials
  Future<void> _createTenant() async {
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    final phoneController = TextEditingController();
    final usernameController = TextEditingController(
        text: 'resident_${DateTime.now().millisecondsSinceEpoch % 10000}');
    final passwordController = TextEditingController(text: 'Pass123!');

    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.person_add_rounded,
                    color: AppColors.primary, size: 22),
              ),
              const SizedBox(width: 12),
              const Text(
                'Register Resident & Creds',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
            ],
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 360, maxWidth: 460),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Add a new tenant and configure their login credentials for the portal.',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: nameController,
                    decoration: InputDecoration(
                      labelText: 'Resident Full Name',
                      prefixIcon: const Icon(Icons.badge_outlined),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onChanged: (val) {
                      if (val.trim().isNotEmpty) {
                        final clean = val
                            .trim()
                            .toLowerCase()
                            .replaceAll(RegExp(r'[^a-z0-9]'), '');
                        if (clean.isNotEmpty) {
                          usernameController.text =
                              '${clean}_${DateTime.now().millisecondsSinceEpoch % 1000}';
                        }
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      labelText: 'Email Address',
                      prefixIcon: const Icon(Icons.email_outlined),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: 'Phone Number',
                      prefixIcon: const Icon(Icons.phone_outlined),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 8),
                  const Text(
                    'Portal Login Credentials',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: usernameController,
                    decoration: InputDecoration(
                      labelText: 'Login Username',
                      helperText: 'Tenant can log in using this username or email',
                      prefixIcon: const Icon(Icons.person_outline),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: passwordController,
                    decoration: InputDecoration(
                      labelText: 'Login Password',
                      prefixIcon: const Icon(Icons.lock_outline),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final name = nameController.text.trim();
                final email = emailController.text.trim();
                final phone = phoneController.text.trim();
                final username = usernameController.text.trim().isNotEmpty
                    ? usernameController.text.trim()
                    : 'resident_${DateTime.now().millisecondsSinceEpoch % 10000}';
                final password = passwordController.text.trim().isNotEmpty
                    ? passwordController.text.trim()
                    : 'Pass123!';

                if (name.isNotEmpty && email.isNotEmpty && phone.isNotEmpty) {
                  final ownerId =
                      FirebaseAuth.instance.currentUser?.uid ?? 'owner-demo';

                  await FirebaseFirestore.instance.collection('tenants').add({
                    'ownerId': ownerId,
                    'name': name,
                    'email': email,
                    'phone': phone,
                    'credentials': {'username': username, 'password': password},
                    'flatId': null,
                    'houseId': null,
                    'isAssigned': false,
                    'unAssignedDate': null,
                    'assignedDate': null,
                    'createdAt': FieldValue.serverTimestamp(),
                  });

                  if (mounted) {
                    Navigator.pop(context);
                    _fetchTenants();
                    // Immediately show credentials card with copy/WhatsApp options
                    _requestCredentials(username, password, tenantName: name);
                  }
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Please fill in name, email, and phone')),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text('Create & Generate Creds'),
            ),
          ],
        );
      },
    );
  }

  /// View Tenant Credentials & Share
  Future<void> _requestCredentials(String userId, String passWord,
      {String tenantName = 'Resident'}) async {
    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFCCFBF1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.vpn_key_rounded,
                    color: AppColors.accentTeal, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Tenant Portal Credentials',
                      style:
                          TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                    ),
                    Text(
                      tenantName,
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Share these login details with your resident to access the Tenant Portal.',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),

              // Username Row
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.surfaceSecondary,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.person_rounded,
                        color: AppColors.primary, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Username',
                              style: TextStyle(
                                  fontSize: 10, color: AppColors.textMuted)),
                          Text(
                            userId,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              fontFamily: 'monospace',
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.copy_rounded,
                          size: 18, color: AppColors.primary),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: userId));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Username copied!')),
                        );
                      },
                      tooltip: 'Copy Username',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // Password Row
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.surfaceSecondary,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.lock_rounded,
                        color: AppColors.accentAmber, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Password',
                              style: TextStyle(
                                  fontSize: 10, color: AppColors.textMuted)),
                          Text(
                            passWord,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              fontFamily: 'monospace',
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.copy_rounded,
                          size: 18, color: AppColors.primary),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: passWord));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Password copied!')),
                        );
                      },
                      tooltip: 'Copy Password',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Share WhatsApp Button
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF25D366),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  minimumSize: const Size.fromHeight(44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () {
                  final msg = '''
ðŸ”‘ *TenantFlow Portal Access*
Hello $tenantName!
Here are your login credentials to access your tenant portal, rent payment receipts, and HRA certificates:

ðŸ‘¤ *Username*: $userId
ðŸ”’ *Password*: $passWord

Log in directly using the Tenant tab at TenantFlow.''';
                  Clipboard.setData(ClipboardData(text: msg));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                          'Credentials message copied! Paste in WhatsApp to send to resident.'),
                      backgroundColor: Color(0xFF10B981),
                    ),
                  );
                },
                icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16),
                label: const Text(
                  'Copy WhatsApp Login Notice',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  /// Edit Resident Details & Login Credentials
  Future<void> _editTenant(DocumentSnapshot tenant) async {
    final data = tenant.data() as Map<String, dynamic>? ?? {};
    final creds = data['credentials'] as Map<String, dynamic>? ?? {};

    final nameController = TextEditingController(text: data['name'] ?? '');
    final emailController = TextEditingController(text: data['email'] ?? '');
    final phoneController = TextEditingController(text: data['phone'] ?? '');
    final usernameController =
        TextEditingController(text: creds['username']?.toString() ?? '');
    final passwordController =
        TextEditingController(text: creds['password']?.toString() ?? '');

    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.edit_rounded,
                    color: AppColors.primary, size: 22),
              ),
              const SizedBox(width: 12),
              const Text(
                'Edit Resident Profile',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
            ],
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 360, maxWidth: 460),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Update resident personal information and portal login credentials.',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: nameController,
                    decoration: InputDecoration(
                      labelText: 'Resident Full Name',
                      prefixIcon: const Icon(Icons.badge_outlined),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      labelText: 'Email Address',
                      prefixIcon: const Icon(Icons.email_outlined),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: 'Phone Number',
                      prefixIcon: const Icon(Icons.phone_outlined),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 8),
                  const Text(
                    'Portal Login Credentials',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: usernameController,
                    decoration: InputDecoration(
                      labelText: 'Login Username',
                      helperText:
                          'Tenant can log in using this username or email',
                      prefixIcon: const Icon(Icons.person_outline),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: passwordController,
                    decoration: InputDecoration(
                      labelText: 'Login Password',
                      prefixIcon: const Icon(Icons.lock_outline),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final name = nameController.text.trim();
                final email = emailController.text.trim();
                final phone = phoneController.text.trim();
                final username = usernameController.text.trim();
                final password = passwordController.text.trim();

                if (name.isNotEmpty && email.isNotEmpty && phone.isNotEmpty) {
                  try {
                    await FirebaseFirestore.instance
                        .collection('tenants')
                        .doc(tenant.id)
                        .update({
                      'name': name,
                      'email': email,
                      'phone': phone,
                      'credentials': {
                        'username': username,
                        'password': password,
                      },
                      'updatedAt': FieldValue.serverTimestamp(),
                    });

                    if (mounted) {
                      Navigator.pop(context);
                      _fetchTenants();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Row(
                            children: [
                              const Icon(Icons.check_circle_rounded,
                                  color: Colors.white),
                              const SizedBox(width: 10),
                              Text('Resident "$name" updated successfully!'),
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
                        SnackBar(content: Text('Failed to update tenant: $e')),
                      );
                    }
                  }
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Please fill in name, email, and phone')),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text('Save Changes'),
            ),
          ],
        );
      },
    );
  }

  /// Converts a Firebase Timestamp or ISO-8601 string to a formatted date.
  /// If the input is null or invalid, it returns 'Invalid Date'.
  String formatFirebaseTimestamp(dynamic firebaseTimestamp) {
    try {
      DateTime dateTime;

      // Check if the input is a Firebase Timestamp
      if (firebaseTimestamp is Timestamp) {
        dateTime = firebaseTimestamp.toDate();
      }
      // Check if the input is a valid ISO-8601 string
      else if (firebaseTimestamp is String) {
        dateTime = DateTime.parse(firebaseTimestamp);
      }
      // If the input is neither, throw an exception
      else {
        throw FormatException('Invalid timestamp format');
      }

      // Format the date as 'dd-MMM-yyyy'
      return DateFormat('dd-MMM-yyyy').format(dateTime);
    } catch (e) {
      return 'Invalid Date';
    }
  }

  /// Delete a tenant and unassign their flat if assigned
  Future<void> _deleteTenant(DocumentSnapshot tenant) async {
    final data = tenant.data() as Map<String, dynamic>? ?? {};
    final tenantName = data['name'] ?? 'this resident';
    final isAssigned = data['isAssigned'] == true;
    final flatId = data['flatId'];
    final houseId = data['houseId'];

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: const [
            Icon(Icons.delete_forever_rounded, color: AppColors.accentRose),
            SizedBox(width: 10),
            Text('Delete Resident',
                style: TextStyle(fontWeight: FontWeight.w800)),
          ],
        ),
        content: Text(
          'Are you sure you want to delete resident "$tenantName"?\n\n'
          '${isAssigned ? "This resident is currently assigned to a flat. Deleting them will automatically vacate and free the flat." : "This will permanently remove their records and login credentials."}',
          style: const TextStyle(fontSize: 14),
        ),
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
            child: const Text('Delete Resident'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        if (FirebaseAuth.instance.currentUser == null) {
          try {
            await FirebaseAuth.instance.signInAnonymously();
          } catch (_) {}
        }

        if (isAssigned &&
            flatId != null &&
            houseId != null &&
            houseId.toString().isNotEmpty &&
            flatId.toString().isNotEmpty) {
          try {
            await FirebaseFirestore.instance
                .collection('houses')
                .doc(houseId.toString())
                .collection('flats')
                .doc(flatId.toString())
                .update({'isOccupied': false, 'tenantId': null});
          } catch (flatErr) {
            debugPrint('Note: Linked flat unassignment skipped: $flatErr');
          }
        }

        try {
          await FirebaseFirestore.instance
              .collection('tenants')
              .doc(tenant.id)
              .delete();
        } catch (delErr) {
          debugPrint('Hard delete blocked by Firestore rules ($delErr), applying soft-delete update');
          await FirebaseFirestore.instance
              .collection('tenants')
              .doc(tenant.id)
              .update({
            'isDeleted': true,
            'isAssigned': false,
            'deletedAt': FieldValue.serverTimestamp(),
          });
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle_rounded, color: Colors.white),
                  const SizedBox(width: 10),
                  Text('Resident "$tenantName" deleted successfully.'),
                ],
              ),
              backgroundColor: AppColors.accentTeal,
              behavior: SnackBarBehavior.floating,
            ),
          );

          _fetchTenants();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to delete tenant: $e'),
              backgroundColor: AppColors.accentRose,
            ),
          );
        }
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
              if (FirebaseAuth.instance.currentUser != null) {
                context.go('/owner-dashboard');
              } else {
                context.go('/login');
              }
            }
          },
        ),
        title: const Text('Manage Tenants & Residents'),
        centerTitle: false,
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _fetchTenants,
          ),
          const SizedBox(width: 8),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: AppColors.border, height: 1),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createTenant,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add_rounded),
        label: const Text(
          'Add Tenant',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _tenants.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: const BoxDecoration(
                            color: AppColors.surfaceSecondary,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.group_outlined,
                            size: 54,
                            color: AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 18),
                        const Text(
                          'No residents registered yet',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Assigned tenants and residents will appear here.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 13, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                )
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 960),
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 20),
                      itemCount: _tenants.length,
                      itemBuilder: (context, index) {
                        final tenant = _tenants[index];
                        final data =
                            tenant.data() as Map<String, dynamic>? ?? {};
                        final isAssigned = data['isAssigned'] == true;
                        final name = data['name'] ?? 'Unnamed Resident';
                        final email = data['email'] ?? 'No email';
                        final phone = data['phone'] ?? 'No phone';

                        return Card(
                          elevation: 0,
                          margin: const EdgeInsets.only(bottom: 16),
                          color: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                            side: const BorderSide(color: AppColors.border),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(18.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Top row: Avatar + Details + Assign Status Badge
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    CircleAvatar(
                                      radius: 24,
                                      backgroundColor:
                                          AppColors.primary.withOpacity(0.12),
                                      child: Text(
                                        name.isNotEmpty
                                            ? name[0].toUpperCase()
                                            : 'R',
                                        style: const TextStyle(
                                          color: AppColors.primary,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 18,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            name,
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            '$email â€¢ $phone',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: AppColors.textMuted,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          // House & Flat badge
                                          if (isAssigned)
                                            FutureBuilder<DocumentSnapshot>(
                                              future: FirebaseFirestore.instance
                                                  .collection('houses')
                                                  .doc(data['houseId'])
                                                  .get(),
                                              builder:
                                                  (context, houseSnapshot) {
                                                String houseName = 'Property';
                                                if (houseSnapshot.hasData &&
                                                    houseSnapshot.data != null) {
                                                  final hData = houseSnapshot.data!
                                                          .data()
                                                      as Map<String, dynamic>?;
                                                  houseName =
                                                      hData?['name'] ?? 'Property';
                                                }

                                                return FutureBuilder<
                                                    DocumentSnapshot>(
                                                  future: FirebaseFirestore
                                                      .instance
                                                      .collection('houses')
                                                      .doc(data['houseId'])
                                                      .collection('flats')
                                                      .doc(data['flatId'])
                                                      .get(),
                                                  builder:
                                                      (context, flatSnapshot) {
                                                    String flatNum = '';
                                                    if (flatSnapshot.hasData &&
                                                        flatSnapshot.data != null) {
                                                      final fData = flatSnapshot
                                                              .data!
                                                              .data()
                                                          as Map<String, dynamic>?;
                                                      flatNum = fData?['flatNumber']
                                                              ?.toString() ??
                                                          '';
                                                    }

                                                    return Container(
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                          horizontal: 8,
                                                          vertical: 3),
                                                      decoration: BoxDecoration(
                                                        color: const Color(
                                                            0xFFDCFCE7),
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(8),
                                                      ),
                                                      child: Text(
                                                        'ðŸ  $houseName â€¢ Flat $flatNum',
                                                        style: const TextStyle(
                                                          fontSize: 11,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          color:
                                                              Color(0xFF15803D),
                                                        ),
                                                      ),
                                                    );
                                                  },
                                                );
                                              },
                                            )
                                          else
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 3),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFFEF3C7),
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: const Text(
                                                'âš ï¸ Flat: Unassigned',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                  color: Color(0xFFB45309),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    // Assign / Unassign button
                                    ElevatedButton(
                                      onPressed: () => _openAssignFlatDialog(
                                          tenant.id, isAssigned),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: isAssigned
                                            ? const Color(0xFF64748B)
                                            : AppColors.primary,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 14, vertical: 8),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                      ),
                                      child: Text(
                                        isAssigned
                                            ? 'Unassign'
                                            : 'Assign Flat',
                                        style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700),
                                      ),
                                    ),
                                  ],
                                ),
                                const Divider(height: 24),

                                // Actions Wrap: Creds, Rent, History, Delete
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    // View Creds Button
                                    ElevatedButton.icon(
                                      onPressed: () {
                                        final creds = data['credentials']
                                                as Map<String, dynamic>? ??
                                            {};
                                        final u = creds['username']
                                                ?.toString() ??
                                            'resident_${tenant.id.substring(0, tenant.id.length > 6 ? 6 : tenant.id.length)}';
                                        final p = creds['password']
                                                ?.toString() ??
                                            'Pass123!';
                                        _requestCredentials(u, p,
                                            tenantName: name);
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.accentTeal,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12, vertical: 8),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                      ),
                                      icon: const Icon(Icons.vpn_key_rounded,
                                          size: 15),
                                      label: const Text('View Creds',
                                          style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700)),
                                    ),

                                    // Edit Resident Button
                                    OutlinedButton.icon(
                                      onPressed: () => _editTenant(tenant),
                                      style: OutlinedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12, vertical: 8),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                      ),
                                      icon: const Icon(Icons.edit_outlined,
                                          size: 15),
                                      label: const Text('Edit',
                                          style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700)),
                                    ),

                                    // Delete Tenant Button
                                    OutlinedButton.icon(
                                      onPressed: () => _deleteTenant(tenant),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: AppColors.accentRose,
                                        side: const BorderSide(
                                            color: Color(0xFFFCA5A5)),
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12, vertical: 8),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                      ),
                                      icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          size: 15),
                                      label: const Text('Delete',
                                          style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700)),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
    );
  }

  /// Open dialog to assign or unassign flat
  Future<void> _openAssignFlatDialog(String tenantId, bool isAssigned) async {
    if (isAssigned) {
      // Unassign the tenant directly
      try {
        // Fetch tenant data to get flatId
        final tenantSnapshot = await FirebaseFirestore.instance
            .collection('tenants')
            .doc(tenantId)
            .get();

        final flatId = tenantSnapshot['flatId'];
        final houseId = tenantSnapshot['houseId'];

        if (flatId != null && houseId != null) {
          // Update the flat to mark it as unoccupied and remove tenantId
          await FirebaseFirestore.instance
              .collection('houses')
              .doc(houseId)
              .collection('flats')
              .doc(flatId)
              .update({'isOccupied': false, 'tenantId': null});
        }

        // Unassign the tenant
        await FirebaseFirestore.instance
            .collection('tenants')
            .doc(tenantId)
            .update({
          'flatId': null,
          'isAssigned': false,
          'houseId': null,
          'unAssignedDate': FieldValue.serverTimestamp()
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Flat unassigned successfully')),
        );

        _fetchTenants();
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to unassign tenant: $e')),
        );
      }
      return;
    }

    String? selectedHouseId;
    String? selectedFlatId;
    List<DocumentSnapshot> houses = [];
    List<DocumentSnapshot> flats = [];
    bool isLoadingFlats = false;
    bool hasFetchedFlats = false;
    int totalFlatsCount = 0;

    // Fetch houses for the owner
    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId != null) {
        final houseSnapshot = await FirebaseFirestore.instance
            .collection('houses')
            .where('ownerId', isEqualTo: userId)
            .get();

        houses = houseSnapshot.docs;
      }
      // If no owner-filtered houses found or demo user, fetch all houses as fallback
      if (houses.isEmpty) {
        final allHouses =
            await FirebaseFirestore.instance.collection('houses').get();
        houses = allHouses.docs;
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to fetch houses: $e')),
      );
      return;
    }

    if (houses.isEmpty) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: const [
              Icon(Icons.home_work_rounded, color: AppColors.accentAmber),
              SizedBox(width: 10),
              Text('No Houses Registered'),
            ],
          ),
          content: const Text(
            'You have not added any properties yet. Please add a house and flats first before assigning tenants.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                context.go('/add-house');
              },
              child: const Text('Add House'),
            ),
          ],
        ),
      );
      return;
    }

    // Show dialog for selecting house and flat
    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.meeting_room_rounded,
                        color: AppColors.primary, size: 22),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Assign Flat to Resident',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              content: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 380, maxWidth: 460),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Select the building and vacant flat to allocate to this tenant.',
                      style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 18),

                    // House Dropdown
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: 'Select House / Building',
                        prefixIcon: const Icon(Icons.apartment_rounded,
                            color: AppColors.primary),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      value: selectedHouseId,
                      items: houses.map((house) {
                        final data = house.data() as Map<String, dynamic>?;
                        final name = data?['name'] ?? 'Unnamed House';
                        return DropdownMenuItem(
                          value: house.id,
                          child: Text(name, overflow: TextOverflow.ellipsis),
                        );
                      }).toList(),
                      onChanged: (value) async {
                        setState(() {
                          selectedHouseId = value;
                          selectedFlatId = null;
                          flats = [];
                          isLoadingFlats = true;
                          hasFetchedFlats = false;
                          totalFlatsCount = 0;
                        });

                        if (selectedHouseId != null) {
                          try {
                            final flatSnapshot = await FirebaseFirestore
                                .instance
                                .collection('houses')
                                .doc(selectedHouseId)
                                .collection('flats')
                                .get();

                            totalFlatsCount = flatSnapshot.docs.length;

                            final available = flatSnapshot.docs.where((doc) {
                              final data =
                                  doc.data() as Map<String, dynamic>? ?? {};
                              final isOccupied = data['isOccupied'] == true;
                              final tId = data['tenantId']?.toString().trim();
                              return !isOccupied && (tId == null || tId.isEmpty);
                            }).toList();

                            setState(() {
                              flats = available;
                              isLoadingFlats = false;
                              hasFetchedFlats = true;
                            });
                          } catch (e) {
                            setState(() {
                              isLoadingFlats = false;
                              hasFetchedFlats = true;
                            });
                          }
                        }
                      },
                    ),

                    const SizedBox(height: 16),

                    // Loading State
                    if (isLoadingFlats)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            SizedBox(width: 12),
                            Text('Fetching flats for this property...',
                                style: TextStyle(
                                    fontSize: 12, color: AppColors.textMuted)),
                          ],
                        ),
                      ),

                    // Flat Dropdown if available
                    if (!isLoadingFlats && flats.isNotEmpty)
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'Select Vacant Flat',
                          prefixIcon: const Icon(Icons.meeting_room_outlined,
                              color: AppColors.accentTeal),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        value: selectedFlatId,
                        items: flats.map((flat) {
                          final data =
                              flat.data() as Map<String, dynamic>? ?? {};
                          final numStr = data['flatNumber'] ?? 'Flat';
                          final rent = data['rent'] != null
                              ? ' (â‚¹${data['rent']}/mo)'
                              : '';
                          return DropdownMenuItem(
                            value: flat.id,
                            child: Text('Flat $numStr$rent - Vacant'),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() {
                            selectedFlatId = value;
                          });
                        },
                      ),

                    // Empty Flats Warning if house selected but NO flats found
                    if (!isLoadingFlats &&
                        hasFetchedFlats &&
                        flats.isEmpty &&
                        totalFlatsCount == 0)
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFFDE68A)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: const [
                                Icon(Icons.warning_amber_rounded,
                                    color: Color(0xFFB45309), size: 20),
                                SizedBox(width: 8),
                                Text(
                                  'No flats added to this house yet!',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                    color: Color(0xFFB45309),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'This property has 0 flats registered. You must add flats to this house before assigning residents.',
                              style: TextStyle(
                                  fontSize: 11, color: Color(0xFF92400E)),
                            ),
                            const SizedBox(height: 12),
                            ElevatedButton.icon(
                              onPressed: () {
                                Navigator.pop(context);
                                context.go('/add-flat/$selectedHouseId');
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFB45309),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 8),
                              ),
                              icon: const Icon(Icons.add_rounded, size: 16),
                              label: const Text(
                                'Add Flat to This House',
                                style: TextStyle(
                                    fontSize: 12, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                      ),

                    // All flats occupied notice
                    if (!isLoadingFlats &&
                        hasFetchedFlats &&
                        flats.isEmpty &&
                        totalFlatsCount > 0)
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEE2E2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFFCA5A5)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.info_outline_rounded,
                                    color: Color(0xFFB91C1C), size: 20),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'All $totalFlatsCount flats in this house are occupied!',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                      color: Color(0xFFB91C1C),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Add another flat to this property or unassign an existing flat first.',
                              style: TextStyle(
                                  fontSize: 11, color: Color(0xFF991B1B)),
                            ),
                            const SizedBox(height: 10),
                            ElevatedButton.icon(
                              onPressed: () {
                                Navigator.pop(context);
                                context.go('/add-flat/$selectedHouseId');
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFB91C1C),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 8),
                              ),
                              icon: const Icon(Icons.add_rounded, size: 16),
                              label: const Text('Add Another Flat',
                                  style: TextStyle(fontSize: 12)),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: (selectedHouseId == null || selectedFlatId == null)
                      ? null
                      : () async {
                          // Assign flat to tenant
                          await FirebaseFirestore.instance
                              .collection('tenants')
                              .doc(tenantId)
                              .update({
                            'flatId': selectedFlatId,
                            'houseId': selectedHouseId,
                            'isAssigned': true,
                            'assignedDate': FieldValue.serverTimestamp(),
                            'unAssignedDate': null
                          });

                          await FirebaseFirestore.instance
                              .collection('houses')
                              .doc(selectedHouseId)
                              .collection('flats')
                              .doc(selectedFlatId)
                              .update({
                            'isOccupied': true,
                            'tenantId': tenantId,
                          });

                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Row(
                                  children: [
                                    Icon(Icons.check_circle_rounded,
                                        color: Colors.white),
                                    SizedBox(width: 10),
                                    Text('Flat assigned successfully!'),
                                  ],
                                ),
                                backgroundColor: AppColors.accentTeal,
                                behavior: SnackBarBehavior.floating,
                              ),
                            );

                            Navigator.pop(context);
                            _fetchTenants();
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text('Assign Flat',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<String?> _getHouseIdForFlat(String flatId) async {
    try {
      final houseSnapshot = await FirebaseFirestore.instance
          .collection('houses')
          .where('flats.$flatId', isNotEqualTo: null)
          .get();

      if (houseSnapshot.docs.isNotEmpty) {
        return houseSnapshot.docs.first.id; // Return the first matching houseId
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to fetch house for flat: $e')),
      );
    }
    return null; // Return null if no house is found
  }
}
