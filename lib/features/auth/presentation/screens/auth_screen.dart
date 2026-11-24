import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/utils/ux_error_helper.dart';
import '../../../skill_tree/presentation/theme/prashnix_colors.dart';
import '../../../skill_tree/presentation/theme/prashnix_text_styles.dart';
import '../providers/auth_provider.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _submit() async {
    if (_formKey.currentState!.validate()) {
      FocusScope.of(context).unfocus();

      final success = await ref.read(authProvider.notifier).authenticate(
            identifier: _identifierController.text.trim(),
            password: _passwordController.text,
          );

      if (!success && mounted) {
        final error = ref.read(authProvider).error;
        if (error != null) {
          _showError(error);
        }
      }
    }
  }

  void _showError(Object error) {
    UxErrorHelper.show(context, error);
  }

  void _showForgotPasswordSheet() {
    final emailCtrl = TextEditingController(text: _identifierController.text.trim());
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 24,
            right: 24,
            top: 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Pull Handle
              Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: PrashnixColors.border,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(height: 20),

              // Lock Icon Badge
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: PrashnixColors.blueLight,
                  shape: BoxShape.circle,
                  border: Border.all(color: PrashnixColors.blue.withValues(alpha: 0.3), width: 2),
                ),
                child: const Center(
                  child: Icon(Icons.lock_reset_rounded, color: PrashnixColors.blue, size: 34),
                ),
              ),
              const SizedBox(height: 16),

              const Text(
                'Reset Password',
                style: TextStyle(
                  fontFamily: PrashnixTextStyles.dinNext,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: PrashnixColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Enter your registered email and we will send you a secure password reset link.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: PrashnixTextStyles.dinNext,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: PrashnixColors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 24),

              _DuoTextField(
                controller: emailCtrl,
                label: 'EMAIL ADDRESS',
                hint: 'cadet@example.com',
                icon: Icons.alternate_email_rounded,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 24),

              Consumer(
                builder: (context, ref, child) {
                  final isLoading = ref.watch(authProvider).isLoading;
                  return _Duo3DButton(
                    text: 'SEND RESET LINK',
                    isLoading: isLoading,
                    backgroundColor: PrashnixColors.green,
                    shadowColor: PrashnixColors.greenShadow,
                    onPressed: isLoading
                        ? null
                        : () async {
                            final email = emailCtrl.text.trim();
                            final emailRegex = RegExp(r'^[\w\.\-]+@([\w\-]+\.)+[\w\-]{2,}$');
                            if (!emailRegex.hasMatch(email)) {
                              _showError('Please enter a valid email address.');
                              return;
                            }
                            FocusScope.of(context).unfocus();
                            final success = await ref.read(authProvider.notifier).resetPassword(email);
                            if (!context.mounted) return;
                            Navigator.pop(context);
                            if (success) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Password reset link sent! Check your inbox.'),
                                  backgroundColor: PrashnixColors.green,
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            } else {
                              final error = ref.read(authProvider).error;
                              if (error != null) _showError(error);
                            }
                          },
                  );
                },
              ),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    ).whenComplete(() => emailCtrl.dispose());
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    // authState.mode == AuthMode.signIn means user is logging into existing account
    // authState.mode == AuthMode.signUp means user is creating a new account
    final isLogInMode = authState.mode == AuthMode.signIn;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: PrashnixColors.greenLight,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: PrashnixColors.green.withValues(alpha: 0.3), width: 1.2),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.shield_rounded, size: 16, color: PrashnixColors.greenShadow),
                  SizedBox(width: 5),
                  Text(
                    'PRASHNIX',
                    style: TextStyle(
                      fontFamily: PrashnixTextStyles.dinNext,
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: PrashnixColors.greenShadow,
                      letterSpacing: 1.0,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 8),

                // ── 1. Mascot Greeting Header (Duolingo Style) ──────────────────
                _buildMascotHeader(isLogInMode),
                const SizedBox(height: 24),

                // ── 2. Duolingo Segmented Mode Switcher (Log In / Sign In) ─────
                _buildSegmentedSwitcher(isLogInMode),
                const SizedBox(height: 24),

                // ── 3. Form Input Fields ──────────────────────────────────────
                _DuoTextField(
                  controller: _identifierController,
                  label: 'EMAIL ADDRESS',
                  hint: 'cadet@example.com',
                  icon: Icons.alternate_email_rounded,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter your email';
                    }
                    if (!value.contains('@') || !value.contains('.')) {
                      return 'Please enter a valid email address';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                _DuoTextField(
                  controller: _passwordController,
                  label: 'PASSWORD',
                  hint: '••••••••',
                  icon: Icons.lock_outline_rounded,
                  isPassword: true,
                  textInputAction: isLogInMode ? TextInputAction.done : TextInputAction.next,
                  onSubmitted: isLogInMode ? (_) => _submit() : null,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter your password';
                    }
                    if (!isLogInMode && value.length < 6) {
                      return 'Password must be at least 6 characters';
                    }
                    return null;
                  },
                ),

                // Confirm Password Field (Only when creating new account)
                if (!isLogInMode) ...[
                  const SizedBox(height: 16),
                  _DuoTextField(
                    controller: _confirmPasswordController,
                    label: 'CONFIRM PASSWORD',
                    hint: '••••••••',
                    icon: Icons.lock_reset_rounded,
                    isPassword: true,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submit(),
                    validator: (value) {
                      if (!isLogInMode) {
                        if (value == null || value.isEmpty) {
                          return 'Please confirm your password';
                        }
                        if (value != _passwordController.text) {
                          return 'Passwords do not match';
                        }
                      }
                      return null;
                    },
                  ),
                ],

                // Forgot Password Link (Only in Log In mode)
                if (isLogInMode) ...[
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerRight,
                    child: GestureDetector(
                      onTap: _showForgotPasswordSheet,
                      child: const Padding(
                        padding: EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                        child: Text(
                          'FORGOT PASSWORD?',
                          style: TextStyle(
                            fontFamily: PrashnixTextStyles.dinNext,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: PrashnixColors.blue,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 24),

                // ── 4. Primary Button ──────────────────────────────
                _Duo3DButton(
                  text: isLogInMode ? 'Log In' : 'Create Account',
                  isLoading: authState.isLoading,
                  backgroundColor: PrashnixColors.green,
                  shadowColor: PrashnixColors.greenShadow,
                  icon: isLogInMode ? Icons.login_rounded : Icons.person_add_alt_1_rounded,
                  onPressed: authState.isLoading ? null : _submit,
                ),

                const SizedBox(height: 24),

                // ── 5. Clean OR Divider ─────────────────────────────────────────
                Row(
                  children: [
                    const Expanded(child: Divider(color: PrashnixColors.border, thickness: 1.0)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        'or',
                        style: TextStyle(
                          fontFamily: PrashnixTextStyles.dinNext,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: PrashnixColors.textMuted,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                    const Expanded(child: Divider(color: PrashnixColors.border, thickness: 1.0)),
                  ],
                ),

                const SizedBox(height: 16),

                // ── 6. Google Sign-In Quiet Secondary Button ───────────────────
                _Duo3DButton(
                  text: 'Continue with Google',
                  isLoading: false,
                  backgroundColor: Colors.white,
                  shadowColor: const Color(0xFFE2E8F0),
                  borderWidth: 1.0,
                  borderColor: PrashnixColors.border,
                  textColor: PrashnixColors.textPrimary,
                  leadingWidget: const _GoogleLogoWidget(size: 22),
                  onPressed: authState.isLoading
                      ? null
                      : () async {
                          FocusScope.of(context).unfocus();
                          final success = await ref.read(authProvider.notifier).signInWithGoogle();
                          if (!success && mounted) {
                            final error = ref.read(authProvider).error;
                            if (error != null) _showError(error);
                          }
                        },
                ),

                const SizedBox(height: 24),

                // ── 7. Toggle Mode Prompt ──────────────────────────────────────
                Center(
                  child: GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      ref.read(authProvider.notifier).toggleMode();
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
                      child: RichText(
                        textAlign: TextAlign.center,
                        text: TextSpan(
                          style: const TextStyle(
                            fontFamily: PrashnixTextStyles.dinNext,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: PrashnixColors.textSecondary,
                          ),
                          children: [
                            TextSpan(
                              text: isLogInMode
                                  ? "Don't have an account? "
                                  : "Already have an account? ",
                            ),
                            TextSpan(
                              text: isLogInMode ? "SIGN IN" : "LOG IN",
                              style: const TextStyle(
                                color: PrashnixColors.blue,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // Legal Links & Government Disclaimer
                const SizedBox(height: 16),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  children: [
                    GestureDetector(
                      onTap: () => context.push('/terms'),
                      child: const Text(
                        'Terms & Conditions',
                        style: TextStyle(
                          fontFamily: PrashnixTextStyles.dinNext,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: PrashnixColors.textMuted,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                    const Text(
                      '•',
                      style: TextStyle(
                        fontSize: 11,
                        color: PrashnixColors.textMuted,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => context.push('/privacy'),
                      child: const Text(
                        'Privacy Policy',
                        style: TextStyle(
                          fontFamily: PrashnixTextStyles.dinNext,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: PrashnixColors.textMuted,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                    const Text(
                      '•',
                      style: TextStyle(
                        fontSize: 11,
                        color: PrashnixColors.textMuted,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => context.push('/disclaimer'),
                      child: const Text(
                        'Disclaimer',
                        style: TextStyle(
                          fontFamily: PrashnixTextStyles.dinNext,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: PrashnixColors.textMuted,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Prashnix is an independent preparation app not affiliated with the Government of Maharashtra.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: PrashnixTextStyles.dinNext,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: PrashnixColors.textMuted,
                  ),
                ),

                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Helper: Mascot Header & Speech Bubble ──────────────────────────────────
  Widget _buildMascotHeader(bool isLogInMode) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Inspector Shinde Mascot
          Image.asset(
            'assets/mascot/mascot_morning.png',
            width: 76,
            height: 86,
            fit: BoxFit.contain,
          ),
          const SizedBox(width: 12),

          // Duolingo-style Speech Bubble with border & subtle shadow
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: PrashnixColors.border, width: 2),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0A000000),
                    offset: Offset(0, 3),
                    blurRadius: 6,
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isLogInMode
                        ? 'Welcome back, Cadet! 👮‍♂️'
                        : 'Jai Hind, Cadet! 👮‍♂️',
                    style: const TextStyle(
                      fontFamily: PrashnixTextStyles.dinNext,
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF232B2B),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    isLogInMode
                        ? 'Log in to protect your streak & daily practice.'
                        : 'Sign in to start your Maharashtra Police training!',
                    style: const TextStyle(
                      fontFamily: PrashnixTextStyles.dinNext,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: PrashnixColors.textSecondary,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Helper: Duolingo Segmented Mode Switcher ───────────────────────────────
  Widget _buildSegmentedSwitcher(bool isLogInMode) {
    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F2F5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: PrashnixColors.border, width: 1.5),
      ),
      child: Row(
        children: [
          // LOG IN Tab
          Expanded(
            child: GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                ref.read(authProvider.notifier).setMode(AuthMode.signIn);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                decoration: BoxDecoration(
                  color: isLogInMode ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: isLogInMode
                      ? const [
                          BoxShadow(
                            color: Color(0x14000000),
                            offset: Offset(0, 2),
                            blurRadius: 4,
                          ),
                        ]
                      : null,
                ),
                child: Center(
                  child: Text(
                    'LOG IN',
                    style: TextStyle(
                      fontFamily: PrashnixTextStyles.dinNext,
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: isLogInMode ? PrashnixColors.greenShadow : PrashnixColors.textSecondary,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ),
            ),
          ),

          // SIGN IN Tab (New Account creation)
          Expanded(
            child: GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                ref.read(authProvider.notifier).setMode(AuthMode.signUp);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                decoration: BoxDecoration(
                  color: !isLogInMode ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: !isLogInMode
                      ? const [
                          BoxShadow(
                            color: Color(0x14000000),
                            offset: Offset(0, 2),
                            blurRadius: 4,
                          ),
                        ]
                      : null,
                ),
                child: Center(
                  child: Text(
                    'SIGN IN',
                    style: TextStyle(
                      fontFamily: PrashnixTextStyles.dinNext,
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: !isLogInMode ? PrashnixColors.greenShadow : PrashnixColors.textSecondary,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Duolingo-Style 3D Tactile Button ──────────────────────────────────────────
class _Duo3DButton extends StatefulWidget {
  final String text;
  final VoidCallback? onPressed;
  final Color backgroundColor;
  final Color shadowColor;
  final Color textColor;
  final IconData? icon;
  final Widget? leadingWidget;
  final bool isLoading;
  final double borderWidth;
  final Color? borderColor;

  const _Duo3DButton({
    required this.text,
    required this.onPressed,
    this.backgroundColor = PrashnixColors.green,
    this.shadowColor = PrashnixColors.greenShadow,
    this.textColor = Colors.white,
    this.icon,
    this.leadingWidget,
    this.isLoading = false,
    this.borderWidth = 0,
    this.borderColor,
  });

  @override
  State<_Duo3DButton> createState() => _Duo3DButtonState();
}

class _Duo3DButtonState extends State<_Duo3DButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final bool isDisabled = widget.onPressed == null || widget.isLoading;
    final double bevel = _isPressed ? 1.0 : 4.0;
    final double topMargin = _isPressed ? 3.0 : 0.0;

    return GestureDetector(
      onTapDown: isDisabled
          ? null
          : (_) {
              HapticFeedback.lightImpact();
              setState(() => _isPressed = true);
            },
      onTapUp: isDisabled
          ? null
          : (_) {
              setState(() => _isPressed = false);
              widget.onPressed?.call();
            },
      onTapCancel: isDisabled
          ? null
          : () {
              setState(() => _isPressed = false);
            },
      onTap: isDisabled ? null : widget.onPressed,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 60),
        width: double.infinity,
        height: 50,
        margin: EdgeInsets.only(top: topMargin, bottom: 4.0 - topMargin),
        decoration: BoxDecoration(
          color: isDisabled && !widget.isLoading
              ? const Color(0xFFE5E5E5)
              : widget.backgroundColor,
          borderRadius: BorderRadius.circular(10),
          border: widget.borderWidth > 0 && widget.borderColor != null
              ? Border.all(color: widget.borderColor!, width: widget.borderWidth)
              : null,
          boxShadow: [
            BoxShadow(
              color: isDisabled && !widget.isLoading
                  ? const Color(0xFFCCCCCC)
                  : widget.shadowColor,
              offset: Offset(0, bevel),
              blurRadius: 0,
            ),
          ],
        ),
        child: Center(
          child: widget.isLoading
              ? SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: widget.textColor,
                  ),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (widget.leadingWidget != null) ...[
                      widget.leadingWidget!,
                      const SizedBox(width: 8),
                    ] else if (widget.icon != null) ...[
                      Icon(widget.icon, color: widget.textColor, size: 20),
                      const SizedBox(width: 8),
                    ],
                    Text(
                      widget.text,
                      style: TextStyle(
                        fontFamily: PrashnixTextStyles.dinNext,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: isDisabled && !widget.isLoading
                            ? const Color(0xFFAFAFAF)
                            : widget.textColor,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

// ── Duolingo-Style Form Input Field ───────────────────────────────────────────
class _DuoTextField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final bool isPassword;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final FormFieldValidator<String>? validator;

  const _DuoTextField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    this.isPassword = false,
    this.keyboardType,
    this.textInputAction,
    this.onSubmitted,
    this.validator,
  });

  @override
  State<_DuoTextField> createState() => _DuoTextFieldState();
}

class _DuoTextFieldState extends State<_DuoTextField> {
  bool _isFocused = false;
  bool _isPasswordVisible = false;

  @override
  Widget build(BuildContext context) {
    final borderColor = _isFocused ? PrashnixColors.blue : PrashnixColors.border;
    final bgColor = _isFocused ? const Color(0xFFF7FBFE) : const Color(0xFFF8FAFC);
    final iconColor = _isFocused ? PrashnixColors.blue : const Color(0xFFAFAFAF);

    return Focus(
      onFocusChange: (focused) => setState(() => _isFocused = focused),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 6),
            child: Text(
              widget.label,
              style: TextStyle(
                fontFamily: PrashnixTextStyles.dinNext,
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: _isFocused ? PrashnixColors.blue : const Color(0xFF555555),
                letterSpacing: 0.2,
              ),
            ),
          ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: borderColor,
                width: _isFocused ? 1.5 : 1.0,
              ),
            ),
            child: TextFormField(
              controller: widget.controller,
              obscureText: widget.isPassword && !_isPasswordVisible,
              keyboardType: widget.keyboardType,
              textInputAction: widget.textInputAction,
              onFieldSubmitted: widget.onSubmitted,
              style: const TextStyle(
                fontFamily: PrashnixTextStyles.dinNext,
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Color(0xFF232B2B),
              ),
              cursorColor: PrashnixColors.green,
              decoration: InputDecoration(
                hintText: widget.hint,
                hintStyle: const TextStyle(
                  fontFamily: PrashnixTextStyles.dinNext,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFFAFAFAF),
                ),
                prefixIcon: Icon(widget.icon, color: iconColor, size: 21),
                suffixIcon: widget.isPassword
                    ? IconButton(
                        icon: Icon(
                          _isPasswordVisible
                              ? Icons.visibility_off_rounded
                              : Icons.visibility_rounded,
                          color: const Color(0xFFAFAFAF),
                          size: 20,
                        ),
                        onPressed: () => setState(() => _isPasswordVisible = !_isPasswordVisible),
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                errorStyle: const TextStyle(
                  fontFamily: PrashnixTextStyles.dinNext,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: PrashnixColors.red,
                ),
              ),
              validator: widget.validator,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Google Logo Vector Widget ─────────────────────────────────────────────────
class _GoogleLogoWidget extends StatelessWidget {
  final double size;

  const _GoogleLogoWidget({this.size = 20});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
      ),
      child: Center(
        child: Text(
          'G',
          style: TextStyle(
            fontFamily: PrashnixTextStyles.dinNext,
            fontSize: size * 0.9,
            fontWeight: FontWeight.w900,
            color: const Color(0xFF4285F4),
          ),
        ),
      ),
    );
  }
}
