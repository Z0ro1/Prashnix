import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/profile/presentation/providers/settings_provider.dart';

/// Reactive localization provider backed by [settingsProvider].
final appStringsProvider = Provider<AppStrings>((ref) {
  final lang = ref.watch(settingsProvider.select((s) => s.appLanguage));
  return AppStrings.fromCode(lang);
});

/// Central bilingual UI strings and label localizer supporting English (`en`) and Marathi (`mr`).
/// When [isMarathi] is false, UI getters and database UI-label translators guarantee
/// pure English output with zero Devanagari text outside quiz lesson question content.
class AppStrings {
  final bool isMarathi;

  const AppStrings({required this.isMarathi});

  factory AppStrings.fromCode(String code) => AppStrings(isMarathi: code != 'en');

  static final RegExp _devanagariRegex = RegExp(r'[\u0900-\u097F]');

  static bool containsDevanagari(String text) => _devanagariRegex.hasMatch(text);

  /// Converts Marathi digits (`०-९`) to ASCII digits (`0-9`) when English UI is active.
  static String normalizeDigits(String input, {required bool isMarathi}) {
    if (isMarathi) return input;
    const marathiDigits = ['०', '१', '२', '३', '४', '५', '६', '७', '८', '९'];
    var out = input;
    for (int i = 0; i < 10; i++) {
      out = out.replaceAll(marathiDigits[i], '$i');
    }
    return out;
  }

  /// Helper that chooses between English and Marathi strings cleanly.
  String t(String en, String mr) => isMarathi ? mr : en;

  // ── Navigation Bar & Shared Actions ────────────────────────────────────
  String get navHome => t('Home', 'मुख्य पृष्ठ');
  String get navMistakes => t('Mistakes', 'चुका');
  String get navLeague => t('League', 'लीग');
  String get navWeeklyTest => t('Weekly Test', 'साप्ताहिक चाचणी');
  String get navProfile => t('Profile', 'प्रोफाइल');

  String get back => t('Back', 'मागे');
  String get homeTooltip => t('Home', 'मुख्य पृष्ठ');
  String get goToHomeScreen => t('Go to Home Screen', 'मुख्य पृष्ठावर जा');
  String get backToPreviousScreen => t('Back to Previous Screen', 'मागील पृष्ठावर जा');
  String get cancel => t('Cancel', 'रद्द करा');
  String get cancelCaps => t('CANCEL', 'रद्द करा');
  String get close => t('Close', 'बंद करा');
  String get closeCaps => t('CLOSE', 'बंद करा');
  String get retryCaps => t('RETRY', 'पुन्हा प्रयत्न करा');
  String get tryAgain => t('Try Again', 'पुन्हा प्रयत्न करा');
  String get gotItCaps => t('GOT IT', 'समजले');
  String get keepItUpCaps => t('KEEP IT UP!', 'असेच सुरू ठेवा!');
  String get continueCaps => t('CONTINUE', 'पुढे सुरू ठेवा');
  String get checkCaps => t('CHECK', 'तपासा');
  String get quitCaps => t('QUIT', 'बाहेर पडा');
  String get deleteCaps => t('DELETE', 'हटवा');
  String get removeCaps => t('REMOVE', 'काढा');
  String get logOutCaps => t('LOG OUT', 'लॉग आउट');

  // ── DB / Curriculum UI Label Translators ───────────────────────────────
  static const Map<String, List<String>> _subjectPairs = {
    'general_studies': ['General Studies', 'सामान्य अभ्यास'],
    'math': ['Mathematics', 'गणित'],
    'arithmetic': ['Arithmetic', 'अंकगणित'],
    'marathi': ['Marathi Grammar', 'मराठी व्याकरण'],
    'gk': ['General Knowledge', 'सामान्य ज्ञान'],
    'reasoning': ['Mental Ability', 'बुद्धिमत्ता चाचणी'],
    'english': ['English Grammar', 'इंग्रजी व्याकरण'],
    'history': ['History', 'इतिहास'],
    'geography': ['Geography', 'भूगोल'],
    'polity': ['Polity & Constitution', 'राज्यशास्त्र'],
    'science': ['General Science', 'सामान्य विज्ञान'],
    'current_affairs': ['Current Affairs', 'चालू घडामोडी'],
  };

  /// Localizes subject tags across Mistake Bank chips, Saved Cards, and Analytics.
  String localizeSubject(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return isMarathi ? 'सामान्य अभ्यास' : 'General Studies';
    }
    final lower = trimmed.toLowerCase();
    String? key;
    if (lower == 'general studies' || trimmed == 'सामान्य अभ्यास') {
      key = 'general_studies';
    } else if (lower.contains('math') || trimmed.contains('गणित')) {
      key = lower.contains('अंकगणित') || trimmed == 'अंकगणित' ? 'arithmetic' : 'math';
    } else if (lower == 'marathi' || lower.contains('marathi grammar') || trimmed.contains('मराठी व्याकरण')) {
      key = 'marathi';
    } else if (lower == 'gk' || lower.contains('general knowledge') || trimmed.contains('सामान्य ज्ञान')) {
      key = 'gk';
    } else if (lower.contains('reasoning') || lower.contains('mental ability') || trimmed.contains('बुद्धिमत्ता')) {
      key = 'reasoning';
    } else if (lower == 'english' || lower.contains('english grammar') || trimmed.contains('इंग्रजी व्याकरण')) {
      key = 'english';
    } else if (lower.contains('history') || trimmed.contains('इतिहास')) {
      key = 'history';
    } else if (lower.contains('geography') || trimmed.contains('भूगोल')) {
      key = 'geography';
    } else if (lower.contains('polity') || trimmed.contains('राज्यशास्त्र')) {
      key = 'polity';
    } else if (lower.contains('science') || trimmed.contains('विज्ञान')) {
      key = 'science';
    } else if (lower.contains('current affairs') || trimmed.contains('चालू घडामोडी')) {
      key = 'current_affairs';
    }

    if (key != null) {
      final pair = _subjectPairs[key]!;
      return isMarathi ? pair[1] : pair[0];
    }

