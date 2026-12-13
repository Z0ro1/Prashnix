import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../skill_tree/presentation/theme/prashnix_colors.dart';
import '../../../skill_tree/presentation/theme/prashnix_text_styles.dart';
import '../providers/auth_provider.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _emailController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _handleSendResetLink() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      HapticFeedback.lightImpact();
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter your email address.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (!email.contains('@') || !email.contains('.')) {
      HapticFeedback.lightImpact();
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid email address.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    FocusScope.of(context).unfocus();
    HapticFeedback.lightImpact();
    setState(() => _isLoading = true);

    try {
      final success = await ref.read(authProvider.notifier).resetPassword(email);

      if (!mounted) return;

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Password reset link sent! Check your inbox.'),
            backgroundColor: PrashnixColors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
        Navigator.maybePop(context);
      } else {
        final error = ref.read(authProvider).error;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error?.toString() ?? 'Failed to send reset link. Try again.'),
            backgroundColor: PrashnixColors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: PrashnixColors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          'Reset Password',
          style: TextStyle(
            fontFamily: PrashnixTextStyles.displayFont,
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: PrashnixColors.textPrimary,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: PrashnixColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 16),

              // Prashnix Lock Badge
              Center(
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: PrashnixColors.blueLight,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: PrashnixColors.blue.withValues(alpha: 0.3),
                      width: 2.5,
                    ),
                  ),
                  child: const Center(
                    child: Icon(Icons.lock_reset_rounded, size: 44, color: PrashnixColors.blue),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              const Text(
                'Forgot Your Password?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: PrashnixTextStyles.displayFont,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: PrashnixColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),

              const Text(
                'Enter your email address and we will send you a link to reset your password.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: PrashnixTextStyles.displayFont,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: PrashnixColors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 32),

              // Email Input Field
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: PrashnixColors.border, width: 1.5),
                ),
                child: TextFormField(
                  controller: _emailController,
                  style: const TextStyle(
                    fontFamily: PrashnixTextStyles.displayFont,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF232B2B),
                  ),
                  cursorColor: PrashnixColors.green,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'EMAIL ADDRESS',
                    labelStyle: TextStyle(
                      fontFamily: PrashnixTextStyles.displayFont,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF555555),
                      letterSpacing: 0.6,
                    ),
                    hintText: 'cadet@example.com',
                    hintStyle: TextStyle(
                      fontFamily: PrashnixTextStyles.displayFont,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFAFAFAF),
                    ),
                    prefixIcon: Icon(Icons.alternate_email_rounded, color: Color(0xFFAFAFAF), size: 21),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  ),
                ),
              ),
              const SizedBox(height: 28),

              // Prashnix 3D Tactile Button
              _PrashnixResetButton(
                text: 'SEND RESET LINK',
                isLoading: _isLoading,
                onPressed: _isLoading ? null : _handleSendResetLink,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PrashnixResetButton extends StatefulWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;

  const _PrashnixResetButton({
    required this.text,
    required this.onPressed,
    this.isLoading = false,
  });

  @override
  State<_PrashnixResetButton> createState() => _PrashnixResetButtonState();
}

class _PrashnixResetButtonState extends State<_PrashnixResetButton> {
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
            },
      onTapCancel: isDisabled ? null : () => setState(() => _isPressed = false),
      onTap: isDisabled ? null : widget.onPressed,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 60),
        width: double.infinity,
        height: 50,
        margin: EdgeInsets.only(top: topMargin, bottom: 4.0 - topMargin),
        decoration: BoxDecoration(
          color: isDisabled && !widget.isLoading
              ? const Color(0xFFE5E5E5)
              : PrashnixColors.green,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: isDisabled && !widget.isLoading
                  ? const Color(0xFFCCCCCC)
                  : PrashnixColors.greenShadow,
              offset: Offset(0, bevel),
              blurRadius: 0,
            ),
          ],
        ),
        child: Center(
          child: widget.isLoading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                )
              : Text(
                  widget.text,
                  style: const TextStyle(
                    fontFamily: PrashnixTextStyles.displayFont,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: 1.0,
                  ),
                ),
        ),
      ),
    );
  }
}
