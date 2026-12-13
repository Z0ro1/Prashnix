import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/utils/ux_error_helper.dart';
import '../../../skill_tree/presentation/theme/prashnix_colors.dart';
import '../../../skill_tree/presentation/theme/prashnix_text_styles.dart';
import '../../data/repositories/auth_repository.dart';

class UpdatePasswordScreen extends ConsumerStatefulWidget {
  const UpdatePasswordScreen({super.key});

  @override
  ConsumerState<UpdatePasswordScreen> createState() => _UpdatePasswordScreenState();
}

class _UpdatePasswordScreenState extends ConsumerState<UpdatePasswordScreen> {
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleUpdatePassword() async {
    final password = _passwordController.text.trim();
    final confirm = _confirmPasswordController.text.trim();

    if (password.length < 6) {
      UxErrorHelper.show(
        context,
        const FormatException('Password must be at least 6 characters long.'),
      );
      return;
    }

    if (password != confirm) {
      UxErrorHelper.show(
        context,
        const FormatException('Passwords do not match. Please re-enter.'),
      );
      return;
    }

    FocusScope.of(context).unfocus();
    HapticFeedback.lightImpact();
    setState(() => _isLoading = true);

    try {
      await AuthRepository().updatePassword(newPassword: password);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Password updated successfully! Welcome back.'),
          backgroundColor: PrashnixColors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );

      context.go('/home');
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      UxErrorHelper.show(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          'Set New Password',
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
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: PrashnixColors.textPrimary),
          onPressed: () async {
            await AuthRepository().signOut();
            if (context.mounted) {
              context.go('/login');
            }
          },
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

              // Lock Icon Badge
              Center(
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: PrashnixColors.greenLight,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: PrashnixColors.green.withValues(alpha: 0.3),
                      width: 2.5,
                    ),
                  ),
                  child: const Center(
                    child: Icon(Icons.lock_reset_rounded, size: 44, color: PrashnixColors.greenShadow),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              const Text(
                'Create New Password',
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
                'Enter your new password below to secure your cadet account.',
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

              // New Password Field
              _buildPrashnixInputField(
                controller: _passwordController,
                label: 'NEW PASSWORD',
                hint: '••••••••',
                obscureText: _obscurePassword,
                onToggleVisibility: () => setState(() => _obscurePassword = !_obscurePassword),
              ),
              const SizedBox(height: 16),

              // Confirm Password Field
              _buildPrashnixInputField(
                controller: _confirmPasswordController,
                label: 'CONFIRM PASSWORD',
                hint: '••••••••',
                obscureText: _obscureConfirm,
                onToggleVisibility: () => setState(() => _obscureConfirm = !_obscureConfirm),
              ),
              const SizedBox(height: 32),

              // Prashnix 3D Tactile Submit Button
              _Prashnix3DSubmitButton(
                text: 'UPDATE PASSWORD',
                isLoading: _isLoading,
                onPressed: _isLoading ? null : _handleUpdatePassword,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPrashnixInputField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required bool obscureText,
    required VoidCallback onToggleVisibility,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 6),
          child: Text(
            label,
            style: const TextStyle(
              fontFamily: PrashnixTextStyles.displayFont,
              fontSize: 12,
              fontWeight: FontWeight.w900,
              color: Color(0xFF555555),
              letterSpacing: 0.6,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: PrashnixColors.border, width: 1.5),
          ),
          child: TextFormField(
            controller: controller,
            obscureText: obscureText,
            style: const TextStyle(
              fontFamily: PrashnixTextStyles.displayFont,
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Color(0xFF232B2B),
            ),
            cursorColor: PrashnixColors.green,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(
                fontFamily: PrashnixTextStyles.displayFont,
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xFFAFAFAF),
              ),
              prefixIcon: const Icon(Icons.lock_outline_rounded, color: Color(0xFFAFAFAF), size: 21),
              suffixIcon: IconButton(
                icon: Icon(
                  obscureText ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                  color: const Color(0xFFAFAFAF),
                  size: 20,
                ),
                onPressed: onToggleVisibility,
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            ),
          ),
        ),
      ],
    );
  }
}

class _Prashnix3DSubmitButton extends StatefulWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;

  const _Prashnix3DSubmitButton({
    required this.text,
    required this.onPressed,
    this.isLoading = false,
  });

  @override
  State<_Prashnix3DSubmitButton> createState() => _Prashnix3DSubmitButtonState();
}

class _Prashnix3DSubmitButtonState extends State<_Prashnix3DSubmitButton> {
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
      onTapUp: isDisabled ? null : (_) => setState(() => _isPressed = false),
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
