import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/constants/district_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/text_styles.dart';
import '../../../../core/state/user_state.dart';
import 'settings_screen.dart';
import '../../../gamification/presentation/widgets/user_avatar.dart';
import '../../../../core/l10n/app_strings.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final TextEditingController _usernameController = TextEditingController();
  String _selectedAvatar = '';
  String _selectedDistrict = 'Pune'; 

  List<String> get _districts => DistrictConstants.maharashtraDistricts;

  List<String> get _avatars => UserAvatar.availableAvatars;

  @override
  void initState() {
    super.initState();
    final user = ref.read(userStoreProvider);
    _usernameController.text = user.username;
    _selectedAvatar = user.avatarId.isNotEmpty
        ? UserAvatar.normalizeAvatarId(user.avatarId)
        : '';
    if (_districts.contains(user.selectedDistrict)) {
      _selectedDistrict = user.selectedDistrict;
    } else if (_districts.isNotEmpty) {
      _selectedDistrict = _districts.first;
    }
  }

  @override
  void dispose() {
    _usernameController.dispose();
    super.dispose();
  }

  void _saveProfile() {
    var trimmedUsername = _usernameController.text.trim();
    // Sanitize: strip HTML tags, line breaks, and control characters
    trimmedUsername = trimmedUsername
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll(RegExp(r'[\r\n\t]+'), ' ')
        .trim();

    final s = ref.read(appStringsProvider);
    if (trimmedUsername.isEmpty) {
      HapticFeedback.lightImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.usernameEmptyErr),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (trimmedUsername.length < 3) {
      HapticFeedback.lightImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.usernameShortErr),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (trimmedUsername.length > 25) {
      HapticFeedback.lightImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.usernameLongErr),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    HapticFeedback.mediumImpact();
    ref.read(userStoreProvider.notifier).updateProfile(
      username: trimmedUsername,
      avatarId: _selectedAvatar.isNotEmpty ? _selectedAvatar : UserAvatar.defaultAvatar,
      selectedDistrict: _selectedDistrict,
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(child: Text(s.profileUpdatedSnack)),
          ],
        ),
        backgroundColor: AppColors.primaryGreen,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appStringsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.backgroundDark : AppColors.backgroundLight;
    final surfaceColor = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final dimSurfaceColor = isDark ? AppColors.surfaceDimDark : AppColors.surfaceDimLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final textColor = isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    final mutedColor = isDark ? AppColors.textMutedDark : AppColors.textMutedLight;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        title: Text(
          s.editProfileTitle,
          style: AppTextStyles.h2.copyWith(color: textColor, fontWeight: FontWeight.bold),
        ),
        backgroundColor: bgColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: textColor),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.settings_outlined, color: mutedColor),
            onPressed: () {
              Navigator.push(
                context,
                CupertinoPageRoute(builder: (context) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.chooseAvatar, style: AppTextStyles.h3.copyWith(color: textColor)).animate().fade().slideX(),
              const SizedBox(height: 14),

              // Avatar Grid Card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: surfaceColor,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: borderColor, width: 1.5),
                  boxShadow: isDark ? null : AppColors.softCardShadow,
                ),
                child: GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                  ),
                  itemCount: _avatars.length,
                  itemBuilder: (context, index) {
                    final avatar = _avatars[index];
                    final isSelected = _selectedAvatar == avatar;
                    return GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() {
                          _selectedAvatar = avatar;
                        });
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelected ? AppColors.primaryGreen : borderColor,
                            width: isSelected ? 3 : 1.5,
                          ),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: AppColors.primaryGreen.withValues(alpha: 0.32),
                                    blurRadius: 10,
                                    spreadRadius: 1,
                                  ),
                                ]
                              : [],
                        ),
                        child: ClipOval(
                          child: Image.asset(
                            UserAvatar.resolveAvatarPath(avatar),
                            fit: BoxFit.cover,
                            errorBuilder: (ctx, error, stackTrace) => CircleAvatar(
                              backgroundColor: dimSurfaceColor,
                              child: Text(
                                '${index + 1}',
                                style: AppTextStyles.body.copyWith(
                                  color: isSelected ? AppColors.primaryGreen : mutedColor,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ).animate().fade(delay: (60 + index * 35).ms).scale();
                  },
                ),
              ).animate().fade(delay: 120.ms).slideY(begin: 0.05),

              const SizedBox(height: 28),

              Text(s.usernameLabel, style: AppTextStyles.h3.copyWith(color: textColor)).animate().fade(delay: 180.ms),
              const SizedBox(height: 10),
              _buildTextField(
                controller: _usernameController,
                hint: s.enterUsernameHint,
                icon: Icons.person_rounded,
                surfaceColor: surfaceColor,
                borderColor: borderColor,
                textColor: textColor,
                mutedColor: mutedColor,
              ).animate().fade(delay: 220.ms).slideY(begin: 0.06),

              const SizedBox(height: 22),

              Text(s.districtLabel, style: AppTextStyles.h3.copyWith(color: textColor)).animate().fade(delay: 260.ms),
              const SizedBox(height: 10),
              _buildDistrictDropdown(
                surfaceColor: surfaceColor,
                borderColor: borderColor,
                textColor: textColor,
                mutedColor: mutedColor,
              ).animate().fade(delay: 300.ms).slideY(begin: 0.06),

              const SizedBox(height: 36),

              GestureDetector(
                onTap: _saveProfile,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 17),
                  decoration: BoxDecoration(
                    color: AppColors.primaryGreen,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      const BoxShadow(
                        color: AppColors.greenDarkBevel,
                        offset: Offset(0, 4),
                        blurRadius: 0,
                      ),
                      BoxShadow(
                        color: AppColors.primaryGreen.withValues(alpha: 0.25),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      s.saveProfileCaps,
                      style: AppTextStyles.h2.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                ),
              ).animate().fade(delay: 340.ms).slideY(begin: 0.1, curve: Curves.easeOutBack),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    required Color surfaceColor,
    required Color borderColor,
    required Color textColor,
    required Color mutedColor,
  }) {
    return TextField(
      controller: controller,
      maxLength: 25,
      style: AppTextStyles.body.copyWith(color: textColor, fontWeight: FontWeight.w600),
      decoration: InputDecoration(
        counterText: '',
        filled: true,
        fillColor: surfaceColor,
        hintText: hint,
        hintStyle: AppTextStyles.body.copyWith(color: mutedColor),
        prefixIcon: Icon(icon, color: mutedColor),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: borderColor, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: borderColor, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.primaryGreen, width: 2),
        ),
      ),
    );
  }

  Widget _buildDistrictDropdown({
    required Color surfaceColor,
    required Color borderColor,
    required Color textColor,
    required Color mutedColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: 1.5),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedDistrict,
          isExpanded: true,
          dropdownColor: surfaceColor,
          icon: Icon(Icons.keyboard_arrow_down_rounded, color: mutedColor),
          style: AppTextStyles.body.copyWith(color: textColor, fontWeight: FontWeight.w600),
          items: _districts.map((String district) {
            return DropdownMenuItem<String>(
              value: district,
              child: Text(district),
            );
          }).toList(),
          onChanged: (String? newValue) {
            if (newValue != null) {
              setState(() {
                _selectedDistrict = newValue;
              });
            }
          },
        ),
      ),
    );
  }
}
