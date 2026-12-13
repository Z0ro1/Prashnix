import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/navigation/app_router.dart';
import '../../../profile/data/repositories/progress_repository.dart';
import '../../../profile/presentation/providers/settings_provider.dart';
import '../../../skill_tree/presentation/components/prashnix_audio_service.dart';
import '../../../skill_tree/presentation/theme/prashnix_colors.dart';
import '../../../skill_tree/presentation/theme/prashnix_text_styles.dart';

class WalkthroughScreen extends ConsumerStatefulWidget {
  const WalkthroughScreen({super.key});

  @override
  ConsumerState<WalkthroughScreen> createState() => _WalkthroughScreenState();
}

class _WalkthroughScreenState extends ConsumerState<WalkthroughScreen> {
  int _currentStep = 0;
  final int _totalSteps = 7; // Steps 0 to 6
  bool _isCompleting = false;

  Future<void> _completeWalkthrough() async {
    if (_isCompleting) return;
    _isCompleting = true;

    try {
      // 1. Persist walkthrough completion in SQLite
      await ProgressRepository().saveLocalState('has_seen_app_walkthrough', '1');
      // 2. Update router state cache so GoRouter redirect knows user is done
      ref.read(routerNotifierProvider).markWalkthroughSeen();
    } catch (e) {
      debugPrint('Error saving walkthrough flag: $e');
    }

    if (!mounted) return;
    // 3. Guaranteed navigation straight to HomeScreen
    context.go('/home');
  }

  void _nextStep() {
    HapticFeedback.lightImpact();
    PrashnixAudioService.playTap();
    if (_currentStep < _totalSteps - 1) {
      setState(() {
        _currentStep++;
      });
    } else {
      PrashnixAudioService.playNodeComplete();
      _completeWalkthrough();
    }
  }

  void _prevStep() {
    if (_currentStep > 0) {
      HapticFeedback.lightImpact();
      PrashnixAudioService.playTap();
      setState(() {
        _currentStep--;
      });
    }
  }

