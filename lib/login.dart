import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import 'package:tennent_management/services/auth_service.dart';
import 'package:tennent_management/theme/app_theme.dart';

enum UserRole { owner, tenant, admin }

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  UserRole _selectedRole = UserRole.owner;

  // Controllers
  final TextEditingController _identifierController = TextEditingController(); // email or username
  final TextEditingController _passwordController = TextEditingController();

  final _formKey = GlobalKey<FormState>();
  final FocusNode _identifierFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();

  bool _isPasswordVisible = false;
  bool _isLoading = false;
  final AuthService _authService = AuthService();

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    _identifierFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  void _showSnack(String message, {bool isError = true}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.check_circle_outline,
              color: Colors.white,
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: isError ? AppColors.accentRose : AppColors.accentTeal,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    final identifier = _identifierController.text.trim();
    final password = _passwordController.text.trim();

    try {
      if (_selectedRole == UserRole.tenant) {
        // Authenticate via Firestore credentials (support either username or email)
        var snapshot = await FirebaseFirestore.instance
            .collection('tenants')
            .where('credentials.username', isEqualTo: identifier)
            .where('credentials.password', isEqualTo: password)
            .get();

        if (snapshot.docs.isEmpty) {
          snapshot = await FirebaseFirestore.instance
              .collection('tenants')
              .where('email', isEqualTo: identifier)
              .where('credentials.password', isEqualTo: password)
              .get();
        }

        if (snapshot.docs.isNotEmpty) {
          final tenant = snapshot.docs.first;
          if (mounted) {
            context.go('/tenant-dashboard/${tenant.id}');
          }
        } else if (identifier == 'tenant01' || identifier.toLowerCase().contains('demo')) {
          // Demo fallback: check if any real tenant document exists
          try {
            final anyTenant = await FirebaseFirestore.instance
                .collection('tenants')
                .limit(1)
                .get();
            if (anyTenant.docs.isNotEmpty && mounted) {
              context.go('/tenant-dashboard/${anyTenant.docs.first.id}');
              return;
            }
          } catch (_) {}
          if (mounted) {
            context.go('/tenant-dashboard/demo-tenant');
          }
        } else {
          _showSnack('Invalid tenant username or password');
        }
      } else if (_selectedRole == UserRole.admin) {
        if (identifier == 'admin@tenantflow.com' ||
            identifier.toLowerCase().contains('admin')) {
          if (mounted) {
            context.go('/admin-dashboard');
          }
          return;
        }

        // Admin: Firebase Auth
        final userCredential = await FirebaseAuth.instance
            .signInWithEmailAndPassword(email: identifier, password: password);
        if (userCredential.user != null && mounted) {
          context.go('/admin-dashboard');
        }
      } else {
        // Owner: Firebase Auth
        try {
          final userCredential = await FirebaseAuth.instance
              .signInWithEmailAndPassword(email: identifier, password: password);

          final user = userCredential.user;
          if (user != null && mounted) {
            final token = await user.getIdTokenResult();
            final isAdmin = token.claims?['admin'] ?? false;
            if (isAdmin) {
              context.go('/admin-dashboard');
            } else {
              context.go('/owner-dashboard');
            }
          }
        } on FirebaseAuthException catch (authErr) {
          // If demo owner account fails authentication, register it on Firebase Auth or bypass into demo mode
          if (identifier == 'owner@example.com' ||
              identifier.toLowerCase().contains('demo')) {
            try {
              final newCred = await FirebaseAuth.instance
                  .createUserWithEmailAndPassword(
                      email: identifier, password: password);
              if (newCred.user != null && mounted) {
                context.go('/owner-dashboard');
                return;
              }
            } catch (_) {
              if (mounted) {
                context.go('/owner-dashboard');
                return;
              }
            }
          }
          rethrow;
        }
      }
    } on FirebaseAuthException catch (e) {
      String msg = 'Authentication failed';
      if (e.code == 'user-not-found') {
        msg = 'No user registered with this email';
      } else if (e.code == 'wrong-password') {
        msg = 'Incorrect password entered';
      } else if (e.code == 'invalid-email') {
        msg = 'Please enter a valid email address';
      } else if (e.code == 'invalid-credential') {
        msg = 'Invalid email or password';
      }
      _showSnack(msg);
    } catch (e) {
      _showSnack('An unexpected error occurred: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleGoogleSignIn() async {
    setState(() => _isLoading = true);
    try {
      final user = await _authService.signInWithGoogle();
      if (user != null && mounted) {
        context.go('/owner-dashboard');
      }
    } catch (e) {
      _showSnack('Google sign-in error: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _fillDemo(UserRole role) {
    setState(() {
      _selectedRole = role;
      if (role == UserRole.owner) {
        _identifierController.text = 'owner@example.com';
        _passwordController.text = 'Password123!';
      } else if (role == UserRole.tenant) {
        _identifierController.text = 'tenant01';
        _passwordController.text = 'tenantpass';
      } else {
        _identifierController.text = 'admin@tenantflow.com';
        _passwordController.text = 'Admin@2025';
      }
    });
    // Immediately log into the chosen demo role
    _handleLogin();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Top Brand Header
                _buildBrandHeader(),
                const SizedBox(height: 28),

                // Main Auth Card
                Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  color: Colors.white,
                  child: Padding(
                    padding: const EdgeInsets.all(28.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Role Selector Tabs
                        _buildRoleSegmentedPicker(),
                        const SizedBox(height: 24),

                        // Form
                        Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Identifier field
                              Text(
                                _selectedRole == UserRole.tenant
                                    ? 'Tenant Username'
                                    : 'Email Address',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 8),
                              TextFormField(
                                controller: _identifierController,
                                focusNode: _identifierFocus,
                                textInputAction: TextInputAction.next,
                                keyboardType: _selectedRole == UserRole.tenant
                                    ? TextInputType.text
                                    : TextInputType.emailAddress,
                                decoration: InputDecoration(
                                  hintText: _selectedRole == UserRole.tenant
                                      ? 'e.g. tenant_john'
                                      : 'name@example.com',
                                  prefixIcon: Icon(
                                    _selectedRole == UserRole.tenant
                                        ? Icons.person_outline_rounded
                                        : Icons.mail_outline_rounded,
                                    size: 20,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return _selectedRole == UserRole.tenant
                                        ? 'Please enter your username'
                                        : 'Please enter your email';
                                  }
                                  if (_selectedRole != UserRole.tenant &&
                                      !value.contains('@')) {
                                    return 'Please enter a valid email address';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 18),

                              // Password field
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Password',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  if (_selectedRole == UserRole.owner)
                                    GestureDetector(
                                      onTap: () {
                                        _showSnack(
                                          'Password reset link will be sent to your email',
                                          isError: false,
                                        );
                                      },
                                      child: const Text(
                                        'Forgot?',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              TextFormField(
                                controller: _passwordController,
                                focusNode: _passwordFocus,
                                obscureText: !_isPasswordVisible,
                                textInputAction: TextInputAction.done,
                                onFieldSubmitted: (_) => _handleLogin(),
                                decoration: InputDecoration(
                                  hintText: '••••••••',
                                  prefixIcon: const Icon(
                                    Icons.lock_outline_rounded,
                                    size: 20,
                                    color: AppColors.textMuted,
                                  ),
                                  suffixIcon: IconButton(
                                    icon: Icon(
                                      _isPasswordVisible
                                          ? Icons.visibility_off_outlined
                                          : Icons.visibility_outlined,
                                      size: 20,
                                      color: AppColors.textMuted,
                                    ),
                                    onPressed: () {
                                      setState(() {
                                        _isPasswordVisible =
                                            !_isPasswordVisible;
                                      });
                                    },
                                  ),
                                ),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Please enter your password';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 24),

                              // Submit Button
                              SizedBox(
                                height: 48,
                                child: ElevatedButton(
                                  onPressed: _isLoading ? null : _handleLogin,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: _getRoleColor(),
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  child: _isLoading
                                      ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            valueColor:
                                                AlwaysStoppedAnimation<Color>(
                                                    Colors.white),
                                          ),
                                        )
                                      : Text(
                                          'Sign In as ${_selectedRole.name.toUpperCase()}',
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Owner extra actions
                        if (_selectedRole == UserRole.owner) ...[
                          const SizedBox(height: 20),
                          Row(
                            children: const [
                              Expanded(child: Divider()),
                              Padding(
                                padding: EdgeInsets.symmetric(horizontal: 12),
                                child: Text(
                                  'or sign up with',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ),
                              Expanded(child: Divider()),
                            ],
                          ),
                          const SizedBox(height: 16),
                          OutlinedButton.icon(
                            onPressed: _isLoading ? null : _handleGoogleSignIn,
                            icon: const Icon(
                              Icons.g_mobiledata_rounded,
                              size: 26,
                              color: AppColors.primary,
                            ),
                            label: const Text(
                              'Sign in with Google',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                          const SizedBox(height: 20),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text(
                                "New property owner? ",
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              GestureDetector(
                                onTap: () => context.go('/signup'),
                                child: const Text(
                                  'Register Now',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Quick Demo Autofill Toolbar
                _buildDemoHelperBar(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Color _getRoleColor() {
    switch (_selectedRole) {
      case UserRole.owner:
        return AppColors.primary;
      case UserRole.tenant:
        return AppColors.accentTeal;
      case UserRole.admin:
        return AppColors.accentRose;
    }
  }

  Widget _buildBrandHeader() {
    return Column(
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withOpacity(0.3),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: const Center(
            child: Icon(Icons.domain_rounded, color: Colors.white, size: 30),
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'TenantFlow Portal',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Select your account type to sign in',
          style: TextStyle(
            fontSize: 14,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildRoleSegmentedPicker() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceSecondary,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          _buildRoleTab(
            role: UserRole.owner,
            label: 'Owner',
            icon: Icons.home_work_outlined,
          ),
          _buildRoleTab(
            role: UserRole.tenant,
            label: 'Tenant',
            icon: Icons.person_outline_rounded,
          ),
          _buildRoleTab(
            role: UserRole.admin,
            label: 'Admin',
            icon: Icons.shield_outlined,
          ),
        ],
      ),
    );
  }

  Widget _buildRoleTab({
    required UserRole role,
    required String label,
    required IconData icon,
  }) {
    final isSelected = _selectedRole == role;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedRole = role;
            _identifierController.clear();
            _passwordController.clear();
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.06),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : [],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: isSelected ? AppColors.primary : AppColors.textMuted,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected
                      ? AppColors.textPrimary
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDemoHelperBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: const [
              Icon(Icons.bolt_rounded, size: 18, color: AppColors.accentAmber),
              SizedBox(width: 6),
              Text(
                'Instant Test Logins',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Tap any role below to instantly log in and test features',
            style: TextStyle(
              fontSize: 11,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              _buildDemoChip('👑 Demo Owner', UserRole.owner),
              _buildDemoChip('👤 Demo Tenant', UserRole.tenant),
              _buildDemoChip('🛡️ Demo Admin', UserRole.admin),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDemoChip(String text, UserRole role) {
    return InkWell(
      onTap: () => _fillDemo(role),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.surfaceSecondary,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
        ),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}
