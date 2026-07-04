abstract class FinalExamConstants {
  static const int questionSeconds = 40;
  static const int questionSecondsMin = 10;
  static const int questionSecondsMax = 180;
  static const Duration answerAdvanceDelay = Duration(milliseconds: 450);
  static const Duration timeoutMessageDuration = Duration(seconds: 3);
  static const Duration timeoutMessageMaxDuration = Duration(seconds: 5);
  static const Duration pageTransition = Duration(milliseconds: 520);
  static const Duration questionTransition = Duration(milliseconds: 480);
  static const Duration optionStaggerStep = Duration(milliseconds: 70);
  static const Duration onboardingStaggerStep = Duration(milliseconds: 90);
  static const Duration onboardingRevealDuration = Duration(milliseconds: 520);
  static const int onboardingStepCount = 6;
}