  void _switchLanguage(String lang) {
    HapticFeedback.selectionClick();
    PrashnixAudioService.playTap();
    ref.read(settingsProvider.notifier).setAppLanguage(lang);
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final isMarathi = settings.appLanguage == 'mr';
    // Strictly Light Theme as requested by user
    const bgColor = Color(0xFFF8F9FA);

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Column(
          children: [
            // ── Top Bar: Lesson-Style Glossy Progress Bar & Visible SKIP Pill ──
            _buildTopBar(isMarathi),

            // ── Main Content Area ───────────────────────────────────────────
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 280),
                  transitionBuilder: (child, animation) {
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0.06, 0),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    );
                  },
                  child: _buildStepContent(_currentStep, isMarathi),
                ),
              ),
            ),

            // ── Bottom Action Bar: Back & Next Buttons ───────────────────────
            _buildBottomBar(isMarathi),
          ],
        ),
      ),
    );
  }

  // ── Top Bar with Lesson-Style Glossy Progress Bar & Visible SKIP ─────────────
  Widget _buildTopBar(bool isMarathi) {
    final progress = (_currentStep + 1) / _totalSteps;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      color: Colors.white,
      child: Row(
        children: [
          // Lesson-Style Glossy Animated Progress Bar (identical to QuizProgressBar)
          Expanded(
            child: Container(
              height: 14,
              decoration: BoxDecoration(
                color: const Color(0xFFE5E7EB),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.black.withValues(alpha: 0.06), width: 1),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth * progress.clamp(0.08, 1.0);
                  return Stack(
                    children: [
                      // Active Green Fill with Gloss Highlight
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 350),
                        curve: Curves.easeOutCubic,
                        width: width,
                        decoration: BoxDecoration(
                          color: const Color(0xFF58CC02),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFF46A302), width: 1),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF58CC02).withValues(alpha: 0.35),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Container(
                          margin: const EdgeInsets.only(top: 1.5, bottom: 6.5, left: 3, right: 3),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.55),
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
          const SizedBox(width: 12),

          // Quick Language Toggle
          InkWell(
            onTap: () => _switchLanguage(isMarathi ? 'en' : 'mr'),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFCBD5E1), width: 1.2),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.translate_rounded, size: 14, color: PrashnixColors.blue),
                  const SizedBox(width: 4),
                  Text(
                    isMarathi ? 'मराठी' : 'EN',
                    style: const TextStyle(
                      fontFamily: PrashnixTextStyles.displayFont,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF334155),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),

          // Prominent & Visible SKIP Button on First Slide and Every Slide
          InkWell(
            onTap: () {
              HapticFeedback.lightImpact();
              PrashnixAudioService.playTap();
              _completeWalkthrough();
            },
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFCBD5E1), width: 1.5),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0xFFE2E8F0),
                    offset: Offset(0, 2),
                    blurRadius: 0,
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    isMarathi ? 'वगळा' : 'SKIP',
                    style: const TextStyle(
                      fontFamily: PrashnixTextStyles.displayFont,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF475569),
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.fast_forward_rounded, size: 14, color: Color(0xFF475569)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepContent(int step, bool isMarathi) {
    switch (step) {
      case 0:
        return _buildStep0Language(isMarathi);
      case 1:
        return _buildStep1Mission(isMarathi);
      case 2:
        return _buildStep2Roadmap(isMarathi);
      case 3:
        return _buildStep3Hearts(isMarathi);
      case 4:
        return _buildStep4Streak(isMarathi);
      case 5:
        return _buildStep5Leagues(isMarathi);
      case 6:
        return _buildStep6Ready(isMarathi);
      default:
        return const SizedBox.shrink();
    }
  }

  // ── Circular Inspector Shinde Officer Medallion ─────────────────────────────
  // Solves the cutout issue completely: Uniform circular avatar with gold/khaki border
  Widget _buildInspectorMedallion(String assetPath, {Color ringColor = const Color(0xFFD97706)}) {
    return Column(
      children: [
        Container(
          width: 136,
          height: 136,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white,
            border: Border.all(color: ringColor, width: 3.5),
            boxShadow: [
              BoxShadow(
                color: ringColor.withValues(alpha: 0.3),
                offset: const Offset(0, 4),
                blurRadius: 0,
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                offset: const Offset(0, 8),
                blurRadius: 16,
              ),
            ],
          ),
          child: ClipOval(
            child: Container(
              color: const Color(0xFFFFFBEB),
              child: Transform.scale(
                scale: 1.15, // Scales out any square borders or raw image cutoff edges
                child: Image.asset(
                  assetPath,
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                ),
              ),
            ),
          ),
        )
            .animate()
            .scale(duration: 350.ms, curve: Curves.easeOutBack),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFCBD5E1), width: 1.2),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.shield_rounded, size: 13, color: Color(0xFFD97706)),
                const SizedBox(width: 5),
                Text(
                  ref.watch(settingsProvider).appLanguage == 'mr'
                      ? 'इन्स्पेक्टर शिंदे • मार्गदर्शक'
                      : 'Inspector Shinde • Mentor',
                  style: const TextStyle(
                    fontFamily: PrashnixTextStyles.displayFont,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF334155),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ── Step 0: Language Selection ──────────────────────────────────────────────
  Widget _buildStep0Language(bool isMarathi) {
    return Column(
      key: const ValueKey(0),
      children: [
        const SizedBox(height: 12),
        _buildInspectorMedallion('assets/mascot/mascot_morning.png', ringColor: const Color(0xFFD97706)),
        const SizedBox(height: 16),
        _buildSpeechCard(
          title: isMarathi ? 'जय हिंद, भावी अधिकाऱ्यांनो!' : 'Jai Hind, Future Officers!',
          body: isMarathi
              ? 'मी इन्स्पेक्टर शिंदे! महाराष्ट्र पोलीस भरतीची संपूर्ण तयारी आता सोपी झाली आहे. ॲप कोणत्या भाषेत समजून घ्यायला आवडेल?'
              : 'I am Inspector Shinde! Maharashtra Police Bharti prep is now structured and easy. Which language do you prefer for the tour?',
        ),
        const SizedBox(height: 20),
        // Language Choice Cards
        Row(
          children: [
            Expanded(
              child: _buildChoiceCard(
                label: isMarathi ? '🚩 मराठी' : '🚩 Marathi',
                badge: isMarathi ? 'पोलीस भरतीसाठी शिफारस' : 'Recommended for Police Bharti',
                isSelected: isMarathi,
                onTap: () {
                  _switchLanguage('mr');
                  _nextStep();
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildChoiceCard(
                label: '🌐 English',
                badge: 'English Medium',
                isSelected: !isMarathi,
                onTap: () {
                  _switchLanguage('en');
                  _nextStep();
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ── Step 1: The Mission & PYQ ───────────────────────────────────────────────
  Widget _buildStep1Mission(bool isMarathi) {
    return Column(
      key: const ValueKey(1),
      children: [
        const SizedBox(height: 12),
        _buildInspectorMedallion('assets/mascot/mascot_morning.png', ringColor: const Color(0xFF2563EB)),
        const SizedBox(height: 16),
        _buildSpeechCard(
          badge: isMarathi ? 'मिशन: खाकी वर्दी' : 'MISSION: KHAKI UNIFORM',
          badgeColor: const Color(0xFF2563EB),
          title: isMarathi ? 'केवळ ग्राउंड नाही, लेखीही फोडा!' : 'Not Just Ground, Master Written!',
          body: isMarathi
              ? 'मित्रा, नुसता १६०० मीटर धावून पोलीस होता येत नाही! लेखी परीक्षेत ९०+ गुण मिळवण्यासाठी प्रश्निक्सवर रोज सराव करावा लागेल. सर्व ३६ जिल्ह्यांचे मागील १० वर्षांचे प्रश्न उपलब्ध आहेत!'
              : 'Cadet, running 1600 meters alone won\'t earn the Khaki! To score 90+ in written exam, practice daily on Prashnix. 10+ years of PYQs from all 36 Maharashtra districts are right here!',
        ),
        const SizedBox(height: 16),
        _buildStructuredInfoCard([
          (Icons.library_books_rounded, const Color(0xFF2563EB), isMarathi ? 'मागील वर्षांचे अधिकृत प्रश्नसंच' : 'Maharashtra Police Official PYQ Papers', isMarathi ? '३६ जिल्ह्यांच्या मागील सर्व प्रश्नपत्रिका' : 'Official papers from all 36 Maharashtra districts'),
          (Icons.category_rounded, const Color(0xFF16A34A), isMarathi ? 'मराठी व्याकरण, गणित, बुद्धिमत्ता व GK' : 'Marathi Grammar, Math, Reasoning & GK', isMarathi ? 'परीक्षेच्या बदलत्या पॅटर्ननुसार रचना' : 'Structured per latest police exam syllabus'),
        ]),
      ],
    );
  }

  // ── Step 2: Learning Roadmap & Checkpoints ──────────────────────────────────
  Widget _buildStep2Roadmap(bool isMarathi) {
    return Column(
      key: const ValueKey(2),
      children: [
        const SizedBox(height: 12),
        _buildInspectorMedallion('assets/mascot/mascot_afternoon.png', ringColor: const Color(0xFF16A34A)),
        const SizedBox(height: 16),
        _buildSpeechCard(
          badge: isMarathi ? 'रोडमॅप सिस्टीम' : 'Roadmap System',
          badgeColor: const Color(0xFF16A34A),
          title: isMarathi ? 'पाऊल दर पाऊल वर्दीकडे!' : 'Step-by-Step Towards Khaki!',
          body: isMarathi
              ? 'हा आहे तुझा अभ्यास रोडमॅप! प्रत्येक युनिटमध्ये छोटे-छोटे धडे आहेत. एक धडा पूर्ण कर, पुढचा अनलॉक कर. मधे-मधे मिळणाऱ्या पेट्यांतून (Chests) बोनस XP गोळा कर!'
              : 'This is your study roadmap! Each unit breaks syllabus into bite-sized lessons. Complete a lesson to unlock the next. Crack mystery reward chests along the way for bonus XP!',
        ),
        const SizedBox(height: 16),
        _buildStructuredInfoCard([
          (Icons.route_rounded, const Color(0xFF16A34A), isMarathi ? 'विषयानुसार पद्धतशीर युनिट्स' : 'Sequential Topic-Wise Checkpoints', isMarathi ? 'पाऊल दर पाऊल संपूर्ण अभ्यासक्रम कव्हर' : 'Progress smoothly from basics to advanced'),
          (Icons.card_giftcard_rounded, const Color(0xFFD97706), isMarathi ? 'युनिट पूर्ण होताच +१०० XP बोनस चेस्ट' : '+100 XP Bonus Reward Chests', isMarathi ? 'प्रत्येक चेकपॉईंटवर रिवॉर्ड्स' : 'Bonus points at unit milestones'),
        ]),
      ],
    );
  }

  // ── Step 3: Hearts System ───────────────────────────────────────────────────
  Widget _buildStep3Hearts(bool isMarathi) {
    return Column(
      key: const ValueKey(3),
      children: [
        const SizedBox(height: 12),
        _buildInspectorMedallion('assets/mascot/mascot_night.png', ringColor: const Color(0xFFDC2626)),
        const SizedBox(height: 16),
        _buildSpeechCard(
          badge: isMarathi ? 'हार्ट्स आणि ऊर्जा' : 'Heart Energy Rules',
          badgeColor: const Color(0xFFDC2626),
          title: isMarathi ? 'सावधान! हार्ट्सचे नियम समजून घ्या' : 'Attention! Heart Energy Rules',
          body: isMarathi
              ? 'तुझ्याकडे ५ हार्ट्स असतात. नवीन धडा सुरू करायला २ हार्ट्स लागतात. आनंदाची बातमी: चुकीच्या उत्तरावर हार्ट्स कमी होत नाहीत! हार्ट्स संपल्यास ४ तासांनी आपोआप मिळतात किंवा मोफत ॲडने लगेच भरा!'
              : 'You have a maximum of 5 Hearts. Starting a new lesson costs 2 Hearts. Good news: You NEVER lose hearts on wrong answers! If you run out, they regenerate every 4 hours or refill via a short ad!',
        ),
        const SizedBox(height: 16),
        _buildStructuredInfoCard([
          (Icons.favorite_rounded, const Color(0xFFDC2626), isMarathi ? '५ कमाल हार्ट्स • धड्यासाठी २ हार्ट्स' : '5 Max Hearts • 2 Hearts per New Lesson', isMarathi ? 'धडा सुरू करण्यासाठी ऊर्जा' : 'Required to begin a new lesson node'),
          (Icons.shield_rounded, const Color(0xFF16A34A), isMarathi ? 'चुकीच्या उत्तरावर हार्ट कट नाही (नो पेनल्टी)' : 'Zero Penalty: Wrong Answers Won\'t Drain Hearts', isMarathi ? 'बिनधास्त सराव करा, घाबरू नका' : 'Practice fearlessly without losing hearts'),
          (Icons.timer_rounded, const Color(0xFF2563EB), isMarathi ? 'दर ४ तासांनी १ हार्ट किंवा मोफत ॲड रीफिल' : 'Passive 4-Hour Regen or Free Ad Refill', isMarathi ? 'कधीही सराव थांबू नये म्हणून सोय' : 'Keep practicing without interruptions'),
        ]),
      ],
    );
  }

  // ── Step 4: Daily Streak Discipline ─────────────────────────────────────────
  Widget _buildStep4Streak(bool isMarathi) {
    return Column(
      key: const ValueKey(4),
      children: [
        const SizedBox(height: 12),
        _buildInspectorMedallion('assets/mascot/mascot_evening.png', ringColor: const Color(0xFFEA580C)),
        const SizedBox(height: 16),
        _buildSpeechCard(
          badge: isMarathi ? 'खाकीची शिस्त' : 'Police Discipline',
          badgeColor: const Color(0xFFEA580C),
          title: isMarathi ? 'रोजचा सराव = वर्दी नक्की!' : 'Daily Streak = Guaranteed Khaki!',
          body: isMarathi
              ? 'पोलीस ड्युटीला खाडा चालत नाही, तसाच तुझ्या अभ्यासालाही नाही! दररोज रात्री १२ च्या आधी किमान १ धडा सोडवून स्ट्रीक चालू ठेवा. खंड पडल्यास स्ट्रीक फ्रीझ (Streak Freeze) तुमची ढाल बनेल!'
              : 'Police duty takes no breaks, and neither does your prep! Complete at least 1 lesson before midnight IST every day to keep your Streak flame alive. Use Streak Freeze as your shield!',
        ),
        const SizedBox(height: 16),
        _buildStructuredInfoCard([
          (Icons.local_fire_department_rounded, const Color(0xFFEA580C), isMarathi ? 'दररोज रात्री १२:०० च्या आधी १ धडा पूर्ण करा' : 'Practice 1 lesson before 11:59 PM IST', isMarathi ? 'सातत्य हीच यशाची खरी किल्ली आहे' : 'Consistency unlocks top performance'),
          (Icons.ac_unit_rounded, const Color(0xFF0284C7), isMarathi ? 'स्ट्रीक फ्रीझ - सुट्टीच्या दिवशीही स्ट्रीक सुरक्षित' : 'Streak Freeze shields your streak if missed', isMarathi ? 'अचानक काम आल्यास स्ट्रीक तुटत नाही' : 'Protects your streak during busy emergency days'),
        ]),
      ],
    );
  }

  // ── Step 5: Leagues & Sunday Mock Test ──────────────────────────────────────
  Widget _buildStep5Leagues(bool isMarathi) {
    return Column(
      key: const ValueKey(5),
      children: [
        const SizedBox(height: 12),
        _buildInspectorMedallion('assets/mascot/mascot_completed.png', ringColor: const Color(0xFFD97706)),
        const SizedBox(height: 16),
        _buildSpeechCard(
          badge: isMarathi ? 'लीग व साप्ताहिक परीक्षा' : 'Leagues & Sunday Mock',
          badgeColor: const Color(0xFFD97706),
          title: isMarathi ? 'जिल्हा अव्वल व्हा, चॅम्पियन बना!' : 'Top Your District, Become Champion!',
          body: isMarathi
              ? 'कांस्य (Bronze) ते चॅम्पियन (Champion) अशा ५ लीगमध्ये स्पर्धा करा! XP मिळवून तुमच्या जिल्ह्याच्या क्रमवारीत वर चढा. आणि दर रविवारी साप्ताहिक मॉक टेस्ट देऊन +१००० XP बोनस मिळवा!'
              : 'Compete across 5 competitive leagues: Bronze to Champion! Earn XP to top your district leaderboard. And don\'t miss the Sunday Weekly Mock Test for a massive +1000 XP bonus!',
        ),
        const SizedBox(height: 16),
        _buildStructuredInfoCard([
          (Icons.emoji_events_rounded, const Color(0xFFD97706), isMarathi ? '५ स्पर्धात्मक लीग स्तर (कांस्य ते चॅम्पियन)' : '5 Competitive League Tiers (Bronze to Champion)', isMarathi ? 'दर आठवड्याला उच्च लीगमध्ये बढती मिळवा' : 'Climb to higher leagues every week'),
          (Icons.assignment_turned_in_rounded, const Color(0xFF16A34A), isMarathi ? 'रविवार साप्ताहिक १०० गुणांची परीक्षा (+१००० XP)' : 'Sunday 100-Mark Timed Exam (+1000 XP Bonus)', isMarathi ? 'पूर्ण १०० गुणांची टेस्ट व हार्ट्स रीफिल' : 'Full exam simulation + full heart refill'),
        ]),
      ],
    );
  }

  // ── Step 6: Ready for Duty CTA ──────────────────────────────────────────────
  Widget _buildStep6Ready(bool isMarathi) {
    return Column(
      key: const ValueKey(6),
      children: [
        const SizedBox(height: 12),
        _buildInspectorMedallion('assets/mascot/mascot_completed.png', ringColor: const Color(0xFF16A34A)),
        const SizedBox(height: 16),
        _buildSpeechCard(
          badge: isMarathi ? 'अभिनंदन कॅडेट!' : 'Congratulations Cadet!',
          badgeColor: const Color(0xFF16A34A),
          title: isMarathi ? 'आता ड्युटीवर हजर व्हा!' : 'Now Report for Duty!',
          body: isMarathi
              ? 'सर्व नियम समजले ना? आता वेळ वाया न घालवता पहिला धडा सोडवा. मी इन्स्पेक्टर शिंदे नेहमी तुमच्या पाठीशी आहे. यंदा खाकी वर्दी आपल्याच अंगावर चढली पाहिजे! जय हिंद!'
              : 'Got the drills down? No more wasting time—tackle your very first lesson now. Inspector Shinde has your back all the way to Maharashtra Police training academy! Jai Hind!',
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: const Color(0xFFF0FDF4),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFF86EFAC), width: 1.5),
          ),
          child: Row(
            children: [
              const Icon(Icons.stars_rounded, size: 32, color: Color(0xFF16A34A)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  isMarathi
                      ? '🎯 आजचा पहिला धडा सोडवा आणि +१५ XP मिळवा!'
                      : '🎯 Complete your first lesson today for +15 XP!',
                  style: const TextStyle(
                    fontFamily: PrashnixTextStyles.displayFont,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF166534),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ── Speech Bubble Dialogue Card ─────────────────────────────────────────────
  Widget _buildSpeechCard({
    String? badge,
    Color badgeColor = PrashnixColors.green,
    required String title,
    required String body,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.8),
        boxShadow: const [
          BoxShadow(
            color: Color(0xFFE2E8F0),
            offset: Offset(0, 4),
            blurRadius: 0,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (badge != null) ...[
            Text(
              badge,
              style: TextStyle(
                fontFamily: PrashnixTextStyles.displayFont,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: badgeColor,
                letterSpacing: 0.2,
              ),
            ),
            const SizedBox(height: 6),
          ],
          Text(
            title,
            style: const TextStyle(
              fontFamily: PrashnixTextStyles.displayFont,
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Color(0xFF0F172A),
              height: 1.25,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            body,
            style: const TextStyle(
              fontFamily: PrashnixTextStyles.displayFont,
              fontSize: 14,
              height: 1.4,
              fontWeight: FontWeight.w400,
              color: Color(0xFF475569),
            ),
          ),
        ],
      ),
    );
  }

  // ── Clean Structured Info Card ──────────────────────────────────────────────
  Widget _buildStructuredInfoCard(List<(IconData, Color, String, String)> items) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.0),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            offset: Offset(0, 2),
            blurRadius: 4,
          ),
        ],
      ),
      child: Column(
        children: items.asMap().entries.map((entry) {
          final index = entry.key;
          final item = entry.value;
          final isLast = index == items.length - 1;

          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              border: isLast ? null : const Border(
                bottom: BorderSide(color: Color(0xFFF1F5F9), width: 1.0),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: item.$2.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(item.$1, size: 20, color: item.$2),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.$3,
                        style: const TextStyle(
                          fontFamily: PrashnixTextStyles.displayFont,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.$4,
                        style: const TextStyle(
                          fontFamily: PrashnixTextStyles.displayFont,
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  // ── Language Choice Card ────────────────────────────────────────────────────
  Widget _buildChoiceCard({
    required String label,
    required String badge,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFF0FDF4) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? const Color(0xFF22C55E) : const Color(0xFFE2E8F0),
            width: isSelected ? 2.5 : 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected ? const Color(0xFF16A34A).withValues(alpha: 0.3) : const Color(0xFFE2E8F0),
              offset: const Offset(0, 3),
              blurRadius: 0,
            ),
          ],
        ),
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(
                fontFamily: PrashnixTextStyles.displayFont,
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: isSelected ? const Color(0xFF15803D) : const Color(0xFF1E293B),
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFFDCFCE7) : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                badge,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: PrashnixTextStyles.displayFont,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? const Color(0xFF166534) : const Color(0xFF64748B),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Bottom Action Bar (Back / Continue Buttons) ──────────────────────────────
  Widget _buildBottomBar(bool isMarathi) {
    final isLastStep = _currentStep == _totalSteps - 1;
    final nextText = isLastStep
        ? (isMarathi ? 'मिशन सुरू करा! 🚀' : 'Start Mission! 🚀')
        : (isMarathi ? 'पुढे ➔' : 'Continue ➔');

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(
            color: Color(0xFFE2E8F0),
            width: 1.5,
          ),
        ),
      ),
      child: Row(
        children: [
          if (_currentStep > 0) ...[
            // Back Button
            InkWell(
              onTap: _prevStep,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color(0xFFCBD5E1),
                    width: 1.5,
                  ),
                ),
                child: const Icon(
                  Icons.arrow_back_rounded,
                  size: 22,
                  color: Color(0xFF475569),
                ),
              ),
            ),
            const SizedBox(width: 12),
          ],

          // Next / Complete Button (Reliably Navigates to HomeScreen)
          Expanded(
            child: InkWell(
              onTap: _nextStep,
              borderRadius: BorderRadius.circular(18),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 15),
                decoration: BoxDecoration(
                  color: const Color(0xFF58CC02),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0xFF46A302),
                      offset: Offset(0, 4),
                      blurRadius: 0,
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Text(
                  nextText,
                  style: const TextStyle(
                    fontFamily: PrashnixTextStyles.displayFont,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: 0.5,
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
