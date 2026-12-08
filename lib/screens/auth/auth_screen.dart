import 'package:flutter/material.dart';
import '../../services/auth_service.dart';

// ── BRAND DESIGN TOKENS ─────────────────────────────────────
const Color kGreen        = Color(0xFF024425);
const Color kDarkGreen    = Color(0xFF003019);
const Color kGold         = Color(0xFFD4A843);
const Color kAccentGold   = Color(0xFFE1B878);
const Color kWhite        = Color(0xFFFFFFFF);
const Color kOffWhite     = Color(0xFFF7F9F7);
const Color kLightGrey    = Color(0xFFF3F5F3);
const Color kBorderGrey   = Color(0xFFE2E6E2);
const Color kTextGrey     = Color(0xFF6E7870);
const Color kTextDark     = Color(0xFF142018);
const Color kErrorRed     = Color(0xFFC62828);
const Color kSuccessGreen = Color(0xFF2E7D32);

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final AuthService _authService = AuthService();

  // Tab State: 0 = Sign In, 1 = Sign Up
  int _activeTab = 0;
  bool _isLoading = false;

  // Controllers - Sign In
  final TextEditingController _signInEmailController = TextEditingController();
  final TextEditingController _signInPasswordController = TextEditingController();
  bool _signInObscurePassword = true;

  // Controllers - Sign Up (Rider Only)
  final TextEditingController _signUpNameController = TextEditingController();
  final TextEditingController _signUpEmailController = TextEditingController();
  final TextEditingController _signUpPhoneController = TextEditingController();
  final TextEditingController _signUpPasswordController = TextEditingController();
  final TextEditingController _signUpConfirmPasswordController = TextEditingController();
  bool _signUpObscurePassword = true;
  bool _signUpObscureConfirmPassword = true;

  // Global Keys for Form Validation
  final GlobalKey<FormState> _signInFormKey = GlobalKey<FormState>();
  final GlobalKey<FormState> _signUpFormKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _signInEmailController.dispose();
    _signInPasswordController.dispose();
    _signUpNameController.dispose();
    _signUpEmailController.dispose();
    _signUpPhoneController.dispose();
    _signUpPasswordController.dispose();
    _signUpConfirmPasswordController.dispose();
    super.dispose();
  }

  // ── AUTH ACTIONS ──────────────────────────────────────────

  Future<void> _handleSignIn() async {
    if (!_signInFormKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    setState(() => _isLoading = true);
    try {
      await _authService.logIn(
        email: _signInEmailController.text.trim(),
        password: _signInPasswordController.text,
      );
    } catch (e) {
      if (mounted) {
        _showNotification(message: e.toString(), isError: true);
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _handleSignUp() async {
    if (!_signUpFormKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    setState(() => _isLoading = true);
    try {
      await _authService.signUp(
        email: _signUpEmailController.text.trim(),
        password: _signUpPasswordController.text,
        displayName: _signUpNameController.text.trim(),
        role: 'teen', // Strictly for rider
        phone: _signUpPhoneController.text.trim(),
      );
      if (mounted) {
        _showNotification(
          message: 'Rider account created successfully. Welcome to Teen Cabs.',
          isError: false,
        );
      }
    } catch (e) {
      if (mounted) {
        _showNotification(message: e.toString(), isError: true);
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _handleForgotPassword() async {
    final emailController = TextEditingController(text: _signInEmailController.text.trim());
    final formKey = GlobalKey<FormState>();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        bool sending = false;
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 24,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              decoration: const BoxDecoration(
                color: kWhite,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 44,
                        height: 4,
                        decoration: BoxDecoration(
                          color: kBorderGrey,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Row(
                      children: [
                        Icon(Icons.lock_reset_rounded, color: kGreen, size: 24),
                        SizedBox(width: 10),
                        Text(
                          'Reset Password',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: kGreen,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Enter your registered email address to receive a secure link to reset your account password.',
                      style: TextStyle(
                        fontSize: 13,
                        color: kTextGrey,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: emailController,
                      keyboardType: TextInputType.emailAddress,
                      style: const TextStyle(fontSize: 14, color: kTextDark),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return 'Please enter your email address.';
                        }
                        if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(val.trim())) {
                          return 'Please enter a valid email address.';
                        }
                        return null;
                      },
                      decoration: InputDecoration(
                        labelText: 'Email Address',
                        labelStyle: const TextStyle(color: kTextGrey, fontSize: 13),
                        hintText: 'rider@example.com',
                        hintStyle: TextStyle(color: kTextGrey.withValues(alpha: 0.6), fontSize: 13),
                        prefixIcon: const Icon(Icons.alternate_email_rounded, color: kGreen, size: 18),
                        filled: true,
                        fillColor: kLightGrey,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: kBorderGrey),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: kBorderGrey),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: kGreen, width: 1.6),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kGreen,
                          foregroundColor: kWhite,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: sending
                            ? null
                            : () async {
                                if (!formKey.currentState!.validate()) return;
                                setModalState(() => sending = true);
                                try {
                                  await _authService.sendPasswordResetEmail(
                                    email: emailController.text.trim(),
                                  );
                                  if (ctx.mounted) {
                                    Navigator.pop(ctx);
                                  }
                                  _showNotification(
                                    message: 'Password reset link sent to ${emailController.text.trim()}.',
                                    isError: false,
                                  );
                                } catch (e) {
                                  setModalState(() => sending = false);
                                  _showNotification(
                                    message: e.toString(),
                                    isError: true,
                                  );
                                }
                              },
                        child: sending
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(kWhite),
                                ),
                              )
                            : const Text(
                                'Send Reset Link',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.2,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showNotification({required String message, required bool isError}) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        elevation: 4,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        backgroundColor: isError ? kErrorRed : kSuccessGreen,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded,
              color: kWhite,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: kWhite,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── BUILD ─────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kOffWhite,
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildCompactBrandingHeader(),
                  const SizedBox(height: 16),
                  _buildSegmentedTabControl(),
                  const SizedBox(height: 18),
                  AnimatedCrossFade(
                    duration: const Duration(milliseconds: 220),
                    crossFadeState: _activeTab == 0
                        ? CrossFadeState.showFirst
                        : CrossFadeState.showSecond,
                    firstChild: _buildSignInCard(),
                    secondChild: _buildSignUpCard(),
                  ),
                  const SizedBox(height: 20),
                  _buildSafetyPledgeFooter(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ── COMPACT PROFESSIONAL BRANDING HEADER ───────────────────
  // Small, visible, neat, elegant, and space-efficient

  Widget _buildCompactBrandingHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Crisp Logo Mark
          Container(
            height: 46,
            width: 46,
            decoration: BoxDecoration(
              color: kGreen,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: kAccentGold,
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: kGreen.withValues(alpha: 0.15),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(11.5),
              child: Image.asset(
                'assets/logo.png',
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Brand Title + Rider Tag
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Text(
                    'TEEN CABS',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                      color: kGreen,
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: kGreen,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'RIDER',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        color: kAccentGold,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 1),
              const Text(
                'A FORGEIT GROUPS COMPANY',
                style: TextStyle(
                  fontSize: 8.5,
                  fontWeight: FontWeight.w700,
                  color: kTextGrey,
                  letterSpacing: 1.1,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── SEGMENTED TAB CONTROL ─────────────────────────────────

  Widget _buildSegmentedTabControl() {
    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: kWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kBorderGrey, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildTabButton(
              title: 'Sign In',
              index: 0,
              icon: Icons.login_rounded,
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _buildTabButton(
              title: 'Create Account',
              index: 1,
              icon: Icons.person_add_alt_1_rounded,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabButton({
    required String title,
    required int index,
    required IconData icon,
  }) {
    final isSelected = _activeTab == index;
    return GestureDetector(
      onTap: () {
        if (_activeTab != index) {
          setState(() {
            _activeTab = index;
          });
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeInOut,
        decoration: BoxDecoration(
          color: isSelected ? kGreen : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: kGreen.withValues(alpha: 0.2),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        alignment: Alignment.center,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 15,
              color: isSelected ? kAccentGold : kTextGrey,
            ),
            const SizedBox(width: 6),
            Text(
              title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: isSelected ? kWhite : kTextGrey,
                letterSpacing: -0.1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── SIGN IN CARD (RIDER) ──────────────────────────────────

  Widget _buildSignInCard() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: kWhite,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: kBorderGrey, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Form(
        key: _signInFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Rider Sign In',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: kGreen,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 3),
            const Text(
              'Enter your credentials to access your rides and matches.',
              style: TextStyle(
                fontSize: 12.5,
                color: kTextGrey,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 20),

            // Email Field
            _buildInputField(
              controller: _signInEmailController,
              label: 'Email Address',
              hint: 'rider@example.com',
              icon: Icons.alternate_email_rounded,
              keyboardType: TextInputType.emailAddress,
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return 'Please enter your email.';
                }
                if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(val.trim())) {
                  return 'Enter a valid email address.';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),

            // Password Field
            _buildInputField(
              controller: _signInPasswordController,
              label: 'Password',
              hint: 'Enter your password',
              icon: Icons.lock_outline_rounded,
              obscureText: _signInObscurePassword,
              suffixIcon: IconButton(
                icon: Icon(
                  _signInObscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: kTextGrey,
                  size: 19,
                ),
                onPressed: () {
                  setState(() {
                    _signInObscurePassword = !_signInObscurePassword;
                  });
                },
              ),
              validator: (val) {
                if (val == null || val.isEmpty) {
                  return 'Please enter your password.';
                }
                if (val.length < 6) {
                  return 'Password must be at least 6 characters.';
                }
                return null;
              },
            ),

            // Forgot Password Link
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _handleForgotPassword,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Forgot Password?',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: kGreen,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),

            // Submit Button
            _buildPrimaryButton(
              title: 'Sign In',
              onPressed: _isLoading ? null : _handleSignIn,
              isLoading: _isLoading,
            ),
          ],
        ),
      ),
    );
  }

  // ── SIGN UP CARD (RIDER ONLY) ─────────────────────────────

  Widget _buildSignUpCard() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: kWhite,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: kBorderGrey, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Form(
        key: _signUpFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Rider Registration',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: kGreen,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 3),
            const Text(
              'Register as a teen rider to book rides and connect with buddies.',
              style: TextStyle(
                fontSize: 12.5,
                color: kTextGrey,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 18),

            // Full Name Field
            _buildInputField(
              controller: _signUpNameController,
              label: 'Full Name',
              hint: 'e.g. Alex Morgan',
              icon: Icons.person_outline_rounded,
              keyboardType: TextInputType.name,
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return 'Please enter your full name.';
                }
                return null;
              },
            ),
            const SizedBox(height: 13),

            // Email Address Field
            _buildInputField(
              controller: _signUpEmailController,
              label: 'Email Address',
              hint: 'alex@example.com',
              icon: Icons.alternate_email_rounded,
              keyboardType: TextInputType.emailAddress,
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return 'Please enter an email address.';
                }
                if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(val.trim())) {
                  return 'Enter a valid email address.';
                }
                return null;
              },
            ),
            const SizedBox(height: 13),

            // Phone Number Field (Mandatory)
            _buildInputField(
              controller: _signUpPhoneController,
              label: 'Phone Number',
              hint: '10-digit mobile number',
              icon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return 'Please enter your phone number.';
                }
                final cleanDigits = val.replaceAll(RegExp(r'[^0-9]'), '');
                if (cleanDigits.length < 10) {
                  return 'Please enter a valid phone number (at least 10 digits).';
                }
                return null;
              },
            ),
            const SizedBox(height: 13),

            // Password Field
            _buildInputField(
              controller: _signUpPasswordController,
              label: 'Password',
              hint: 'Minimum 6 characters',
              icon: Icons.lock_outline_rounded,
              obscureText: _signUpObscurePassword,
              suffixIcon: IconButton(
                icon: Icon(
                  _signUpObscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: kTextGrey,
                  size: 19,
                ),
                onPressed: () {
                  setState(() {
                    _signUpObscurePassword = !_signUpObscurePassword;
                  });
                },
              ),
              validator: (val) {
                if (val == null || val.isEmpty) {
                  return 'Please enter a password.';
                }
                if (val.length < 6) {
                  return 'Password must be at least 6 characters.';
                }
                return null;
              },
            ),
            const SizedBox(height: 13),

            // Confirm Password Field
            _buildInputField(
              controller: _signUpConfirmPasswordController,
              label: 'Confirm Password',
              hint: 'Re-enter your password',
              icon: Icons.lock_outline_rounded,
              obscureText: _signUpObscureConfirmPassword,
              suffixIcon: IconButton(
                icon: Icon(
                  _signUpObscureConfirmPassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: kTextGrey,
                  size: 19,
                ),
                onPressed: () {
                  setState(() {
                    _signUpObscureConfirmPassword = !_signUpObscureConfirmPassword;
                  });
                },
              ),
              validator: (val) {
                if (val == null || val.isEmpty) {
                  return 'Please confirm your password.';
                }
                if (val != _signUpPasswordController.text) {
                  return 'Passwords do not match.';
                }
                return null;
              },
            ),
            const SizedBox(height: 15),

            // Safety Policy Notice
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: kLightGrey,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: kBorderGrey),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.verified_user_rounded,
                    size: 16,
                    color: kGreen,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'All accounts require phone verification for rider safety.',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: kTextGrey,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Submit Button
            _buildPrimaryButton(
              title: 'Create Account',
              onPressed: _isLoading ? null : _handleSignUp,
              isLoading: _isLoading,
            ),
          ],
        ),
      ),
    );
  }

  // ── INPUT FIELD HELPER ────────────────────────────────────

  Widget _buildInputField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    bool obscureText = false,
    Widget? suffixIcon,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: kTextDark,
          ),
        ),
        const SizedBox(height: 5),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscureText,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
            color: kTextDark,
          ),
          validator: validator,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              fontSize: 13,
              color: kTextGrey.withValues(alpha: 0.55),
            ),
            prefixIcon: Icon(icon, color: kGreen, size: 18),
            suffixIcon: suffixIcon,
            filled: true,
            fillColor: kLightGrey,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: kBorderGrey, width: 1),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: kBorderGrey, width: 1),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: kGreen, width: 1.5),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: kErrorRed, width: 1.2),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: kErrorRed, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  // ── PRIMARY BUTTON HELPER ─────────────────────────────────

  Widget _buildPrimaryButton({
    required String title,
    required VoidCallback? onPressed,
    required bool isLoading,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: kGreen,
          foregroundColor: kWhite,
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        onPressed: onPressed,
        child: isLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(kAccentGold),
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    size: 16,
                    color: kAccentGold,
                  ),
                ],
              ),
      ),
    );
  }

  // ── SAFETY PLEDGE FOOTER ──────────────────────────────────

  Widget _buildSafetyPledgeFooter() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 4,
              height: 4,
              decoration: const BoxDecoration(
                color: kAccentGold,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            const Text(
              'A FORGEIT GROUPS COMPANY',
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                color: kTextGrey,
                letterSpacing: 0.9,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              width: 4,
              height: 4,
              decoration: const BoxDecoration(
                color: kAccentGold,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Protected by end-to-end trip encryption and verified rider identity.',
          style: TextStyle(
            fontSize: 10,
            color: kTextGrey.withValues(alpha: 0.75),
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