    if (!isMarathi && containsDevanagari(trimmed)) {
      return 'General Studies';
    }
    return trimmed;
  }

  /// Replaces common Marathi curriculum/exam UI phrases with English when [isMarathi] is false,
  /// ensuring zero Devanagari UI text leaks from database unit/node/weekly-test headings.
  String localizeCurriculumText(String raw, {int? unitNumber, String fallbackEn = 'Police Bharti Practice'}) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return unitNumber != null
          ? (isMarathi ? 'पोलीस भरती PYQ प्रश्नपत्रिका' : 'Unit $unitNumber • Police Bharti PYQ Papers')
          : fallbackEn;
    }

    if (isMarathi) return trimmed;

    var out = normalizeDigits(trimmed, isMarathi: false);
    const replacements = <List<String>>[
      ['महाराष्ट्र पोलीस भरती १००-प्रश्न साप्ताहिक चाचणी', 'Maharashtra Police Bharti 100-Question Weekly Test'],
      ['महाराष्ट्र पोलीस भरती साप्ताहिक महासराव चाचणी', 'Maharashtra Police Bharti Weekly Championship Test'],
      ['साप्ताहिक महासराव १०० प्रश्न चाचणी', 'Weekly 100-Question Mock Championship'],
      ['साप्ताहिक महासराव चाचणी', 'Weekly Mock Championship Test'],
      ['साप्ताहिक महासराव', 'Weekly Mock Championship'],
      ['पोलीस भरती PYQ प्रश्नपत्रिका', 'Police Bharti PYQ Papers'],
      ['संपूर्ण सराव चाचणी', 'Complete Practice Test'],
      ['संपूर्ण सराव', 'Complete Practice'],
      ['सामान्य ज्ञान व राज्यशास्त्र', 'GK & Indian Polity'],
      ['मराठी व्याकरण', 'Marathi Grammar'],
      ['बुद्धिमत्ता चाचणी', 'Reasoning Ability'],
      ['बुद्धिमत्ता', 'Reasoning'],
      ['अंकगणित व बुद्धिमत्ता', 'Maths & Reasoning'],
      ['अंकगणित', 'Mathematics'],
      ['महाराष्ट्राचा इतिहास', 'Maharashtra History'],
      ['महाराष्ट्राचा भूगोल', 'Maharashtra Geography'],
      ['राज्यशास्त्र व प्रशासन', 'Polity & Governance'],
      ['सामान्य ज्ञान', 'General Knowledge'],
      ['राज्यशास्त्र', 'Indian Polity'],
      ['सामान्य विज्ञान', 'General Science'],
      ['चालू घडामोडी', 'Current Affairs'],
      ['इतिहास', 'History'],
      ['भूगोल', 'Geography'],
      ['विज्ञान', 'Science'],
      ['गणित', 'Mathematics'],
      ['प्रश्नपत्रिका', 'Question Paper'],
      ['पोलीस भरती', 'Police Bharti'],
      ['नागपूर शहर पोलीस', 'Nagpur City Police'],
      ['पुणे शहर पोलीस', 'Pune City Police'],
      ['मुंबई शहर पोलीस', 'Mumbai City Police'],
      ['ठाणे शहर पोलीस', 'Thane City Police'],
      ['पायाभूत संकल्पना व सराव', 'Foundational Concepts & Practice'],
      ['संकल्पना दृढीकरण', 'Concept Reinforcement'],
      ['मध्यम काठिण्य पातळी सराव', 'Medium Difficulty Practice'],
      ['प्रगत प्रश्न व PYQ सराव', 'Advanced & PYQ Practice'],
      ['वेग व अचूकता महासराव', 'Speed & Accuracy Drill'],
      ['संमिश्र महासराव (Boss)', 'Mixed 4-Subject Boss'],
      ['संमिश्र महासराव', 'Mixed 4-Subject Boss'],
      ['पायाभूत संच', 'Foundation Set'],
      ['मध्यम सराव संच', 'Standard Practice Set'],
      ['महासराव संच', 'Mastery Drill Set'],
      ['महासराव', 'Mastery Drill'],
      ['नोड अंतिम उजळणी व परीक्षा', 'Final Revision & Test'],
      ['विशेष सराव चाचणी', 'Special Practice Test'],
      ['अंतिम कौशल्य सराव', 'Final Mastery Practice'],
      ['सराव भाग', 'Practice Part'],
      ['संच', 'Set'],
      ['पायाभूत', 'Foundation'],
      ['सराव', 'Practice'],
      ['भाग', 'Part'],
      ['चाचणी', 'Test'],
      ['पेपर', 'Paper'],
      ['पोलीस', 'Police'],
      ['शहर', 'City'],
      ['गट क्र', 'Group No.'],
      ['गट', 'Group'],
      ['पुणे', 'Pune'],
      ['नागपूर', 'Nagpur'],
      ['मुंबई', 'Mumbai'],
      ['ठाणे', 'Thane'],
      ['नाशिक', 'Nashik'],
    ];

    for (final pair in replacements) {
      out = out.replaceAll(pair[0], pair[1]);
    }

    if (containsDevanagari(out)) {
      final hashMatch = RegExp(r'#\d+').firstMatch(out);
      final partMatch = RegExp(r'\(Part\s*\d+\)|\b\d{4}\b').firstMatch(out);
      final suffix = hashMatch?.group(0) ?? partMatch?.group(0) ?? '';
      if (unitNumber != null) {
        return suffix.isNotEmpty
            ? 'Police Bharti PYQ Papers $suffix'.trim()
            : 'Unit $unitNumber • Police Bharti PYQ Papers';
      }
      return suffix.isNotEmpty ? '$fallbackEn $suffix'.trim() : fallbackEn;
    }

    return out.replaceAll(RegExp(r'\s{2,}'), ' ').trim();
  }

  // ── Splash & Auth ──────────────────────────────────────────────────────
  String get splashStarting => t('Starting session...', 'सत्र सुरू करत आहे...');
  String get splashLoadingData => t('Loading curriculum & progress...', 'अभ्यासक्रम व प्रगती लोड होत आहे...');
  String get splashReady => t('Ready! Launching...', 'तयार आहे! सुरू करत आहोत...');
  String get splashSubtitle => t('Maharashtra Police Bharti Exam Prep', 'महाराष्ट्र पोलीस भरती परीक्षा');

  String get resetPasswordTitle => t('Reset Password', 'पासवर्ड रीसेट करा');
  String get resetPasswordDesc => t(
        'Enter your registered email and we will send you a secure password reset link.',
        'तुमचा नोंदणीकृत ईमेल प्रविष्ट करा; आम्ही तुम्हाला पासवर्ड रीसेट लिंक पाठवू.',
      );
  String get emailAddressLabel => t('EMAIL ADDRESS', 'ईमेल पत्ता');
  String get sendResetLinkCaps => t('SEND RESET LINK', 'रीसेट लिंक पाठवा');
  String get validEmailErr => t('Please enter a valid email address.', 'कृपया वैध ईमेल पत्ता प्रविष्ट करा.');
  String get resetLinkSentSnack => t('Password reset link sent! Check your inbox.', 'पासवर्ड रीसेट लिंक पाठवली! तुमचा इनबॉक्स तपासा.');
  String get enterEmailErr => t('Please enter your email', 'कृपया तुमचा ईमेल प्रविष्ट करा');
  String get passwordLabel => t('PASSWORD', 'पासवर्ड');
  String get enterPasswordErr => t('Please enter your password', 'कृपया तुमचा पासवर्ड प्रविष्ट करा');
  String get passwordLengthErr => t('Password must be at least 6 characters', 'पासवर्ड किमान ६ अक्षरांचा असावा');
  String get confirmPasswordLabel => t('CONFIRM PASSWORD', 'पासवर्डची पुष्टी करा');
  String get confirmPasswordErr => t('Please confirm your password', 'कृपया पासवर्डची पुष्टी करा');
  String get passwordsMismatchErr => t('Passwords do not match', 'पासवर्ड जुळत नाहीत');
  String get forgotPasswordCaps => t('FORGOT PASSWORD?', 'पासवर्ड विसरलात?');
  String get logInLabel => t('Log In', 'लॉग इन');
  String get createAccountLabel => t('Create Account', 'नवीन खाते तयार करा');
  String get orLabel => t('or', 'किंवा');
  String get continueWithGoogle => t('Continue with Google', 'Google सह पुढे जा');
  String get noAccountPrompt => t("Don't have an account? ", 'खाते नाही का? ');
  String get haveAccountPrompt => t('Already have an account? ', 'आधीपासून खाते आहे का? ');
  String get signInCaps => t('SIGN IN', 'नोंदणी करा');
  String get logInCaps => t('LOG IN', 'लॉग इन');
  String get disclaimerShort => t('Disclaimer', 'अस्वीकरण');
  String get authIndependentNotice => t(
        'Prashnix is an independent preparation app not affiliated with the Government of Maharashtra.',
        'प्रश्निक्स हे स्वतंत्र परीक्षा तयारी ॲप असून महाराष्ट्र शासनाशी संलग्न नाही.',
      );
  String get welcomeBackCadet => t('Welcome back, Cadet! 👮‍♂️', 'पुन्हा स्वागत आहे, कॅडेट! 👮‍♂️');
  String get jaiHindCadet => t('Jai Hind, Cadet! 👮‍♂️', 'जय हिंद, कॅडेट! 👮‍♂️');
  String get loginSubtitle => t('Log in to protect your streak & daily practice.', 'तुमची स्ट्रीक व दैनिक सराव जपण्यासाठी लॉग इन करा.');
  String get signupSubtitle => t('Sign in to start your Maharashtra Police training!', 'महाराष्ट्र पोलीस परीक्षा तयारी सुरू करण्यासाठी साइन अप करा!');

  // ── Home Screen & Skill Tree ───────────────────────────────────────────
  String unitTag(int unitNumber) =>
      isMarathi ? 'घटक $unitNumber • पोलीस भरती' : 'UNIT $unitNumber • POLICE BHARTI';
  String get unitDefaultDescription =>
      t('General Knowledge • Marathi Grammar • Reasoning', 'सामान्य ज्ञान • मराठी व्याकरण • बुद्धिमत्ता चाचणी');
  String guidebookToast(String unitTitle) =>
      isMarathi ? 'मार्गदर्शक: $unitTitle - महत्त्वाचे मुद्दे व नोंदी' : 'Guidebook: $unitTitle - Key concepts & notes';
  String get noUnitsAvailable => t('No curriculum units available.', 'अभ्यासक्रम घटक उपलब्ध नाहीत.');
  String get pullDownReload => t('Pull down to reload curriculum.', 'अभ्यासक्रम लोड करण्यासाठी खाली खेचा.');
  String errorLoadingCurriculum(Object err) =>
      isMarathi ? 'अभ्यासक्रम लोड करताना त्रुटी: $err' : 'Error loading curriculum: $err';

  String get mascotCompleted => t('Congrats!', 'अभिनंदन!');
  String get mascotReady => t('Ready to practice?', 'तयार आहात का?');
  String lessonTooltip(int current, int total) =>
      isMarathi ? 'धडा $current / $total' : 'Lesson $current / $total';
  String get startPractice => t('Start Practice', 'सराव सुरू करा');
  String lessonNumberOfTotal(int current, int total) =>
      isMarathi ? 'धडा $current पैकी $total' : 'LESSON $current OF $total';
  String get activeNodeDesc => t(
        'Complete questions to extend your streak shield and claim +25 XP! Cost: 2 Hearts.',
        'तुमची स्ट्रीक टिकवण्यासाठी आणि +25 XP मिळवण्यासाठी प्रश्न सोडवा! खर्च: २ हार्ट्स.',
      );
  String startLessonButton(int number) =>
      isMarathi ? 'धडा $number सुरू करा (२ हार्ट्स)' : 'START LESSON $number (2 Hearts)';

  String get practiceCompletedNodeCaps => t('PRACTICE COMPLETED NODE', 'पूर्ण झालेला घटक सराव');
  String get completedNodeDesc => t(
        'You have completed all lessons in this node! You can practice again anytime to sharpen your skills. Cost: 2 Hearts.',
        'तुम्ही या घटकातील सर्व धडे पूर्ण केले आहेत! अधिक सरावासाठी तुम्ही पुन्हा सराव करू शकता. खर्च: २ हार्ट्स.',
      );
  String get practiceAgainButton => t('PRACTICE AGAIN (2 Hearts)', 'पुन्हा सराव करा (२ हार्ट्स)');
  String lockedNodeMessage(String title) => isMarathi
      ? '"$title" अनलॉक करण्यासाठी मागील धडे पूर्ण करा.'
      : 'Complete previous lessons to unlock "$title".';

  String get milestoneCompleted => t('Milestone Completed!', 'टप्पा पूर्ण झाला!');
  String get milestoneAlreadyClaimedDesc => t(
        'You have already claimed your +100 XP bonus for this milestone chest. Keep learning to unlock new sections!',
        'तुम्ही या टप्प्याचा +100 XP बोनस आधीच घेतला आहे. पुढील विभाग अनलॉक करण्यासाठी सराव सुरू ठेवा!',
      );
  String get milestoneChestUnlocked => t('Milestone Chest Unlocked!', 'बोनस चेस्ट अनलॉक झाली!');
  String get milestoneChestDesc => t(
        'Outstanding work mastering this section! Claim your +100 XP milestone bonus!',
        'हा विभाग उत्तमरीत्या पूर्ण केल्याबद्दल अभिनंदन! तुमचा +100 XP बोनस मिळवा!',
      );
  String get claimingCaps => t('CLAIMING...', 'मिळवत आहे...');
  String get claimRewardCaps => t('CLAIM REWARD (+100 XP)', 'रिवॉर्ड घ्या (+100 XP)');

  // ── Hearts / Streak / XP Modals ────────────────────────────────────────
  String get needHeartsTitle => t('Need 2 Hearts to Play!', 'खेळण्यासाठी २ हार्ट्स आवश्यक!');
  String needHeartsDesc(int hearts) => isMarathi
      ? 'प्रत्येक धड्यासाठी २ हार्ट्स लागतात. तुमच्याकडे सध्या $hearts / 5 हार्ट्स आहेत.'
      : 'Each lesson costs 2 hearts. You currently have $hearts / 5 hearts.';
  String dailyAdsCount(int used, int maxAds, int remaining) => isMarathi
      ? 'दैनिक जाहिराती: $used / $maxAds ($remaining शिल्लक)'
      : 'Daily Ads: $used / $maxAds ($remaining left)';
  String dailyRewardedAdsCount(int used, int maxAds, int remaining) => isMarathi
      ? 'दैनिक रिवॉर्ड जाहिराती: $used / $maxAds ($remaining शिल्लक)'
      : 'Daily Rewarded Ads: $used / $maxAds ($remaining remaining)';
  String get dailyAdLimitReached => t('Daily ad limit reached (Max 4/day)', 'दैनिक जाहिरात मर्यादा संपली (कमाल ४/दिवस)');
  String get dailyAdLimitSnack =>
      t('Daily ad limit reached (Max 4 ads/day). Resets at midnight IST.', 'दैनिक जाहिरात मर्यादा संपली (कमाल ४/दिवस). मध्यरात्री रीसेट होईल.');
  String get allAdsWatchedDesc => t(
        'You have watched all 4 ads for today.\nHearts refill 1 every 2 hours or fully at midnight IST.',
        'तुम्ही आजच्या सर्व ४ जाहिराती पाहिल्या आहेत.\nदर २ तासांनी १ हार्ट मिळतो किंवा मध्यरात्री पूर्ण भरतात.',
      );
  String get loadingAdCaps => t('LOADING AD...', 'जाहिरात लोड होत आहे...');
  String get watchAdCaps => t('WATCH AD (+2 HEARTS)', 'जाहिरात पहा (+२ हार्ट्स)');
  String heartsEarnedSnack(int total) => isMarathi
      ? '+२ हार्ट्स मिळाले! तुमच्याकडे आता $total हार्ट्स आहेत'
      : '+2 Hearts Earned! You now have $total hearts';
  String heartsClaimedSnack(int total) => isMarathi
      ? '+२ हार्ट्स मिळाले! ($total हार्ट्स)'
      : '+2 Hearts Claimed! ($total hearts)';
  String get dailyLimitReachedShort => t('Daily limit reached (Max 4/day)', 'दैनिक मर्यादा संपली (कमाल ४/दिवस)');
  String get couldNotClaimHearts => t(
        'Could not claim hearts. Daily ad limit reached or hearts full.',
        'हार्ट्स मिळू शकले नाहीत. दैनिक मर्यादा पूर्ण झाली आहे किंवा हार्ट्स पूर्ण आहेत.',
      );
  String heartsHeader(int hearts) => isMarathi ? 'हार्ट्स: $hearts / 5' : 'Hearts: $hearts / 5';
  String get heartsModalDesc => t(
        'Each lesson costs 2 hearts. Hearts refill 1 per 2 hours (or fully at midnight IST). No hearts lost on wrong answers!',
        'प्रत्येक धड्यासाठी २ हार्ट्स लागतात. दर २ तासांनी १ हार्ट आपोआप मिळतो. चुकीच्या उत्तरावर हार्ट्स कमी होत नाहीत!',
      );
  String get heartsFull => t('Hearts are full (5/5)', 'हार्ट्स पूर्ण भरले आहेत (5/5)');
  String get refillOptionsAndPractice => t('REFILL OPTIONS & PRACTICE', 'रीफिल पर्याय व सराव');

  String streakDaysTitle(int count) => isMarathi ? '$count दिवसांची स्ट्रीक!' : '$count Day Streak!';
  String get streakDoneToday => t(
        'Practiced today! Streak is safe!',
        'आजचा सराव पूर्ण! स्ट्रीक सुरक्षित आहे!',
      );
  String get streakSavePrompt => t(
        'Save your streak! Complete 1 lesson before 12:00 AM IST',
        'स्ट्रीक वाचवा! १२:०० AM आधी १ धडा सोडवा',
      );
  String streakFreezeCount(int freezes) => isMarathi ? 'स्ट्रीक फ्रीझ ($freezes / 2)' : 'Streak Freeze ($freezes / 2)';
  String get streakFreezeDesc => t('Protects your streak if you miss a day.', 'एखाद्या दिवशी सराव चुकल्यास स्ट्रीक सुरक्षित ठेवतो.');
  String get equipCaps => t('EQUIP', 'घ्या');
  String get fullFreezeCaps => t('FULL', 'पूर्ण');
  String get freezeEquippedSnack => t('+1 Streak Freeze Equipped!', '+1 स्ट्रीक फ्रीझ जोडला!');

  String totalXpTitle(int xp) => isMarathi ? '$xp एकूण XP' : '$xp Total XP';
  String get xpModalDesc => t(
        'Earn XP by completing daily lessons, weekly tests, and milestone chests.',
        'दैनिक धडे, साप्ताहिक चाचण्या आणि बोनस चेस्ट पूर्ण करून XP मिळवा.',
      );
  String weeklyXpEarned(int weeklyXp) => isMarathi
      ? 'या आठवड्यात: $weeklyXp XP मिळवले'
      : 'This Week: $weeklyXp XP earned';
  String xpToNextTier(int xpNeeded, String tierName) => isMarathi
      ? '$tierName साठी आणखी $xpNeeded XP आवश्यक'
      : '$xpNeeded XP needed to reach $tierName';
  String get viewLeagueLeaderboard => t('VIEW LEAGUE LEADERBOARD', 'लीग लीडरबोर्ड पहा');

  // ── Weekly Test Screen ─────────────────────────────────────────────────
  String get liveNowBadge => t('LIVE NOW', 'आता लाइव्ह');
  String get championshipBadge => t('100-MARK CHAMPIONSHIP', '१००-गुणांची महास्पर्धा');
  String get sundayReminderSet => t('Sunday Exam Reminder Set!', 'रविवार परीक्षेची आठवण सेट केली!');
  String get sundayReminderSetDesc => t(
        'We will notify you on Sunday at 9:00 AM when the test opens.',
        'रविवारी सकाळी ९:०० वाजता चाचणी सुरू झाल्यावर आम्ही तुम्हाला सूचित करू.',
      );
  String get sundayReminderCancelled => t('Reminder Cancelled', 'आठवण रद्द केली');
  String get sundayReminderCancelledDesc => t(
        'Sunday exam notification has been removed.',
        'रविवारच्या परीक्षेची सूचना काढून टाकली आहे.',
      );
  String get testCurrentlyOpen => t('Test is Currently Open!', 'चाचणी सध्या सुरू आहे!');
  String get officialTestStartsIn => t('Official Mock Test Starts In:', 'अधिकृत मॉक टेस्ट सुरू होण्यास वेळ:');
  String get examCategory => t('Exam Category', 'परीक्षा प्रकार');
  String get testBlueprint => t('100-Mark Blueprint', '१००-गुणांची रूपरेषा');
  String get questionsLabel => t('Questions', 'प्रश्न');
  String get minutesLabel => t('Minutes', 'मिनिटे');
  String get totalMarksLabel => t('Total Marks', 'एकूण गुण');
  String get championshipRewards => t('Championship Rewards', 'स्पर्धेतील बक्षिसे');
  String get plus1000Xp => t('+1000 XP', '+1000 XP');
  String get stateRank => t('State Rank', 'राज्य क्रमवारी');
  String get fullReset => t('Full Reset', 'पूर्ण हार्ट्स रीसेट');
  String get startOfficialMockTest => t('START OFFICIAL 100-MOCK TEST', 'अधिकृत १००-गुणांची चाचणी सुरू करा');
  String get testCompletedCaps => t('TEST COMPLETED', 'चाचणी पूर्ण झाली');
  String get alreadyCompletedTestSnack => t(
        'You have already completed this week\'s mock test! Next test unlocks when the countdown ends.',
        'तुम्ही या आठवड्याची चाचणी आधीच पूर्ण केली आहे! पुढील चाचणी काउंटडाउन संपल्यावर सुरू होईल.',
      );
  String completedScoreText(int? score, int total) {
    if (score != null) {
      return isMarathi
          ? 'गुण: $score / $total • तुम्ही या आठवड्याची सराव चाचणी सबमिट केली आहे.'
          : 'Score: $score / $total • You have submitted this week\'s mock test.';
    }
    return t(
      'You have submitted this week\'s championship test.',
      'तुम्ही या आठवड्याची महासराव चाचणी सबमिट केली आहे.',
    );
  }

  String nextTestUnlocksIn(String formattedDuration) => isMarathi
      ? 'पुढील चाचणी सुरू होण्यास: $formattedDuration'
      : 'Next test unlocks in: $formattedDuration';

  List<String> get weeklySubjectChips => isMarathi
      ? const ['मराठी: २५', 'सामान्य ज्ञान: २५', 'अंकगणित: २५', 'बुद्धिमत्ता: २५']
      : const ['Marathi: 25', 'GK: 25', 'Math: 25', 'Reasoning: 25'];

  String formatWeeklyDate(DateTime d) {
    if (isMarathi) {
      const marathiMonths = [
        '',
        'जानेवारी',
        'फेब्रुवारी',
        'मार्च',
        'एप्रिल',
        'मे',
        'जून',
        'जुलै',
        'ऑगस्ट',
        'सप्टेंबर',
        'ऑक्टोबर',
        'नोव्हेंबर',
        'डिसेंबर',
      ];
      const marathiDays = [
        '',
        'सोमवार',
        'मंगळवार',
        'बुधवार',
        'गुरुवार',
        'शुक्रवार',
        'शनिवार',
        'रविवार',
      ];
      return '${marathiDays[d.weekday]}, ${d.day} ${marathiMonths[d.month]} ${d.year}';
    }
    const enMonths = [
      '',
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    const enDays = [
      '',
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    return '${enDays[d.weekday]}, ${d.day} ${enMonths[d.month]} ${d.year}';
  }

  // ── Mistake Bank, Mistake Card, Retry Sprint & Saved Questions ─────────
  String get mistakeBank => t('Mistake Bank', 'चुकांची बँक');
  String mistakesToFix(int count) =>
      isMarathi ? '$count चुका दुरुस्त करा' : '$count mistakes to fix';
  String get loadingData => t('Loading data...', 'डेटा लोड होत आहे...');
  String get allLabel => t('All', 'सर्व');
  String quickSprintCaps(int count) =>
      isMarathi ? 'त्वरित सराव ($count चुका)' : 'QUICK SPRINT ($count MISTAKES)';
  String get flawlessTitle => t('Flawless!', 'उत्कृष्ट!');
  String get flawlessSubtitle => t(
        'You have zero pending mistakes.\nKeep up the perfect streak!',
        'तुमच्याकडे एकही प्रलंबित चूक नाही.\nअशीच उत्कृष्ट प्रगती सुरू ठेवा!',
      );
  String get pullDownRefresh => t('Pull down to refresh', 'रिफ्रेश करण्यासाठी खाली खेचा');

  String get removeMistakeTitle => t('Remove from Mistakes?', 'चुकांच्या यादीतून काढायचे?');
  String get removeMistakeDesc => t(
        'This question will be removed from your mistake bank. You can still practice it in normal lessons.',
        'हा प्रश्न तुमच्या चुकांच्या बँकेतून काढला जाईल. तुम्ही नेहमीच्या धड्यांमध्ये याचा सराव करू शकता.',
      );
  String get mistakeRemovedSnack => t('Question removed from mistakes', 'प्रश्न चुकांच्या यादीतून काढला');
  String get explanationLabel => t('Explanation', 'स्पष्टीकरण');
  String get yourAnswerLabel => t('Your Answer:', 'तुमचे उत्तर:');
  String get correctAnswerLabel => t('Correct Answer:', 'अचूक उत्तर:');
  String copiedIdSnack(String code) => isMarathi ? 'ID #$code कॉपी केला!' : 'ID #$code copied to clipboard!';
  String get saveQuestionTooltip => t('Save question', 'प्रश्न जतन करा');
  String get removeBookmarkTooltip => t('Remove bookmark', 'बुकमार्क काढा');
  String get bookmarkAddedSnack => t('Question saved to bookmarks', 'प्रश्न बुकमार्कमध्ये जतन केला');
  String get bookmarkRemovedSnack => t('Question removed from bookmarks', 'प्रश्न बुकमार्कमधून काढला');
  String get reportIssueTooltip => t('Report issue', 'चूक नोंदवा');
  String get reportQuestionErrorTooltip => t('Report question error', 'प्रश्नातील चूक नोंदवा');
  String get removeFromMistakesTooltip => t('Remove from mistakes', 'चुकांच्या यादीतून काढा');
  String get removeFromBookmarksTooltip => t('Remove from bookmarks', 'बुकमार्कमधून काढा');
  String get yourAnswerShort => t('Your answer', 'तुमचे उत्तर');
  String get correctAnswerShort => t('Correct answer', 'अचूक उत्तर');
  String get practiceQuestionLabel => t('Practice question', 'प्रश्नाचा सराव करा');
  String get removeShort => t('Remove', 'काढा');
  String errorWithDetails(Object error) => isMarathi ? 'त्रुटी: $error' : 'Error: $error';

  String get quitRetryTitle => t('Quit Retry Session?', 'सराव सत्र थांबवायचे?');
  String get quitRetryDesc => t(
        'Your mistakes will remain uncleared. Are you sure you want to exit?',
        'तुमच्या चुका अजून बाकी राहतील. तुम्हाला नक्की बाहेर पडायचे का?',
      );
  String retrySubjectTag(String subject) => isMarathi ? 'पुन्हा सराव: $subject' : 'Retry: $subject';
  String retryClearedSnack(int cleared, int xp) => isMarathi
      ? 'शाब्बास! तुम्ही $cleared चुका दुरुस्त केल्या! (+$xp XP)'
      : 'Awesome! You cleared $cleared mistakes! (+$xp XP)';

  String get savedQuestionsTitle => t('Saved Questions', 'जतन केलेले प्रश्न');
  String get noSavedQuestions => t('No saved questions yet.', 'अजून कोणतेही प्रश्न जतन केलेले नाहीत.');
  String get savedQuestionsEmptyHint => t(
        'Tap the bookmark icon during a quiz\nto save questions here.',
        'क्विझ दरम्यान बुकमार्क चिन्हावर टॅप करून\nयेथे प्रश्न जतन करा.',
      );
  String get pullDownReloadSimple => t('Pull down to reload', 'रीलोड करण्यासाठी खाली खेचा');
  String get couldNotLoadSaved => t('Could not load saved questions', 'जतन केलेले प्रश्न लोड करता आले नाहीत');
  String questionIdCopied(String code) => isMarathi ? 'प्रश्न ID #$code कॉपी केला!' : 'Question ID #$code copied!';

  // ── Quiz Screen, Feedback Drawer & Summary ─────────────────────────────
  String get quitLessonTitle => t('Quit lesson?', 'धडा थांबवायचा?');
  String get quitLessonDesc => t("Your progress won't be saved.", 'तुमची सध्याची प्रगती जतन केली जाणार नाही.');
  String get syncingQuestions => t('Syncing latest questions...', 'ताजे प्रश्न लोड होत आहेत...');
  String get noQuestionsAvailable => t('No questions available for this lesson.', 'या धड्यासाठी प्रश्न उपलब्ध नाहीत.');
  String get goBack => t('Go Back', 'मागे जा');
  String get awesomeJob => t('Awesome job!', 'उत्कृष्ट!');
  String get incorrectAnswer => t('Incorrect answer', 'चुकीचे उत्तर');
  String get explanationHeading => t('Explanation:', 'स्पष्टीकरण:');
  String get sprintComplete => t('Sprint Complete!', 'सराव पूर्ण झाला!');
  String correctOutOfTotal(int correct, int total) =>
      isMarathi ? '$correct / $total बरोबर' : '$correct / $total Correct';
  String get totalXpEarned => t('Total XP Earned', 'मिळवलेले एकूण XP');
  String get streakExtended => t('Streak Extended', 'स्ट्रीक वाढली');
  String get streakMaintained => t('Streak Maintained', 'स्ट्रीक कायम');
  String get maintainedFlame => t('Maintained 🔥', 'कायम 🔥');
  String get reviewMistakes => t('Review Mistakes', 'चुका तपासा');
  String get continueToRoadmap => t('Continue to Roadmap ➔', 'रोडमॅपवर परत जा ➔');

  // ── Leagues Screen ─────────────────────────────────────────────────────
  String get leaguesTitle => t('Leagues', 'लीग स्पर्धा');
  String get leagueRulesTooltip => t('League Rules', 'लीग नियम');
  String get selectDistrictTooltip => t('Select District', 'जिल्हा निवडा');
  String get xpLeagueTab => t('XP League', 'XP लीग');
  String get topStreaksTab => t('Top Streaks', 'अव्वल स्ट्रीक');
  String get leagueGuideTitle => t('League System Guide', 'लीग प्रणाली मार्गदर्शन');
  String get leagueGuideDesc => t(
        'Compete with learners across your district and Maharashtra. Do daily lessons to gain XP, climb tiers, and unlock exclusive badges.',
        'तुमच्या जिल्ह्यातील आणि महाराष्ट्रातील विद्यार्थ्यांशी स्पर्धा करा. दररोज धडे पूर्ण करून XP मिळवा, उच्च स्तरावर जा आणि बॅजेस अनलॉक करा.',
      );
  String get leagueLadderTitle => t('League Tiers Ladder', 'लीग पातळ्यांची श्रेणी');
  String get promoZoneTitle => t('Promotion Zone (Top 10)', 'पदोन्नती विभाग (अव्वल १०)');
  String get promoZoneDesc => t(
        'Advance to the next higher league at the end of each week.',
        'प्रत्येक आठवड्याच्या शेवटी पुढील उच्च लीगमध्ये बढती मिळवा.',
      );
  String get safeZoneTitle => t('Safe Zone (Rank 11 - 25)', 'सुरक्षित विभाग (क्रमांक ११ - २५)');
  String get safeZoneDesc => t(
        'Maintain your current league status for the upcoming week.',
        'येणाऱ्या आठवड्यासाठी तुमची सध्याची लीग पातळी कायम ठेवा.',
      );
  String get xpMultipliersTitle => t('XP Multipliers & Streaks', 'XP गुणक व स्ट्रीक');
  String get xpMultipliersDesc => t(
        'Flawless lessons award +120 XP, while milestone chests grant +100 XP.',
        'बिनचूक धड्यांवर +120 XP आणि बोनस चेस्टवर +100 XP मिळतात.',
      );
  String tierLabel(int level) => isMarathi ? 'स्तर $level' : 'Tier $level';
  String get yourRank => t('Your Rank', 'तुमचा क्रमांक');
  String get globalLabel => t('Global', 'जागतिक');
  String get liveRanks => t('Live Ranks', 'थेट क्रमवारी');
  String get promotionCallout => t(
        'Top 10 contenders advance to the next league every Sunday!',
        'दर रविवारी अव्वल १० स्पर्धकांना पुढील लीगमध्ये बढती मिळते!',
      );
  String nextLeague(String tierName) => isMarathi ? 'पुढील: $tierName' : 'Next: $tierName';
  String xpToAdvance(int xpNeeded) => isMarathi ? 'बढतीसाठी $xpNeeded XP' : '$xpNeeded XP to advance';
  String get pinnacleReached => t(
        'Pinnacle League Reached! You are a Grandmaster.',
        'सर्वोच्च लीग पूर्ण! तुम्ही चॅम्पियन आहात.',
      );
  String noContendersInDistrict(String district) => isMarathi
      ? '$district मध्ये अजून स्पर्धक नाहीत'
      : 'No Contenders Yet in $district';
  String get claimLeaderboardSpot => t(
        'Complete your daily lessons to claim the #1 spot on the leaderboard!',
        'लीडरबोर्डवर पहिला क्रमांक मिळवण्यासाठी दररोजचा सराव पूर्ण करा!',
      );
  String get topDailyStreakChampions => t('Top 10 Daily Streak Champions', 'अव्वल १० दैनिक स्ट्रीक विजेते');
  String get noActiveStreaks => t('No Active Streaks Found', 'सध्या सक्रिय स्ट्रीक आढळली नाही');
  String get practiceConsistentlyDesc => t(
        'Practice consistently every single day to climb the streak championship!',
        'स्ट्रीक स्पर्धेत अव्वल राहण्यासाठी दररोज न चुकता सराव करा!',
      );
  String streakMetricDays(int days) =>
      isMarathi ? '🔥 $days दिवस' : '🔥 $days ${days == 1 ? "Day" : "Days"}';
  String streakDayShort(int days) => isMarathi ? '$days दि' : '$days d';
  String get learnerFallback => t('Learner', 'विद्यार्थी');
  String get maharashtraFallback => t('Maharashtra', 'महाराष्ट्र');
  String get youLabel => t('YOU', 'तुम्ही');

  // ── Hearts Screen, Sheet & District Modal ──────────────────────────────
  String get heartsYourTitle => t('Your Hearts', 'तुमचे हार्ट्स');
  String get availableHearts => t('Available Hearts', 'उपलब्ध हार्ट्स');
  String get dailyLimitFourAds => t('Daily Limit Reached (4/4 ads)', 'दैनिक मर्यादा संपली (४/४ जाहिराती)');
  String adsWatchedTodayOfMax(int used, int maxAds) => isMarathi
      ? 'आज पाहिलेली जाहिराती: $used/$maxAds (मध्यरात्री रीसेट होईल)'
      : '$used/$maxAds Ads Watched Today (Resets at Midnight)';
  String get watchAdHeartDetails => t('Watch Ad (+2 Hearts)', 'जाहिरात पहा (+2 हार्ट्स)');
  String get heartsFullPlay => t('You have full hearts (5/5)! Go play!', 'तुमचे हार्ट्स पूर्ण भरले आहेत (5/5)! सराव सुरू करा!');
  String get tipsAndRules => t('Tips & Rules', 'नियम व महत्त्वाच्या टिप्स');
  List<String> get heartRules => isMarathi
      ? const [
          'प्रत्येक धडा सुरू करण्यासाठी २ हार्ट्स लागतात.',
          'चुकीच्या उत्तरावर हार्ट्स कमी होत नाहीत.',
          'दर २ तासांनी १ हार्ट आपोआप मिळतो (किंवा मध्यरात्री पूर्ण भरतात).',
          'कमाल क्षमता ५ हार्ट्स आहे.',
          'सलग ५ अचूक उत्तरे देऊन तात्काळ २ हार्ट्स मिळवा.',
          'हार्ट्स मिळवण्यासाठी दररोज कमाल ४ जाहिराती पहा (+2 हार्ट्स प्रत्येक).',
          'हार्ट्स पूर्ण (5/5) असल्यास जाहिरात पाहता येत नाही.',
          'दैनिक जाहिरात मर्यादा मध्यरात्री १२ वाजता आपोआप रीसेट होते.',
        ]
      : const [
          'Each lesson costs 2 Hearts to start.',
          'No reduction in hearts on wrong questions.',
          'Hearts passively refill 1 per 2 hours (or fully at midnight IST).',
          'Max capacity is 5 Hearts.',
          'Get a 5-answer streak to instantly recover 2 Hearts.',
          'Watch up to 4 Ads per day to refill hearts (+2 Hearts each).',
          'Ads cannot be watched if you already have full Hearts (5/5).',
          'Daily ad limits reset automatically at midnight IST.',
        ];
  String get outOfHeartsTitle => t('Out of Hearts!', 'हार्ट्स संपले आहेत!');
  String get needAtLeastTwoHearts => t(
        'You need at least 2 hearts to start a lesson.',
        'धडा सुरू करण्यासाठी किमान २ हार्ट्स आवश्यक आहेत.',
      );
  String dailyAdsLeftToday(int used, int maxAds, int remaining) => isMarathi
      ? 'दैनिक जाहिराती: $used / $maxAds (आज $remaining शिल्लक)'
      : 'Daily Ads: $used / $maxAds ($remaining left today)';
  String get dailyLimitReachedResetSnack => t(
        'Daily limit reached (4/4 ads). Resets at midnight IST.',
        'दैनिक मर्यादा संपली (४/४ जाहिराती). मध्यरात्री रीसेट होईल.',
      );
  String get dailyLimitReachedWatchedToday => t(
        'Daily limit reached (4/4 ads watched today)',
        'दैनिक मर्यादा संपली (आज ४/४ जाहिराती पाहिल्या)',
      );
  String heartsRestoredSnack(int total) => isMarathi
      ? '+2 हार्ट्स मिळाले! तुमच्याकडे $total ❤️ आहेत'
      : '+2 Hearts restored! You have $total ❤️';
  String get watchVideoHearts => t('Watch Video (+2 Hearts)', 'व्हिडिओ पहा (+2 हार्ट्स)');
  String get waitForAutoRegen => t(
        'Wait for Auto-Regen (1 heart / 2 hrs)',
        'आपोआप भरण्याची प्रतीक्षा करा (१ हार्ट / २ तास)',
      );
  String autoRegenIn(String timeStr) => isMarathi ? '+1 हार्ट: $timeStr' : '+1 in $timeStr';

  String get selectDistrictTitle => t('Select District Leaderboard', 'जिल्हा लीडरबोर्ड निवडा');
  String get maharashtraDistrictsCount => t('Maharashtra (36 Districts)', 'महाराष्ट्र (३६ जिल्हे)');
  String get searchDistrictHint => t('Search district (e.g. Nashik, Pune)...', 'जिल्हा शोधा (उदा. नाशिक, पुणे)...');
  String get noMatchingDistricts => t('No matching districts found.', 'जुळणारा जिल्हा सापडला नाही.');

  String localizeTierName(String englishName, {bool short = false}) {
    const mrMap = {
      'Bronze League': ['कांस्य लीग', 'कांस्य'],
      'Silver League': ['रौप्य लीग', 'रौप्य'],
      'Gold League': ['सुवर्ण लीग', 'सुवर्ण'],
      'Platinum League': ['प्लॅटिनम लीग', 'प्लॅटिनम'],
      'Diamond League': ['डायमंड लीग', 'डायमंड'],
      'Champion League': ['चॅम्पियन लीग', 'चॅम्पियन'],
    };
    if (isMarathi && mrMap.containsKey(englishName)) {
      return short ? mrMap[englishName]![1] : mrMap[englishName]![0];
    }
    return short ? englishName.replaceAll(' League', '') : englishName;
  }

  // ── Profile & Edit Profile ─────────────────────────────────────────────
  String get guestUser => t('Guest', 'पाहुणा');
  String get leagueLabel => t('League', 'लीग');
  String get streakLabel => t('Streak', 'स्ट्रीक');
  String get totalXpLabel => t('Total XP', 'एकूण XP');
  String get currentStreakLabel => t('Current Streak', 'सध्याची स्ट्रीक');
  String get activeToday => t('Active Today', 'आज सक्रिय');
  String get pendingLabel => t('Pending', 'बाकी');
  String get bestRecord => t('Best Record', 'सर्वोत्तम विक्रम');
  String get allTime => t('All-Time', 'आतापर्यंत');
  String get totalActive => t('Total Active', 'एकूण सक्रिय');
  String get daysPracticed => t('Days Practiced', 'सरावाचे दिवस');
  String get streakFreezeTitle => t('Streak Freeze', 'स्ट्रीक फ्रीझ');
  String freezesEquippedCount(int freezes) =>
      isMarathi ? '$freezes / 2 फ्रीझ सक्रिय' : '$freezes / 2 Freezes Equipped';
  String get freezesFullSnack =>
      t('Streak Freezes are full (2/2 equipped)! ❄️', 'स्ट्रीक फ्रीझ पूर्ण आहेत (2/2 सक्रिय)! ❄️');
  String get equippedCaps => t('EQUIPPED', 'सक्रिय');
  String get refillOneCaps => t('REFILL (+1)', 'रीफिल (+1)');
  String get streakCalendar => t('Streak Calendar', 'स्ट्रीक दिनदर्शिका');
  String get practiceLegend => t('Practice', 'सराव');
  String get freezeLegend => t('Freeze', 'फ्रीझ');
  String get todayLabel => t('Today', 'आज');
  String get streakMaintainedLabel => t('Streak Maintained', 'स्ट्रीक कायम');
  String get streakFreezeProtectedLabel => t('Streak Freeze Protected', 'स्ट्रीक फ्रीझने सुरक्षित');
  String get inactiveDayLabel => t('Inactive Day', 'सराव नाही');
  String get lessonsDoneLabel => t('Lessons Done', 'पूर्ण धडे');
  String get xpEarnedLabel => t('XP Earned', 'मिळवलेले XP');
  String get freezeConsumedDesc => t(
        'A Streak Freeze was consumed on this day to prevent your streak from breaking!',
        'तुमची स्ट्रीक तुटू नये म्हणून या दिवशी स्ट्रीक फ्रीझ वापरला गेला!',
      );
  String get notPracticedTodayDesc => t(
        "You haven't practiced yet today. Complete a lesson to keep your streak alive!",
        'तुम्ही आज अजून सराव केलेला नाही. स्ट्रीक टिकवण्यासाठी एक धडा पूर्ण करा!',
      );
  String get noLessonsDayDesc => t('No lessons were completed on this day.', 'या दिवशी कोणतेही धडे पूर्ण झाले नाहीत.');
  String get noSavedBookmarksHint => t(
        'Tap the bookmark icon during any lesson to save questions here for quick revision.',
        'झटपट उजळणीसाठी कोणत्याही धड्यात बुकमार्क चिन्हावर टॅप करून प्रश्न येथे जतन करा.',
      );

  String get editProfileTitle => t('Edit Profile', 'प्रोफाइल संपादित करा');
  String profileActivitySummary(int bestStreak, int activeDays) => isMarathi
      ? 'सर्वोत्तम स्ट्रीक $bestStreak दिवस · $activeDays सक्रिय दिवस'
      : 'Best streak ${bestStreak}d · $activeDays ${activeDays == 1 ? 'active day' : 'active days'}';
  String get chooseAvatar => t('Choose Avatar', 'अवतार निवडा');
  String get usernameLabel => t('Username', 'वापरकर्तानाव');
  String get enterUsernameHint => t('Enter your username', 'तुमचे नाव प्रविष्ट करा');
  String get districtLabel => t('District', 'जिल्हा');
  String get saveProfileCaps => t('SAVE PROFILE', 'प्रोफाइल जतन करा');
  String get profileUpdatedSnack => t('Profile updated successfully!', 'प्रोफाइल यशस्वीरित्या अद्यतनित केले!');
  String get usernameEmptyErr => t('Username cannot be empty.', 'वापरकर्तानाव रिकामे असू शकत नाही.');
  String get usernameShortErr => t('Username must be at least 3 characters.', 'वापरकर्तानाव किमान ३ अक्षरांचे असावे.');
  String get usernameLongErr => t('Username cannot exceed 25 characters.', 'वापरकर्तानाव २५ अक्षरांपेक्षा जास्त असू शकत नाही.');

  // ── Settings Screen ────────────────────────────────────────────────────
  String get settingsTitle => t('Settings', 'सेटिंग्ज');
  String get preferencesSection => t('Preferences', 'प्राधान्ये');
  String get darkMode => t('Dark Mode', 'डार्क मोड');
  String get soundEffects => t('Sound Effects', 'ध्वनी प्रभाव');
  String get hapticFeedback => t('Haptic Feedback', 'व्हायब्रेशन प्रतिसाद');
  String get appLanguageTitle => t('App Language', 'ॲपची भाषा');
  String get appLanguageSubtitle => isMarathi ? 'मराठी' : 'English';
  String get notificationsSection => t('Notifications', 'सूचना');
  String get dailyReminders => t('Daily Reminders', 'दैनिक स्मरणपत्र');
  String get cloudBackupSection => t('Cloud Backup & Sync', 'क्लाउड बॅकअप व सिंक');
  String get backupProgressTitle => t('Backup Progress to Cloud', 'प्रगती क्लाउडवर जतन करा');
  String get backupProgressSubtitle => t('Save XP, Streaks, Lessons & Tests', 'XP, स्ट्रीक, धडे आणि चाचण्या जतन करा');
  String get restoreProgressTitle => t('Restore Cloud Progress', 'क्लाउड प्रगती परत मिळवा');
  String get restoreProgressSubtitle => t('Restore latest saved progress', 'शेवटची जतन केलेली प्रगती लोड करा');
  String get backupSuccessSnack => t(
        'Progress backed up to cloud! Reinstalling will keep your progress.',
        'प्रगती क्लाउडवर जतन झाली! ॲप पुन्हा इन्स्टॉल केल्यासही डेटा सुरक्षित राहील.',
      );
  String get cloudSyncUpdated => t('Cloud sync updated.', 'क्लाउड सिंक अद्यतनित केले.');
  String get restoreSuccessSnack => t('Latest progress restored from cloud!', 'क्लाउडवरून ताजी प्रगती लोड झाली!');
  String get progressUpToDate => t('Progress is already up to date.', 'प्रगती आधीच अद्ययावत आहे.');

  String get supportSection => t('Support & Feedback', 'मदत व अभिप्राय');
  String get reportQuestionTitle => t('Report a Question', 'प्रश्नाची तक्रार नोंदवा');
  String get reportQuestionSubtitle => t(
        'Found an error or wrong answer in a question?',
        'प्रश्नात चूक किंवा चुकीचे उत्तर आढळले का?',
      );
  String get reportBugTitle => t('Report a Bug / Feedback', 'तक्रार / अभिप्राय पाठवा');
  String get reportBugSubtitle => t(
        'Encountered a bug or have an idea to improve?',
        'ॲपमध्ये तांत्रिक अडचण किंवा सुधारणेची कल्पना आहे का?',
      );
  String get helpCenterTitle => t('Help Center', 'मदत केंद्र');
  String get helpCenterSubtitle => t('FAQ, rules, learning guide & support', 'नेहमीचे प्रश्न, नियम व मार्गदर्शन');
  String get appTourTitle => t('App Tour (Inspector Shinde)', 'ॲप गाईड (इन्स्पेक्टर शिंदे)');
  String get appTourSubtitle => t('Re-watch the guided tour by Inspector Shinde', 'इन्स्पेक्टर शिंदे यांचे मार्गदर्शन पुन्हा पहा');
  String get testCrashlyticsTitle => t('Test Firebase Crashlytics', 'फायरबेस क्रॅश रिपोर्ट चाचणी');
  String get testCrashlyticsSubtitle => t(
        'Trigger a test crash or error to verify reporting',
        'रिपोर्टिंग तपासण्यासाठी चाचणी त्रुटी पाठवा',
      );

  String get legalSection => t('Legal & Compliance', 'कायदेशीर व अटी');
  String get disclaimerTitle => t('Non-Government Disclaimer', 'अशासकीय प्लॅटफॉर्म सूचना');
  String get disclaimerSubtitle => t('Independent platform transparency notice', 'स्वतंत्र शैक्षणिक प्लॅटफॉर्म पारदर्शकता सूचना');
  String get privacyTitle => t('Privacy Policy', 'गोपनीयता धोरण');
  String get privacySubtitle => t(
        'How your learning data and account are protected',
        'तुमचा अभ्यास डेटा आणि खाते कसे सुरक्षित ठेवले जाते',
      );
  String get termsTitle => t('Terms & Conditions', 'नियम व अटी');
  String get termsSubtitle => t('Rules of fair play, learning, and usage', 'योग्य वापर आणि अभ्यासाचे नियम');
  String get licensesTitle => t('Open Source Licenses', 'ओपन सोर्स परवाने');
  String get licensesSubtitle => t(
        'Third-party open source software acknowledgments',
        'तृतीय-पक्ष सॉफ्टवेअर परवाने व माहिती',
      );

  String get accountSection => t('Account', 'खाते');
  String get logOut => t('Log Out', 'लॉग आउट');
  String get deleteAccount => t('Delete Account', 'खाते कायमचे हटवा');
  String get poweredBy => t('Powered by Crexst Technologies', 'Crexst Technologies द्वारा निर्मित');

  String get deleteAccountConfirmTitle => t('Delete Account?', 'खाते कायमचे हटवायचे?');
  String get deleteAccountConfirmDesc => t(
        'Are you sure you want to permanently delete your account? All your streak, XP, progress, saved questions, and data will be permanently wiped. This action cannot be undone.',
        'तुम्हाला नक्की खाते कायमचे हटवायचे आहे का? तुमची स्ट्रीक, XP, प्रगती आणि सर्व डेटा कायमचा नष्ट होईल. ही क्रिया पूर्ववत करता येणार नाही.',
      );
  String get deletingAccount => t('Deleting account...', 'खाते हटवत आहे...');
  String get accountDeletedSnack => t(
        'Your account and data have been permanently deleted.',
        'तुमचे खाते आणि सर्व डेटा कायमचा हटवला आहे.',
      );
  String get logoutConfirmTitle => t('Log Out?', 'लॉग आउट करायचे?');
  String get logoutConfirmDesc => t(
        'Are you sure you want to log out? Your streak and progress are safely backed up in the cloud.',
        'तुम्हाला नक्की लॉग आउट करायचे का? तुमची स्ट्रीक व प्रगती क्लाउडवर सुरक्षित आहे.',
      );

  String get bugSheetTitle => t('Report a Bug or Feedback', 'त्रुटी किंवा अभिप्राय कळवा');
  String get bugSheetSubtitle => t('Help us polish Prashnix to perfection', 'प्रश्निक्स अधिक उत्तम बनवण्यास मदत करा');
  String get categoryLabel => t('Category', 'प्रकार');
  String get descriptionLabel => t('Description', 'तपशील');
  String get descriptionHint => t(
        'Describe the issue or feedback with steps if applicable...',
        'अडचण किंवा अभिप्राय थोडक्यात लिहा...',
      );
  String get submitFeedbackCaps => t('SUBMIT FEEDBACK', 'अभिप्राय पाठवा');
  String get enterDescFirst => t(
        'Please enter a brief description before submitting.',
        'सबमिट करण्यापूर्वी कृपया थोडक्यात माहिती लिहा.',
      );
  String get thankYouFeedback => t(
        'Thank you! Your feedback has been submitted.',
        'धन्यवाद! तुमचा अभिप्राय पाठवला आहे.',
      );

  List<String> get bugCategories => isMarathi
      ? const ['UI त्रुटी', 'प्रश्न / मजकूर', 'ॲप क्रॅश', 'वेग / कामगिरी', 'नवीन कल्पना']
      : const ['UI Bug', 'Question / Content', 'App Crash', 'Performance', 'Feature Idea'];

  String get helpCenterModalTitle => t('Help Center & FAQ', 'मदत केंद्र व नेहमीचे प्रश्न');
  String get helpCenterModalSubtitle => t('Everything you need to master Prashnix', 'प्रश्निक्स वापरण्याबद्दल सर्व माहिती');

  String failedToDeleteAccount(Object e) => isMarathi ? 'खाते हटवता आले नाही: $e' : 'Failed to delete account: $e';
  String get testCrashlyticsHeading => t('Test Crashlytics', 'फायरबेस क्रॅश चाचणी');
  String get testCrashlyticsBody => t(
        'Choose a test action to verify Firebase Crashlytics reporting in the Firebase Console:\n\n'
        '• Record Non-Fatal: Logs an error without terminating the app.\n'
        '• Force Crash (Fatal): Calls FirebaseCrashlytics.instance.crash() which forcefully aborts the process.',
        'Firebase Console मध्ये Crashlytics तपासण्यासाठी खालीलपैकी एक चाचणी निवडा:\n\n'
        '• Non-Fatal नोंदवा: ॲप बंद न करता चाचणी त्रुटी नोंदवते.\n'
        '• Force Crash: तात्काळ चाचणी क्रॅश पाठवते.',
      );
  String get logNonFatal => t('Log Non-Fatal', 'Non-Fatal नोंदवा');
  String get forceCrash => t('Force Crash', 'क्रॅश पाठवा');
  String get nonFatalRecordedSnack => t(
        'Non-fatal test error recorded to Firebase Crashlytics!',
        'Firebase Crashlytics वर चाचणी त्रुटी नोंदवली!',
      );

  List<Map<String, String>> get helpFaqs => isMarathi
      ? const [
          {
            'q': '❤️ हार्ट्स (Hearts) प्रणाली कशी काम करते?',
            'a': 'कोणताही धडा सुरू करण्यासाठी २ हार्ट्स लागतात. दर २ तासांनी १ हार्ट आपोआप भरतो किंवा मध्यरात्री १२ वाजता ५/५ पूर्ण होतात. हार्ट्स ५ पेक्षा कमी असल्यास तुम्ही दररोज कमाल ४ रिवॉर्ड जाहिराती पाहून (+2 हार्ट्स प्रत्येक) मिळवू शकता.',
          },
          {
            'q': '🔥 स्ट्रीक (Streak) आणि स्ट्रीक फ्रीझ कसे कार्य करतात?',
            'a': 'तुमची स्ट्रीक टिकवण्यासाठी मध्यरात्रीपूर्वी दररोज किमान १ धडा सोडवा. प्रोफाइलमधून तुम्ही कमाल २ स्ट्रीक फ्रीझ घेऊ शकता; एखाद्या दिवशी सराव चुकल्यास फ्रीझ तुमची स्ट्रीक वाचवतो.',
          },
          {
            'q': '📝 साप्ताहिक महास्पर्धा चाचणी काय आहे?',
            'a': 'दर रविवारी १००-गुणांची अधिकृत सराव परीक्षा लाइव्ह होते. ती प्रत्यक्ष पोलीस भरतीच्या वेळेनुसार असते आणि जिल्हा क्रमवारी जाहीर करते.',
          },
          {
            'q': '🎯 चुकांची बँक (Mistake Bank) काय आहे?',
            'a': 'तुमची चुकलेली प्रत्येक प्रश्नोत्तरे आपोआप चुकांच्या बँकेत जतन केली जातात. Quick Sprint वापरून तुम्ही त्यांचा पुन्हा सराव करू शकता.',
          },
          {
            'q': '🏆 लीग पातळ्या (League Tiers) कशा काम करतात?',
            'a': 'दैनिक धडे व साप्ताहिक चाचण्यांमधून XP मिळवा. विद्यार्थी कांस्य, रौप्य, सुवर्ण, प्लॅटिनम, डायमंड आणि चॅम्पियन लीगमध्ये स्पर्धा करतात.',
          },
          {
            'q': '📩 शैक्षणिक मदत संपर्क',
            'a': 'प्रश्नांबद्दल किंवा तांत्रिक मदतीसाठी support@prashnix.in वर ईमेल करा; २४ तासांत उत्तर दिले जाईल.',
          },
        ]
      : const [
          {
            'q': '❤️ How does the Hearts system work?',
            'a': 'Starting any lesson costs 2 Hearts. Hearts automatically regenerate 1 heart every 2 hours, or fully refill to 5/5 at midnight IST. You can also watch up to 4 rewarded video ads per day (+2 Hearts each) when your hearts drop below 5.',
          },
          {
            'q': '🔥 How do Streaks and Streak Freezes work?',
            'a': 'Complete at least 1 lesson every day before midnight to build your streak flame. You can equip up to 2 Streak Freezes from your Profile tab. A freeze automatically activates if you miss a day, protecting your hard-earned streak from resetting to zero.',
          },
          {
            'q': '📝 What is the Weekly Championship Test?',
            'a': 'Every week, the official 100-mark timed mock exam goes live in the Tests tab. It simulates the real Police Bharti exam conditions with negative marking and instant district leaderboard ranking.',
          },
          {
            'q': '🎯 What is the Mistake Bank?',
            'a': 'Every question you answer incorrectly is automatically cataloged in your Mistake Bank. Use Quick Sprints to review and master your past mistakes.',
          },
          {
            'q': '🏆 How do League Tiers work?',
            'a': 'Earn XP by completing daily lessons and weekly tests. Candidates are grouped into Bronze, Silver, Gold, Platinum, Diamond, and Champion leagues. The top 10 performers in each tier get promoted weekly.',
          },
          {
            'q': '📩 Contact Academic Support',
            'a': 'Need help with questions, technical issues, or study guidance? Email our academic QA team at support@prashnix.in and we will respond within 24 hours.',
          },
        ];

  // ── Report Question & Legal Pages AppBar/Footer ────────────────────────
  String get reportAQuestion => t('Report a Question', 'प्रश्नाबद्दल तक्रार करा');
  String get disclaimerScreenTitle => t('Disclaimer & Transparency', 'अस्वीकरण व पारदर्शकता');

  String pastedClipboardSnack(String text) =>
      isMarathi ? 'क्लिपबोर्डवरून "$text" पेस्ट केले' : 'Pasted "$text" from clipboard';
  String get failedSubmitReport =>
      t('Failed to submit report. Please try again.', 'तक्रार पाठवता आली नाही. कृपया पुन्हा प्रयत्न करा.');
  String get reportSubmittedTitle => t('Report Submitted!', 'तक्रार नोंदवली गेली!');
  String reportSubmittedDesc(String qId) => isMarathi
      ? 'प्रश्नांची गुणवत्ता सुधारण्यात मदत केल्याबद्दल धन्यवाद! आमची शैक्षणिक टीम प्रश्न #$qId ची २४-४८ तासांत तपासणी करेल.'
      : 'Thank you for helping us maintain high quality questions! Our academic review team will inspect Question #$qId within 24-48 hours.';
  String get doneCaps => t('DONE', 'पूर्ण');
  String get academicQaTitle => t('Academic Quality Assurance', 'शैक्षणिक गुणवत्ता तपासणी');
  String get academicQaDesc => t(
        'Report mistakes, incorrect answer keys, or confusing explanations. All reports are verified by subject matter experts.',
        'चुकीचे प्रश्न, चुकीचे उत्तर किंवा अस्पष्ट स्पष्टीकरणाबद्दल तक्रार करा. सर्व तक्रारी विषय तज्ज्ञांकडून तपासल्या जातात.',
      );
  String cooldownActiveMsg(int sec) => isMarathi
      ? 'प्रतीक्षा: पुढील तक्रार पाठवण्यासाठी कृपया $sec सेकंद थांबा.'
      : 'Cooldown Active: Please wait ${sec}s before submitting another report.';
  String get dailyReportLimitBanner => t(
        'Daily limit reached (15 reports). You can submit more reports tomorrow.',
        'दैनिक मर्यादा संपली (१५ तक्रारी). तुम्ही उद्या पुन्हा तक्रार पाठवू शकता.',
      );
  String get sectionQuestionId => t('1. QUESTION IDENTIFIER', '१. प्रश्न क्रमांक (ID)');
  String get questionIdHint => t('e.g., 618482 or UUID', 'उदा., 618482 किंवा UUID');
  String get questionIdEmptyErr => t('Please enter the question ID.', 'कृपया प्रश्न क्रमांक प्रविष्ट करा.');
  String get questionIdShortErr =>
      t('Question ID is too short (min 3 characters).', 'प्रश्न क्रमांक खूप छोटा आहे (किमान ३ अक्षरे).');
  String get pasteLabel => t('Paste', 'पेस्ट');
  String get questionIdTip => t(
        'You can copy the 6-digit question ID found at the top of any question card.',
        'कोणत्याही प्रश्न कार्डच्या वर असलेला ६-अंकी प्रश्न ID कॉपी करून येथे पेस्ट करा.',
      );
  String get sectionReportReason => t('2. REASON FOR REPORTING', '२. तक्रारीचे कारण');
  String get sectionExplanationDetails => t('EXPLANATION & DETAILS', 'तपशील व स्पष्टीकरण');
  String get explanationDetailsHint => t(
        'Describe specifically what is wrong (e.g. "Option C was marked as correct, but calculating 9000 at 125 days gives Option B: 18.25%")',
        'नेमकी चूक काय आहे ते लिहा (उदा. "पर्याय C बरोबर दिला आहे, पण योग्य उत्तर पर्याय B आहे")',
      );
  String get explanationDetailsEmptyErr => t('Please provide explanation details.', 'कृपया तक्रारीचा तपशील लिहा.');
  String get explanationDetailsShortErr => t('Please write at least 10 characters.', 'कृपया किमान १० अक्षरे लिहा.');
  String get sectionSuggestedAnswer => t('3. WHAT IS THE CORRECT ANSWER ACCORDING TO YOU?', '३. तुमच्या मते अचूक उत्तर कोणते?');
  String get suggestedAnswerHint =>
      t('Enter the right answer or option (e.g. "18.25 % or Option B")', 'योग्य उत्तर किंवा पर्याय लिहा (उदा. "पर्याय B")');
  String get suggestedAnswerEmptyErr =>
      t('Please enter what you consider the correct answer.', 'कृपया तुम्हाला वाटणारे अचूक उत्तर लिहा.');
  String get suggestedAnswerShortErr =>
      t('Answer suggestion is too short (min 2 characters).', 'सुचवलेले उत्तर खूप छोटे आहे (किमान २ अक्षरे).');
  String get dailySubmissionQuota => t('Daily Submission Quota', 'दैनिक तक्रार मर्यादा');
  String dailyReportsUsed(int count) =>
      isMarathi ? 'आज $count / 15 तक्रारी पाठवल्या' : '$count / 15 reports used today';
  String waitCooldownCaps(int sec) => isMarathi ? 'प्रतीक्षा $secसे' : 'WAIT ${sec}S (COOLDOWN)';
  String get dailyLimitReachedCaps => t('DAILY LIMIT REACHED', 'दैनिक मर्यादा संपली');
  String get submitReportCaps => t('SUBMIT REPORT', 'तक्रार पाठवा');

  String reportCategoryTitle(String id) {
    switch (id) {
      case 'wrong_answer':
        return t('Wrong Answer Marked', 'चुकीचे उत्तर दिले आहे');
      case 'factual_error':
        return t('Factual / Content Error', 'तथ्य किंवा माहितीतील चूक');
      case 'typo_grammar':
        return t('Typo or Grammar Issue', 'शुद्धलेखन किंवा व्याकरण चूक');
      case 'ambiguous_question':
        return t('Ambiguous or Confusing', 'संदिग्ध किंवा गोंधळवणारा प्रश्न');
      case 'incomplete_explanation':
        return t('Missing / Weak Explanation', 'अस्पष्ट किंवा अपूर्ण स्पष्टीकरण');
      default:
        return t('Other Issue', 'इतर अडचण');
    }
  }

  String reportCategoryDesc(String id) {
    switch (id) {
      case 'wrong_answer':
        return t('The marked correct answer is wrong', 'दिलेला बरोबर पर्याय चुकीचा आहे');
      case 'factual_error':
        return t('Question contains factually incorrect data', 'प्रश्नात चुकीची वस्तुस्थिती किंवा आकडेवारी आहे');
      case 'typo_grammar':
        return t('Spelling mistake, formatting, or translation bug', 'शब्दलेखन, फॉरमॅटिंग किंवा व्याकरणाची त्रुटी');
      case 'ambiguous_question':
        return t('Question wording has multiple interpretations', 'प्रश्नाच्या शब्दांचे एकापेक्षा जास्त अर्थ निघतात');
      case 'incomplete_explanation':
        return t('Solution lacks detailed mathematical steps or logic', 'उत्तराचे स्पष्टीकरण अपूर्ण किंवा समजण्यास कठीण आहे');
      default:
        return t('Any other problem with question or options', 'प्रश्न किंवा पर्यायांबाबत इतर कोणतीही अडचण');
    }
  }

  // ── Notifications, Widget Sync, Analytics & Community ──────────────────
  String get notifStreakTitle => t('🔥 Streak in Danger!', '🔥 स्ट्रीक धोक्यात आहे!');
  String get notifStreakBody => t(
        'Complete 1 practice lesson today to protect your daily streak.',
        'आजचा १ सराव धडा पूर्ण करा आणि तुमची स्ट्रीक कायम ठेवा.',
      );
  String get notifHeartsTitle => t('❤️ Hearts Full!', '❤️ हार्ट्स पूर्ण भरले!');
  String get notifHeartsBody => t(
        'All 5 Hearts are refilled. Ready to jump back into practice?',
        'सर्व ५ हार्ट्स पूर्ण भरले आहेत. सराव सुरू करण्यासाठी तयार आहात का?',
      );
  String get notifExamTitle => t('📝 100-Mark Weekly Test is Live!', '📝 १०० गुणांची साप्ताहिक चाचणी लाइव्ह!');
  String get notifExamBody => t(
        'The Police Bharti weekly mock test has started. Check your district rank!',
        'पोलीस भरती सराव चाचणी सुरू झाली आहे. तुमचा जिल्हा क्रमांक तपासा!',
      );

  String get widgetCompleted => t('Great job! Today\'s duty done! 🔥', 'शाब्बास! आजची ड्युटी पूर्ण! 🔥');
  String get widgetNight => t('🚨 Last chance! Save your streak!', '🚨 शेवटची संधी! तुमची स्ट्रीक वाचवा!');
  String get widgetEvening => t('Heads up! Your streak may reset!', 'सावधान! स्ट्रीक तुटू शकते! धडा सोडवा!');
  String get widgetAfternoon => t('Have you practiced today yet?', 'काय मग, आजचा सराव झाला नाही का अजून?');
  String get widgetMorning => t('Rise & shine, Cadet! Start your morning drill!', 'उठा जवान! सकाळची सराव ड्रिल पूर्ण करा!');

  String get subjectMasteryHeading => t('Subject Mastery & Accuracy', 'विषयनिहाय पकड व अचूकता');
  String subjectsCountLabel(int count) => isMarathi ? '$count विषय' : '$count Subjects';
  String get overallAccuracyTitle => t('Overall Prep Accuracy', 'एकूण तयारी अचूकता');
  String get excellentProgress => t('Excellent Progress 🔥', 'उत्कृष्ट प्रगती 🔥');
  String get goodPrep => t('Good Prep 👍', 'चांगली तयारी 👍');
  String get practiceMore => t('Needs Practice ⚠️', 'सराव वाढवा ⚠️');
  String get solvedMetric => t('Solved', 'सोडवले');
  String get correctMetric => t('Correct', 'बरोबर');
  String get mistakesMetric => t('Mistakes', 'चुका');
  String attemptsAndWrong(int total, int wrong) =>
      isMarathi ? '$total सोडवले • $wrong चुका' : '$total Attempted • $wrong Wrong';
  String accuracyPercentLabel(double pct) =>
      isMarathi ? '${pct.toStringAsFixed(1)}% अचूकता' : '${pct.toStringAsFixed(1)}% Accuracy';
  String get practiceThisSubjectBtn => t('Practice This Subject (10 Qs)', 'या विषयाचा सराव करा (१० प्रश्न)');
  String subtopicBreakdownLabel(int count) =>
      isMarathi ? 'उपघटक विश्लेषण ($count)' : 'Subtopic Breakdown ($count)';
  String insufficientQuestionsMsg(String subj) => isMarathi
      ? '$subj चे पुरेसे प्रश्न उपलब्ध नाहीत.'
      : 'Not enough questions available for $subj yet.';
  String get noAnalyticsYetTitle => t('No Practice Data Yet', 'अजून पुरेसा सराव झालेला नाही');
  String get noAnalyticsYetDesc => t(
        'Complete a few lessons to unlock your subject-wise accuracy heatmap.',
        'विषयनिहाय अचूकता आणि पकड पाहण्यासाठी काही धडे सोडवा.',
      );

  // ── Offline / Error Boundaries ─────────────────────────────────────────
  String componentErrorTitle(String? name) => isMarathi
      ? (name != null ? 'या विभागात त्रुटी आली ($name)' : 'हा भाग लोड करताना त्रुटी आली')
      : (name != null ? 'Error in section ($name)' : 'Failed to load this section');
  String get fallbackLoadingError => t('Something went wrong (Loading error)', 'काहीतरी चूक झाली (लोडिंग त्रुटी)');
  String get noInternetTitle => t('No Internet Connection', 'इंटरनेट कनेक्शन उपलब्ध नाही');
  String get noInternetDesc => t(
        'Prashnix needs an active internet connection to sync your progress, update the leaderboard, and fetch new questions.\n\nPlease connect to Wi-Fi or mobile data to continue learning.',
        'प्रगती सिंक करण्यासाठी, लीडरबोर्ड पाहण्यासाठी आणि नवीन प्रश्न मिळवण्यासाठी सक्रिय इंटरनेट कनेक्शन आवश्यक आहे.\n\nपुढे जाण्यासाठी कृपया वाय-फाय किंवा मोबाइल डेटा सुरू करा.',
      );
  String get waitingForConnection => t('Waiting for connection...', 'कनेक्शनची प्रतीक्षा करत आहे...');

  // ── Cadet Profile Sheet ────────────────────────────────────────────────
  String get yourCadetProfileHeading => t('YOUR CADET PROFILE', 'तुमची माहिती');
  String get cadetProfileHeading => t('CADET PROFILE', 'कॅडेट माहिती');
  String get officialAdminHeading => t('OFFICIAL ADMIN', 'अधिकृत ॲडमिन');
  String get officialAdminSubtitle => t(
        'Prashnix Official · Police Bharti Cell',
        'प्रश्निक्स अधिकृत · पोलीस भरती विभाग',
      );
  String cadetSubtitle(String district) =>
      isMarathi ? '$district · पोलीस भरती विद्यार्थी' : '$district · Police Bharti Aspirant';
  String daysStreakValue(int days) => isMarathi ? '$days दिवस' : '$days Days';
  String get dayStreakTitle => t('Day Streak', 'दैनिक स्ट्रीक');
  String get accuracyMetricLabel => t('Accuracy', 'अचूकता');
  String get weeklyXpLabel => t('Weekly XP', 'साप्ताहिक XP');
  String get likesMetricLabel => t('Likes', 'लाइक्स');
  String tierOfTotalLabel(int level, int total) =>
      isMarathi ? 'स्तर $level/$total' : 'Tier $level/$total';
  String xpToNextLeague(int xpNeeded, String nextTierName) => isMarathi
      ? '$nextTierName साठी $xpNeeded XP बाकी'
      : '$xpNeeded XP to $nextTierName';
  String get topTierReached => t('Highest division reached', 'सर्वोच्च लीग टप्पा पूर्ण');
  String districtRankTag(int rank) => isMarathi ? 'रँक #$rank' : 'Rank #$rank';
  String get subjectAccuracyHeading => t('Subject Performance', 'विषयनिहाय अचूकता');
  String get noSubjectDataYet => t(
        'Complete a practice lesson to see your subject breakdown.',
        'विषयनिहाय अचूकता पाहण्यासाठी एक सराव धडा पूर्ण करा.',
      );
  String subjectScoreRatio(int correct, int total) =>
      isMarathi ? '$total पैकी $correct बरोबर' : '$correct of $total correct';
  String get milestonesHeading => t('Milestones', 'टप्पे');
  String milestoneStreakTag(int days) => isMarathi ? '$days+ दिवस स्ट्रीक' : '$days+ Day Streak';
  String get milestoneTopDivision => t('Top Division', 'अव्वल लीग');
  String get editProfileCta => t('Edit Profile & Avatar', 'प्रोफाइल आणि अवतार बदला');
  String sendCheersCta(int count) => isMarathi ? 'शाब्बासकी ($count)' : 'Send Cheers ($count)';
  String cheeredCta(int count) => isMarathi ? 'शाब्बासकी दिली ($count)' : 'Cheered! ($count)';
  String likedProfileSnack(String name) =>
      isMarathi ? '$name चे प्रोफाइल आवडले!' : 'Liked $name\'s profile!';
  String alreadyCheeredSnack(String name) =>
      isMarathi ? 'तुम्ही आधीच $name ला शाब्बासकी दिली आहे!' : 'You have already cheered for $name!';
  String cheeredSuccessSnack(String name) =>
      isMarathi ? '$name ला शाब्बासकी दिली!' : 'You cheered for $name!';

  // ── Home Checkpoint Timeline ───────────────────────────────────────────
  String get prashnixBrandTitle => t('Prashnix', 'प्रश्निक्स');
  String get bhartiRankEyebrow => t('BHARTI RANK', 'भरती रँक');
  String get drillsDoneLabel => t('Drills done', 'सराव पूर्ण');
  String checkpointCode(int index) => isMarathi ? 'टप्पा-$index' : 'CP-$index';
  String get statusDoneLabel => t('Done', 'पूर्ण');
  String get statusStartLabel => t('Start', 'सुरू करा');
  String get statusLockedLabel => t('Locked', 'लॉक');
  String lessonsRatio(int done, int total) =>
      isMarathi ? '$total पैकी $done' : '$done of $total';
  String unitMockGateTitle(int unitNumber) =>
      isMarathi ? 'घटक $unitNumber मॉक गेट' : 'Unit $unitNumber Mock Gate';
  String unitPillHeading(int unitNumber, String title) {
    final cleaned = title
        .replaceFirst(
          RegExp(r'^\s*(?:Unit|घटक)\s*\d+\s*[•·\-–:\.]*\s*', caseSensitive: false),
          '',
        )
        .trim();
    final body = cleaned.isNotEmpty ? cleaned : title.trim();
    return isMarathi ? 'घटक $unitNumber • $body' : 'Unit $unitNumber • $body';
  }

  String get masteredBadgeLabel => t('Done', 'पूर्ण');
  String get completeNodeBadgeLabel => t('Complete Set', 'पूर्ण संच');
  String get incompleteNodeBadgeLabel => t('Incomplete', 'अपूर्ण');
  String incompleteNodeHint(int readyLessons) => isMarathi
      ? 'अपूर्ण संच ($readyLessons/5 धडे तयार) • उर्वरित विषय लवकरच येतील'
      : 'Incomplete set ($readyLessons/5 lessons ready) • more subjects coming soon';
  String get completeNodeHint => isMarathi
      ? 'सर्व ४ विषय व संमिश्र महासराव तयार'
      : 'All 4 subjects + Mixed Boss ready';
  String get lessonsInSetHeader => t('SUBJECTS IN THIS NODE', 'या टप्प्यातील विषय धडे');
  String missingSubjectsLabel(String joined) =>
      isMarathi ? 'लवकरच येत आहे: $joined' : 'Coming next: $joined';

  String canonicalSlotSubjectName(int orderIndex) {
    switch (orderIndex) {
      case 1:
        return t('Marathi Grammar', 'मराठी व्याकरण');
      case 2:
        return t('GK & Indian Polity', 'सामान्य ज्ञान व राज्यशास्त्र');
      case 3:
        return t('Mathematics', 'अंकगणित');
      case 4:
        return t('Reasoning Ability', 'बुद्धिमत्ता चाचणी');
      default:
        return t('Mixed 4-Subject Boss', 'संमिश्र महासराव (Boss)');
    }
  }

  // ── Redesigned Weekly Arena, Timed Exam & Analytics ───────────────────
  String get weeklyExamHeaderTitle => t('Weekly Arena', 'साप्ताहिक परीक्षा');
  String get weeklyExamSubtitle => t(
        'State Championship Timed Mock',
        'राज्यस्तरीय वेळबद्ध महासराव परीक्षा',
      );
  String get openCategoryBadge => t('OPEN', 'सुरू');
  String get comingSoonBadge => t('SOON', 'लवकरच');

  String examCategoryLabel(String raw) {
    switch (raw) {
      case 'Police Bharti':
        return t('Police Bharti', 'पोलीस भरती');
      case 'MPSC Rajyaseva':
        return t('MPSC Rajyaseva', 'MPSC राज्यसेवा');
      case 'Combine Group B & C':
        return t('Combine Gr. B & C', 'संयुक्त गट ब व क');
      case 'Talathi Bharti':
        return t('Talathi Bharti', 'तलाठी भरती');
      default:
        return isMarathi ? raw : (containsDevanagari(raw) ? 'Police Bharti' : raw);
    }
  }

  String comingSoonSheetTitle(String exam) => isMarathi
      ? '$exam — लवकरच येत आहे'
      : '$exam — Coming Soon';

  String comingSoonSheetDesc(String exam) => isMarathi
      ? 'आम्ही सध्या $exam साठी अचूक मागील प्रश्नपत्रिका आणि विषयवार चाचण्या तयार करत आहोत. तोपर्यंत पोलीस भरती साप्ताहिक परीक्षा सुरू आहे!'
      : 'We are preparing verified past papers and subject-balanced mock sets for $exam. Meanwhile, the Police Bharti weekly arena is open!';

  String get comingSoonHighlights => t(
        '100-Mark Timed Exams • Real Merit Rank • Verified Keys',
        '१००-गुणांच्या वेळबद्ध चाचण्या • राज्यस्तरीय रँक • अचूक स्पष्टीकरण',
      );
  String get notifyWhenOpen => t('Notify me when this unlocks', 'सुरू झाल्यावर सूचना द्या');
  String get notifyWaitlistJoined => t('Alert enabled for launch day', 'सुरू होताच सूचना दिली जाईल');
  String waitlistSavedSnack(String exam) => isMarathi
      ? '$exam सुरू झाल्यावर तुम्हाला सूचना मिळेल.'
      : 'Reminder saved! We will alert you when $exam launches.';
  String get continuePoliceBharti => t('CONTINUE POLICE BHARTI', 'पोलीस भरती सुरू ठेवा');

  String get countdownDaysShort => t('DAYS', 'दिवस');
  String get countdownHoursShort => t('HRS', 'तास');
  String get countdownMinsShort => t('MIN', 'मिनिटे');
  String get countdownSecsShort => t('SEC', 'सेकंद');
  String get examWindowOpenTitle => t('Live Exam Window Open', 'परीक्षा विंडो सध्या सुरू आहे');
  String examWindowClosesIn(String d) =>
      isMarathi ? 'सत्र बंद होण्यास: $d' : 'Window closes in: $d';
  String get rulesAndPatternTitle => t('Exam Pattern & Rules', 'परीक्षेचे नियम व आराखडा');
  String get rulePositiveOnly => t(
        '+1 mark per correct answer • No negative marking',
        'प्रत्येक बरोबर उत्तरास +१ गुण • निगेटिव्ह मार्किंग नाही',
      );
  String get ruleAutoSubmit => t(
        'Full exam timer auto-submits when time runs out',
        'वेळ संपल्यास परीक्षा पेपर आपोआप सबमिट होतो',
      );
  String get ruleMarkReview => t(
        'Flag tricky questions and jump via the Q-palette anytime',
        'कठीण प्रश्न चिन्हांकित करून सूचीतून केव्हाही सोडवता येतात',
      );
  String questionsCountTag(int count) => isMarathi ? '$count प्रश्न' : '$count Qs';
  String marksCountTag(int marks) => isMarathi ? '$marks गुण' : '$marks Marks';
  String get viewLeaderboardShort => t('View State Standings', 'लीडरबोर्ड पहा');

  // ── Timed Exam & Post-Test Analytics ──────────────────────────────────
  String get quitExamTitle => t('Quit Timed Exam?', 'परीक्षेतून बाहेर पडायचे?');
  String get quitExamDesc => t(
        'Your unsaved exam attempt will be lost and weekly rewards will not be granted.',
        'तुमचा चालू पेपर जतन होणार नाही आणि साप्ताहिक बक्षीस मिळणार नाही.',
      );
  String get submitExamTitle => t('Submit Weekly Exam?', 'चाचणी पेपर सबमिट करायचा?');
  String submitExamDesc(int answered, int total, int flagged) => isMarathi
      ? 'तुम्ही $total पैकी $answered प्रश्न सोडवले आहेत ($flagged पुनरावलोकनासाठी). आता सबमिट करायचे?'
      : 'You answered $answered of $total questions ($flagged marked for review). Submit now?';
  String get submitCaps => t('SUBMIT', 'सबमिट करा');
  String get questionPaletteTitle => t('Question Navigator', 'प्रश्न सूची');
  String get reviewFlagLabel => t('Mark Review', 'चिन्हांकित करा');
  String get reviewedFlagLabel => t('Marked', 'चिन्हांकित');
  String get clearChoiceLabel => t('Clear', 'निवड काढा');
  String get prevQuestionLabel => t('Previous', 'मागील');
  String get nextQuestionLabel => t('Next', 'पुढील');
  String get answeredCountLabel => t('Answered', 'सोडवलेले');
  String get remainingCountLabel => t('Unanswered', 'बाकी');
  String get markedReviewLabel => t('Marked', 'चिन्हांकित');
  String get examSubmittedTitle => t('Exam Completed!', 'चाचणी पूर्ण झाली!');
  String get analyzingScoreSync => t(
        'Grading paper & syncing weekly rewards...',
        'पेपर तपासला जात आहे आणि बक्षिसे सिंक होत आहेत...',
      );
  String get finalScoreLabel => t('Final Score', 'अंतिम गुण');
  String outOfTotalLabel(int total) => isMarathi ? '$total पैकी' : 'out of $total';
  String get attemptedLabel => t('Attempted', 'सोडवलेले');
  String get correctShortLabel => t('Correct', 'बरोबर');
  String get incorrectShortLabel => t('Incorrect', 'चूक');
  String get subjectBreakdownHeading => t('Subject Performance', 'विषयनिहाय कामगिरी');
  String get rewardsUnlockedHeading => t('Rewards Earned', 'मिळालेली बक्षिसे');
  String get weeklyXpBonusSub => t('Added to league score', 'लीग गुणांमध्ये जोडले');
  String get heartsRestoredSub => t('5/5 hearts refilled', 'सर्व ५ हार्ट्स भरले');
  String get reviewAnswerKeyHeading => t('Answer Key & Explanations', 'उत्तरतालिका व स्पष्टीकरण');
  String get filterMistakesOnly => t('Wrong Only', 'फक्त चुका');
  String get filterAllQuestions => t('All', 'सर्व');
  String get backToWeeklyArena => t('BACK TO WEEKLY ARENA', 'साप्ताहिक मंचावर परत या');
  String yourAnswerPrefix(String opt) => isMarathi ? 'तुमचे उत्तर: $opt' : 'Your answer: $opt';
  String correctAnswerPrefix(String opt) => isMarathi ? 'बरोबर उत्तर: $opt' : 'Correct answer: $opt';
  String get skippedAnswerLabel => t('Skipped', 'सोडवले नाही');
  String get refreshStatsTooltip => t('Refresh stats', 'माहिती रिफ्रेश करा');
  String get syncingStatsLabel => t('Syncing latest stats...', 'नवीन माहिती सिंक होत आहे...');
}
