// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'AIT';

  @override
  String get appTagline => 'Measure your form. Lift better.';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonClose => 'Close';

  @override
  String get commonContinue => 'Continue';

  @override
  String get commonSave => 'Save';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonRetry => 'Try again';

  @override
  String get commonOk => 'OK';

  @override
  String get commonSeeAll => 'See all';

  @override
  String get commonComingSoon => 'Coming soon';

  @override
  String get commonBack => 'Back';

  @override
  String get commonDone => 'Done';

  @override
  String get commonEdit => 'Edit';

  @override
  String get commonAdd => 'Add';

  @override
  String get commonNotSet => 'Not set';

  @override
  String get errorNetwork =>
      'Couldn\'t reach the server. Check your internet connection.';

  @override
  String get errorTimeout =>
      'The server took too long to respond. Please try again.';

  @override
  String get errorSessionExpired =>
      'Your session has expired. Please sign in again.';

  @override
  String get errorInvalidCredentials => 'Incorrect e-mail or password.';

  @override
  String get errorEmailTaken => 'An account with this e-mail already exists.';

  @override
  String get errorInvalidInput =>
      'Some details are invalid. Please check them.';

  @override
  String get errorInvalidCode => 'The code is invalid or has expired.';

  @override
  String get errorTooLarge => 'The video file is too large.';

  @override
  String errorVideoTooLong(String duration, String limit) {
    return 'This video is $duration long; the limit is $limit. Trim it and choose it again.';
  }

  @override
  String get errorUnsupportedMedia =>
      'This file isn\'t a valid video. Upload an MP4, MOV or AVI file.';

  @override
  String get errorRateLimited =>
      'Too many requests. Please try again in a moment.';

  @override
  String get errorNotConfigured => 'This feature hasn\'t been set up yet.';

  @override
  String get errorUnavailable =>
      'This service is unavailable right now. Please try again later.';

  @override
  String get errorAnalysisFailed =>
      'The video couldn\'t be analyzed. Try a clear video that shows your whole body.';

  @override
  String get analysisErrorNoPerson =>
      'Your body wasn\'t clearly visible in the video. Keep the phone steady, get your whole body in frame and record again in good light.';

  @override
  String get analysisErrorExerciseMismatch =>
      'The video doesn\'t look like the exercise you chose. Pick the right exercise on the home screen and upload the video again.';

  @override
  String get analysisErrorLooksLikeSquat =>
      'This video looks like a squat, not a lunge. Pick Squat on the home screen and upload the video again.';

  @override
  String get analysisErrorLooksLikeLunge =>
      'This video looks like a lunge, not a squat. Pick Lunge on the home screen and upload the video again.';

  @override
  String get analysisErrorUnreadable =>
      'The video couldn\'t be opened or is incomplete. The file may be damaged; record it again with your phone\'s camera and upload it.';

  @override
  String get analysisErrorTooShort =>
      'The video is too short. Upload a video of at least 2 seconds with at least one full repetition.';

  @override
  String get analysisErrorBodyOutOfFrame =>
      'Part of your body (usually your feet or knees) was out of frame. Move the phone back so you\'re visible from head to toe.';

  @override
  String get analysisErrorUnsupported =>
      'This exercise can\'t be analyzed yet.';

  @override
  String get analysisErrorUnsuitable =>
      'The video couldn\'t be read or isn\'t suitable for analysis. Upload a clear, short video.';

  @override
  String get analysisErrorUnavailable =>
      'The analysis service isn\'t ready right now. Please try again later.';

  @override
  String get analysisErrorInterrupted =>
      'The analysis was interrupted because the server restarted. Please upload the video again.';

  @override
  String get warningTitle => 'About this recording';

  @override
  String get warningCameraTooFar =>
      'The camera was too far away; move a little closer next time.';

  @override
  String get warningCameraTooClose =>
      'The camera was too close; step back a little next time.';

  @override
  String get warningLowPoseConfidence =>
      'Your body wasn\'t clearly detected at times; make sure your whole body is in frame.';

  @override
  String get warningBodyPartlyOut =>
      'Your body wasn\'t fully visible in some frames; keep that in mind when reading the results.';

  @override
  String get warningLowFrameRate =>
      'The video\'s frame rate is low, so the results may be less reliable.';

  @override
  String get errorServer =>
      'Something went wrong on our side. Please try again.';

  @override
  String get errorUnknown => 'Something went wrong. Please try again.';

  @override
  String get errorDeviceChangeRequired =>
      'This account is registered to another device. Enter the code we e-mailed you to move it here.';

  @override
  String get errorDeviceLimit =>
      'This account has used its device changes for the last 30 days and can\'t move to a new device right now. Memberships are personal. Write to us if you need help.';

  @override
  String get errorDeviceReplaced =>
      'Your account moved to another device, so you were signed out here. If this wasn\'t you, change your password now.';

  @override
  String get deviceChangeTitle => 'New device';

  @override
  String get deviceChangeBody =>
      'Memberships are personal and work on one device. This account is currently registered to another device.';

  @override
  String get deviceChangeCodePrompt =>
      'Enter the code we e-mailed you to move your account to this device. Your other device will be signed out.';

  @override
  String get deviceChangeLimitNote =>
      'You can change devices at most twice in 30 days.';

  @override
  String get deviceChangeAction => 'Move to this device';

  @override
  String get errorDailyLimit =>
      'You\'ve used today\'s free videos. They renew tomorrow.';

  @override
  String quotaRemaining(int remaining, int limit) {
    return '$remaining of $limit free videos left today.';
  }

  @override
  String quotaUsedUp(int limit) {
    return 'You\'ve used today\'s free videos. You can upload $limit free videos every day; they renew tomorrow.';
  }

  @override
  String quotaNotEnough(int remaining, int count) {
    return 'You have $remaining free videos left today, not enough for $count sets. Pick fewer sets or try again tomorrow.';
  }

  @override
  String get exerciseSquat => 'Squat';

  @override
  String get exercisePushUp => 'Push-up';

  @override
  String get exerciseBicepsCurl => 'Biceps curl';

  @override
  String get exercisePlank => 'Plank';

  @override
  String get exerciseLunge => 'Lunge';

  @override
  String get exerciseDeadlift => 'Deadlift';

  @override
  String get exerciseShoulderPress => 'Shoulder press';

  @override
  String get exerciseSquatDescription =>
      'A fundamental compound movement for lower-body strength. Hip, knee and ankle control determine good form.';

  @override
  String get exercisePushUpDescription =>
      'A functional movement that builds chest, shoulder and arm strength while training trunk stability.';

  @override
  String get exerciseBicepsCurlDescription =>
      'A dumbbell isolation exercise for the front of the upper arm. Keeping the elbows still and the tempo controlled is what makes the form right.';

  @override
  String get exercisePlankDescription =>
      'An isometric exercise that builds core endurance and postural stability.';

  @override
  String get exerciseLungeDescription =>
      'A lower-body movement that builds single-leg strength, balance and coordination.';

  @override
  String get exerciseDeadliftDescription =>
      'A fundamental strength exercise built on the hip hinge that strengthens the posterior chain.';

  @override
  String get exerciseShoulderPressDescription =>
      'A pressing movement for shoulder and arm strength that requires trunk control.';

  @override
  String get muscleCore => 'Core muscles';

  @override
  String get muscleCalves => 'Calves';

  @override
  String get muscleForearms => 'Forearms';

  @override
  String get squatMistake1 => 'Knees caving inward';

  @override
  String get squatMistake2 => 'Leaning the torso too far forward';

  @override
  String get squatMistake3 => 'Heels lifting off the floor';

  @override
  String get squatMistake4 => 'Not squatting deep enough';

  @override
  String get squatTip1 => 'Place your feet shoulder-width apart.';

  @override
  String get squatTip2 => 'Keep your knees in line with your toes.';

  @override
  String get squatTip3 => 'Keep a controlled tempo on the way down and up.';

  @override
  String get pushUpMistake1 => 'Hips sagging';

  @override
  String get pushUpMistake2 => 'Elbows flaring out too wide';

  @override
  String get pushUpMistake3 => 'Pushing the head forward';

  @override
  String get pushUpMistake4 => 'Not completing the full range';

  @override
  String get pushUpTip1 => 'Keep shoulders, hips and feet in one line.';

  @override
  String get pushUpTip2 => 'Bend your elbows at about 45° to your body.';

  @override
  String get pushUpTip3 =>
      'Lower your chest close to the floor and press until your arms are straight.';

  @override
  String get bicepsCurlMistake1 => 'Swinging the body for momentum';

  @override
  String get bicepsCurlMistake2 => 'Elbows drifting forward';

  @override
  String get bicepsCurlMistake3 =>
      'Not fully extending or fully bending the arm';

  @override
  String get bicepsCurlTip1 => 'Keep your elbows fixed at your sides.';

  @override
  String get bicepsCurlTip2 =>
      'Lift the dumbbell to your shoulder and fully straighten your arm on the way down.';

  @override
  String get bicepsCurlTip3 => 'Keep the tempo controlled both up and down.';

  @override
  String get plankMistake1 => 'Lower back sagging';

  @override
  String get plankMistake2 => 'Hips raised too high';

  @override
  String get plankMistake3 => 'Neck not kept neutral';

  @override
  String get plankTip1 => 'Keep your elbows under your shoulders.';

  @override
  String get plankTip2 => 'Brace your abs and glutes.';

  @override
  String get plankTip3 => 'Don\'t hold your breath; breathe steadily.';

  @override
  String get lungeMistake1 => 'Front knee travelling far past the toes';

  @override
  String get lungeMistake2 => 'Torso dropping forward';

  @override
  String get lungeMistake3 => 'Losing balance';

  @override
  String get lungeTip1 => 'Take a long enough step.';

  @override
  String get lungeTip2 => 'Keep your torso upright.';

  @override
  String get lungeTip3 => 'Lower your back knee close to the floor.';

  @override
  String get deadliftMistake1 => 'Rounding the back';

  @override
  String get deadliftMistake2 => 'Letting the bar drift away from the body';

  @override
  String get deadliftMistake3 => 'Starting the lift with the lower back';

  @override
  String get deadliftTip1 => 'Start the movement by hinging at the hips.';

  @override
  String get deadliftTip2 => 'Keep the bar close to your legs.';

  @override
  String get deadliftTip3 => 'Keep your back neutral and braced.';

  @override
  String get shoulderPressMistake1 => 'Over-arching the lower back';

  @override
  String get shoulderPressMistake2 => 'Elbows flaring out too wide';

  @override
  String get shoulderPressMistake3 => 'Using a partial range of motion';

  @override
  String get shoulderPressTip1 => 'Brace your core to keep your torso stable.';

  @override
  String get shoulderPressTip2 =>
      'Press the weight in a straight line overhead.';

  @override
  String get shoulderPressTip3 => 'Lower the weight with control.';

  @override
  String get issueInsufficientDepth => 'You didn\'t squat deep enough.';

  @override
  String get issueInsufficientDepthFix =>
      'Aim to lower your hips to knee level.';

  @override
  String get issueKneeAngle => 'Your knees didn\'t bend enough.';

  @override
  String get issueKneeAngleFix =>
      'Push your hips back and bend your knees further.';

  @override
  String get issueTooDeep =>
      'You went too deep or lost stability at the bottom.';

  @override
  String get issueTooDeepFix =>
      'Stay at a depth where you can stay in control at the bottom.';

  @override
  String get issueTooFast => 'You moved too fast.';

  @override
  String get issueTooFastFix =>
      'Take about 2 seconds on the way down and rise with control.';

  @override
  String get issueIncompleteRep => 'Some repetitions weren\'t completed.';

  @override
  String get issueIncompleteRepFix =>
      'Go all the way down and all the way up on every rep.';

  @override
  String get issueTorsoLean => 'Your torso leaned too far forward.';

  @override
  String get issueTorsoLeanFix => 'Keep your chest up and look ahead.';

  @override
  String get issueHipHinge => 'Your hips didn\'t go back far enough.';

  @override
  String get issueHipHingeFix => 'Start the descent by pushing your hips back.';

  @override
  String get issueHeelRise => 'Your heels came off the floor.';

  @override
  String get issueHeelRiseFix =>
      'Keep your weight on your heels and press them into the floor.';

  @override
  String get issueKneeValgus => 'Your knees caved inward.';

  @override
  String get issueKneeValgusFix =>
      'Push your knees out so they track over your toes.';

  @override
  String get issueKneeShift => 'Your knees drifted to one side.';

  @override
  String get issueKneeShiftFix =>
      'Keep your weight even on both feet and your knees centered.';

  @override
  String get issueHipsSagging => 'Your hips sagged.';

  @override
  String get issueHipsSaggingFix =>
      'Brace your abs and glutes to keep your body straight.';

  @override
  String get issueHipsTooHigh => 'Your hips were too high.';

  @override
  String get issueHipsTooHighFix =>
      'Lower your hips in line with your shoulders and heels.';

  @override
  String get issueBackBent => 'Your back appears bent.';

  @override
  String get issueBackBentFix => 'Form a straight line from head to heels.';

  @override
  String get issueNotLowEnough => 'Your chest didn\'t get low enough.';

  @override
  String get issueNotLowEnoughFix =>
      'Lower until your elbows bend to about 90°.';

  @override
  String get issueIncompleteUp => 'Your arms didn\'t fully extend.';

  @override
  String get issueIncompleteUpFix =>
      'Fully straighten your arms at the top of every rep.';

  @override
  String get issueElbowsFlared => 'Your elbows flared out too wide.';

  @override
  String get issueElbowsFlaredFix =>
      'Keep your elbows at about 45° to your body.';

  @override
  String get issueCurlPartialRange => 'You did partial reps.';

  @override
  String get issueCurlPartialRangeFix =>
      'Lift the dumbbell to your shoulder and fully straighten your arm on the way down.';

  @override
  String get issueCurlTooFast => 'Your reps were too fast.';

  @override
  String get issueCurlTooFastFix => 'Lift and lower slowly and with control.';

  @override
  String get issueCurlBodySwing => 'You swung your body for momentum.';

  @override
  String get issueCurlBodySwingFix =>
      'Keep your torso still; if the weight forces you to swing, pick a lighter dumbbell.';

  @override
  String get issueCurlElbowDrift => 'Your elbows moved away from your body.';

  @override
  String get issueCurlElbowDriftFix =>
      'Keep your elbows at your sides; only your forearms should move.';

  @override
  String get issueLungeShallow => 'You didn\'t go deep enough.';

  @override
  String get issueLungeShallowFix =>
      'Lower until your back knee is close to the floor; your front knee should be at about 90°.';

  @override
  String get issueLungeKneePastToes =>
      'Your front knee went too far past your toes.';

  @override
  String get issueLungeKneePastToesFix =>
      'Take a slightly longer step and keep your weight on your front heel.';

  @override
  String get issuePlankHeadDropped => 'Your head dropped.';

  @override
  String get issuePlankHeadDroppedFix =>
      'Keep your neck in line with your body and look at the floor.';

  @override
  String get issueShoulders => 'Your shoulder alignment slipped.';

  @override
  String get issueShouldersFix =>
      'Place your hands directly under your shoulders.';

  @override
  String get issueGeneric => 'There\'s something to improve in your form.';

  @override
  String get issueGenericFix => 'Repeat the movement slowly and with control.';

  @override
  String get issueNoReps => 'No completed repetition was found.';

  @override
  String get issueNoRepsFix =>
      'Complete the movement fully at least once and make sure the camera sees your whole body.';

  @override
  String get issueNoneTitle => 'No clear form issues found.';

  @override
  String get issueNoneMessage =>
      'Keep the same control and gradually increase your repetitions.';

  @override
  String programSetsReps(int sets, int reps) {
    return '$sets sets × $reps reps';
  }

  @override
  String programSetsSeconds(int sets, int seconds) {
    return '$sets sets × $seconds s';
  }

  @override
  String get focusLowerBody => 'Lower body';

  @override
  String get focusUpperBody => 'Upper body';

  @override
  String get focusRecovery => 'Recovery';

  @override
  String get focusFullBody => 'Full body';

  @override
  String get focusPosterior => 'Posterior chain';

  @override
  String get focusCoreMobility => 'Core and mobility';

  @override
  String get focusRest => 'Rest';

  @override
  String get noteKneesOverToes => 'Keep knees in line with your toes.';

  @override
  String get noteTorsoUpright => 'Keep your torso upright.';

  @override
  String get noteCoreBraced => 'Keep your core braced.';

  @override
  String get noteHipsShouldersLine => 'Keep hips and shoulders in line.';

  @override
  String get noteNoLowerBackArch => 'Don\'t over-arch your lower back.';

  @override
  String get noteControlledDescent => 'Lower with control.';

  @override
  String get noteCoreStability => 'Keep your trunk stable.';

  @override
  String get noteNoSag => 'Don\'t let your lower back sag.';

  @override
  String get noteNeutralBack => 'Keep your back neutral.';

  @override
  String get noteBalance => 'Focus on balance.';

  @override
  String get noteBreathing => 'Keep breathing steadily.';

  @override
  String get noteMobility => 'Focus on range of motion.';

  @override
  String get noteElbowsStill => 'Keep your elbows still.';

  @override
  String get onboardingSkip => 'Skip';

  @override
  String get onboardingStart => 'Get started';

  @override
  String get onboardingCaptureTitle => 'Record your exercise';

  @override
  String get onboardingCaptureBody =>
      'Record with your camera or pick a video from your gallery. A short clip showing your whole body is enough.';

  @override
  String get onboardingAnalyzeTitle => 'Get your form assessed';

  @override
  String get onboardingAnalyzeBody =>
      'The AI counts your reps, scores your form and shows what to correct.';

  @override
  String get onboardingProgressTitle => 'Track your progress';

  @override
  String get onboardingProgressBody =>
      'Your analyses are saved to your account. See how your score, weight and measurements change over time.';

  @override
  String get commonPleaseWait => 'Please wait…';

  @override
  String get validationNameRequired => 'Your full name is required.';

  @override
  String get validationNameFull => 'Please enter your first and last name.';

  @override
  String get validationEmailRequired => 'E-mail address is required.';

  @override
  String get validationEmailInvalid =>
      'Enter a valid e-mail address (e.g. name@example.com).';

  @override
  String get validationPasswordRequired => 'Password is required.';

  @override
  String validationPasswordMin(int min) {
    return 'Password must be at least $min characters.';
  }

  @override
  String validationPasswordMax(int max) {
    return 'Password can be at most $max characters.';
  }

  @override
  String get validationPasswordLetterDigit =>
      'Password must contain at least one letter and one digit.';

  @override
  String get validationConfirmRequired => 'Re-enter your password.';

  @override
  String get validationPasswordsMismatch => 'Passwords don\'t match.';

  @override
  String get validationCode => 'Enter the 6-digit code.';

  @override
  String get authShowPassword => 'Show password';

  @override
  String get authHidePassword => 'Hide password';

  @override
  String get authGoogleContinue => 'Continue with Google';

  @override
  String get authGoogleSignUp => 'Sign up with Google';

  @override
  String get authAppleContinue => 'Continue with Apple';

  @override
  String get authAppleSignUp => 'Sign up with Apple';

  @override
  String get authOr => 'or';

  @override
  String authWelcomeBack(String name) {
    return 'Welcome back, $name!';
  }

  @override
  String authAccountCreated(String name) {
    return 'Your account is ready. Welcome, $name!';
  }

  @override
  String get authEmail => 'E-mail address';

  @override
  String get authEmailHint => 'name@example.com';

  @override
  String get authPassword => 'Password';

  @override
  String get authConfirmPassword => 'Confirm password';

  @override
  String get authFullName => 'Full name';

  @override
  String get authFullNameHint => 'Jane Smith';

  @override
  String get authRememberMe => 'Remember me';

  @override
  String get authForgotPassword => 'Forgot password?';

  @override
  String get authSignIn => 'Sign in';

  @override
  String get authSigningIn => 'Signing in…';

  @override
  String get authSignUp => 'Sign up';

  @override
  String get authCreateAccount => 'Create account';

  @override
  String get authCreatingAccount => 'Creating account…';

  @override
  String get authNoAccount => 'Don\'t have an account?';

  @override
  String get authHaveAccount => 'Already have an account?';

  @override
  String get authTermsPrefix => 'I have read and accept the ';

  @override
  String get authTermsMiddle => ' and the ';

  @override
  String get authTermsSuffix => '.';

  @override
  String get authTermsRequired => 'You need to accept the terms to continue.';

  @override
  String get authConsentText => 'I have read the ';

  @override
  String get authConsentSuffix => ' and give my explicit consent.';

  @override
  String get authConsentRequired =>
      'You need to consent to your videos being processed for analysis.';

  @override
  String get authKvkkInfoPrefix =>
      'How your personal data is processed is explained in the ';

  @override
  String get authKvkkInfoSuffix => '.';

  @override
  String authSocialNotConfigured(String provider) {
    return 'Sign-in with $provider isn\'t available on this device yet. You can continue with e-mail and password for now.';
  }

  @override
  String get authLoginTitle => 'Welcome back';

  @override
  String get authLoginSubtitle => 'Sign in to pick up where you left off.';

  @override
  String get authRegisterTitle => 'Create your account';

  @override
  String get authRegisterSubtitle =>
      'Your analyses are saved to your account so you can follow your progress on any device.';

  @override
  String get authHeroTitle => 'Better form,\nrep after rep.';

  @override
  String get authHeroBody =>
      'Upload your video; we count your reps and measure your form.';

  @override
  String get authFeatureCaptureTitle => 'Record or upload';

  @override
  String get authFeatureCaptureBody =>
      'Record with your camera or pick a video.';

  @override
  String get authFeatureFeedbackTitle => 'Clear feedback';

  @override
  String get authFeatureFeedbackBody =>
      'Form score, rep count and specific corrections.';

  @override
  String get authFeatureProgressTitle => 'Progress tracking';

  @override
  String get authFeatureProgressBody =>
      'How your score and measurements change over time.';

  @override
  String passwordRuleLength(int min) {
    return 'At least $min characters';
  }

  @override
  String get passwordRuleLetter => 'One letter';

  @override
  String get passwordRuleDigit => 'One digit';

  @override
  String get passwordRuleMet => 'met';

  @override
  String get passwordRuleUnmet => 'not met';

  @override
  String get resetTitle => 'Reset password';

  @override
  String get resetIntro =>
      'Enter your account\'s e-mail address and we\'ll send you a 6-digit code.';

  @override
  String resetCodeSentBody(String email) {
    return 'If an account exists for $email, we sent a code. Enter it with your new password.';
  }

  @override
  String get resetSendCode => 'Send code';

  @override
  String get resetCode => 'Verification code';

  @override
  String get resetNewPassword => 'New password';

  @override
  String get resetSetPassword => 'Change password';

  @override
  String get resetResend => 'Resend code';

  @override
  String resetResendIn(int seconds) {
    return 'You can resend in ${seconds}s';
  }

  @override
  String get resetSuccess =>
      'Your password was changed. You can sign in with your new password.';

  @override
  String get verifyTitle => 'Verify your e-mail';

  @override
  String verifyBody(String email) {
    return 'Enter the 6-digit code we sent to $email.';
  }

  @override
  String get verifyAction => 'Verify';

  @override
  String get verifyResend => 'Send a new code';

  @override
  String get verifyCodeSent => 'A new code was sent to your e-mail.';

  @override
  String get verifySuccess => 'Your e-mail is verified.';

  @override
  String get legalTermsTitle => 'Terms of Use';

  @override
  String get legalPrivacyTitle => 'Privacy Policy';

  @override
  String get navHome => 'Home';

  @override
  String get navProgram => 'Plan';

  @override
  String get navProgress => 'Progress';

  @override
  String get navHistory => 'History';

  @override
  String get navProfile => 'Profile';

  @override
  String unitSeconds(int seconds) {
    return '${seconds}s';
  }

  @override
  String recordTitle(String exercise) {
    return 'Record $exercise';
  }

  @override
  String get recordSwitchCamera => 'Switch camera';

  @override
  String get recordFramingHint =>
      'Prop up your phone, step back 2-3 meters and make sure your whole body is in the frame.';

  @override
  String get filmSquat =>
      'Put the phone at waist height, from the front or 45° to the side; step back 2-3 meters.';

  @override
  String get filmPushUp =>
      'Put the phone on the floor, exactly to your side; your whole body should show.';

  @override
  String get filmBicepsCurl =>
      'Put the phone at chest height, from the front or side; your arms and torso should show.';

  @override
  String get filmPlank =>
      'Put the phone on the floor, exactly to your side; shoulders, hips and heels should show.';

  @override
  String get filmLunge =>
      'Put the phone to your side at hip height; keep the space you step into in the frame.';

  @override
  String get checkTitle => 'Before you record';

  @override
  String get checkWholeBody =>
      'Keep your whole body in the frame for the whole set (the outline on screen helps).';

  @override
  String get checkPhoneSteady =>
      'Lean the phone against something; don\'t hold it.';

  @override
  String get checkLight =>
      'Use a bright room, with the light in front of you, not behind.';

  @override
  String get checkReady => 'I\'m ready, start recording';

  @override
  String get recordGetReady => 'Get ready…';

  @override
  String get recordRecordingHint =>
      'Move with control. Tap stop when you\'re done; up to 60 seconds are recorded.';

  @override
  String get recordGo => 'Go';

  @override
  String get recordStart => 'Start recording';

  @override
  String get recordStop => 'Stop recording';

  @override
  String get recordCameraError =>
      'Couldn\'t access the camera. Check camera permission and try again, or upload a video instead.';

  @override
  String get progressTitle => 'Analysis';

  @override
  String get progressUploading => 'Uploading video';

  @override
  String get progressQueued => 'Waiting to be analyzed';

  @override
  String get progressProcessing => 'Analyzing your movement';

  @override
  String progressVideoSize(String size) {
    return '$size MB video';
  }

  @override
  String get progressLeaveHint =>
      'You can leave this screen; the result will appear in History when it\'s ready.';

  @override
  String get progressFailedTitle => 'Analysis couldn\'t be completed';

  @override
  String voiceResultSummary(int score, int reps, String issue) {
    return 'Analysis complete. Your score is $score. $reps reps. $issue';
  }

  @override
  String voicePlankSummary(int score, int seconds, String issue) {
    return 'Analysis complete. Your score is $score. $seconds second plank. $issue';
  }

  @override
  String get scoreExcellent => 'Excellent';

  @override
  String get scoreGood => 'Good';

  @override
  String get scoreFair => 'Fair';

  @override
  String get scoreNeedsWork => 'Needs work';

  @override
  String get resultScoreCaption => 'form score';

  @override
  String get resultNotScored => 'Not scored';

  @override
  String get resultNotScoredBody =>
      'No completed repetition was found in the video, so it wasn\'t scored. Complete the movement fully at least once and try again.';

  @override
  String get resultNotScoredBodyPlank =>
      'No plank hold of at least a few seconds was found in the video, so it wasn\'t scored. Film from the side with your whole body in the frame and hold the position for a few seconds.';

  @override
  String get resultReps => 'Reps';

  @override
  String get resultHoldTime => 'Hold time';

  @override
  String get resultDuration => 'Duration';

  @override
  String get resultConfidence => 'Detection';

  @override
  String resultValidRepsNote(int valid, int total) {
    return '$valid of $total reps counted.';
  }

  @override
  String resultFormNoteReps(int count) {
    return '$count of them still count, but your form was off.';
  }

  @override
  String get issueFormNote => 'The rep still counts, but your form was off.';

  @override
  String get replayTitle => 'Watch your analysis';

  @override
  String get replayHint =>
      'The skeleton turns red where your form slipped. Tap a rep to watch it in slow motion.';

  @override
  String get replayHintSkeletonOnly =>
      'The video isn\'t on this device, so you\'re watching your movement as a skeleton. Tap a rep to watch it in slow motion.';

  @override
  String replayRepCounter(int done, int total) {
    return 'Rep $done/$total';
  }

  @override
  String replayRepIssue(int rep, String issue) {
    return 'Rep $rep · $issue';
  }

  @override
  String replayRepTooltip(int number) {
    return 'Watch rep $number in slow motion';
  }

  @override
  String get replayWorstMoment => 'Worst moment';

  @override
  String get replaySkeleton => 'Show / hide skeleton';

  @override
  String get replayPlay => 'Play';

  @override
  String get replayPause => 'Pause';

  @override
  String get replayWatch => 'Watch this moment';

  @override
  String get resultSummaryClean => 'No clear form issues found. Great work!';

  @override
  String resultSummaryIssues(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'There are $count things to improve.',
      one: 'There is 1 thing to improve.',
    );
    return '$_temp0';
  }

  @override
  String get resultDepthTitle => 'Depth';

  @override
  String get resultAvgKneeAngle => 'Average lowest knee angle';

  @override
  String get resultAvgKneeAngleHelp =>
      'Lower means deeper; around 90° is a common target.';

  @override
  String get resultRangeOfMotion => 'Range of motion';

  @override
  String get resultRangeOfMotionHelp =>
      'Difference between your knee\'s most open and most bent position.';

  @override
  String get resultIssuesTitle => 'What to improve';

  @override
  String get resultTipsTitle => 'Tips';

  @override
  String get resultNewAnalysis => 'New analysis';

  @override
  String get resultDisclaimer =>
      'This assessment is generated by AI and isn\'t medical advice. Stop if you feel pain.';

  @override
  String get homeTitle => 'Home';

  @override
  String homeGreeting(String name) {
    return 'Hi, $name';
  }

  @override
  String get homeVerifyEmail =>
      'Verify your e-mail; it\'s how you\'ll recover your account if you forget your password.';

  @override
  String get homeNewAnalysis => 'New analysis';

  @override
  String get homeNewAnalysisBody =>
      'Choose the exercise, then upload or record 1-3 sets of it.';

  @override
  String get homeUploadVideo => 'Upload video';

  @override
  String get homeRecordVideo => 'Record';

  @override
  String progressUploadingSet(int current, int total) {
    return 'Uploading set $current/$total';
  }

  @override
  String progressProcessingSets(int done, int total) {
    return 'Analyzing sets ($done/$total done)';
  }

  @override
  String sessionSetCount(int count) {
    return '$count sets';
  }

  @override
  String sessionSet(int number) {
    return 'Set $number';
  }

  @override
  String get sessionSetsTitle => 'Sets';

  @override
  String get sessionAverageScore => 'Average form score';

  @override
  String get sessionTotalReps => 'Total reps';

  @override
  String get sessionTotalHold => 'Total time';

  @override
  String get sessionSetFailed => 'This set could not be analyzed.';

  @override
  String get sessionFatigue =>
      'Your form score dropped in the later sets. Try resting a little longer between sets or doing fewer reps.';

  @override
  String voiceSessionSummary(int sets, int score, int reps) {
    return 'Analysis complete. Average score of $sets sets: $score. $reps reps in total.';
  }

  @override
  String recordSetSaved(int number) {
    return 'Set $number saved';
  }

  @override
  String get recordSetsHint =>
      'You can record up to 3 sets of the same exercise, from different angles too.';

  @override
  String recordAnotherSet(int number) {
    return 'Record set $number';
  }

  @override
  String recordAnalyzeSets(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Analyze $count sets',
      one: 'Analyze',
    );
    return '$_temp0';
  }

  @override
  String get uploadMaxSets =>
      'You can upload up to 3 sets; the first 3 videos were taken.';

  @override
  String get setsTitle => 'Your sets';

  @override
  String get setsHint =>
      'Add videos of up to 3 sets of the same exercise. Each set is a separate video; film from the front, side, back or the same angle.';

  @override
  String get setsEmptySlot => 'No video yet';

  @override
  String get setsChooseVideo => 'Choose video';

  @override
  String get setsRemove => 'Remove video';

  @override
  String setsPreparing(int percent) {
    return 'Preparing video $percent%';
  }

  @override
  String setsAnalyze(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Analyze $count sets',
      one: 'Analyze 1 set',
      zero: 'Add a set first',
    );
    return '$_temp0';
  }

  @override
  String get homeCaptureTip =>
      'For best results, keep your whole body in frame and the room well lit.';

  @override
  String get homeSummary => 'Summary';

  @override
  String get homeThisWeek => 'This week';

  @override
  String get homeAverageScore => 'Average';

  @override
  String get homeBestScore => 'Best';

  @override
  String get homeLatest => 'Latest analysis';

  @override
  String get homeEmptyTitle => 'No analyses yet';

  @override
  String get homeEmptyBody =>
      'Your results will appear here after your first analysis.';

  @override
  String get homeToday => 'Today\'s plan';

  @override
  String get homeLibrary => 'Exercises';

  @override
  String get homeAiAnalysis => 'Form analysis';

  @override
  String get historyTitle => 'History';

  @override
  String historyCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count analyses',
      one: '1 analysis',
    );
    return '$_temp0';
  }

  @override
  String historyReps(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reps',
      one: '1 rep',
    );
    return '$_temp0';
  }

  @override
  String get historyAll => 'All';

  @override
  String get historyErrorTitle => 'Couldn\'t load history';

  @override
  String get historyNoMatch => 'No analyses for this exercise';

  @override
  String get historyNoMatchBody => 'Choose another filter.';

  @override
  String get detailFavorite => 'Add to favorites';

  @override
  String get detailUnfavorite => 'Remove from favorites';

  @override
  String get detailComingSoonBody =>
      'Analysis for this exercise isn\'t ready yet. For now, squats and push-ups can be analyzed.';

  @override
  String get detailMuscles => 'Target muscles';

  @override
  String get detailMistakes => 'Common mistakes';

  @override
  String get progressPageTitle => 'Progress';

  @override
  String get progressPageSubtitle =>
      'Track your form score, weight and measurements.';

  @override
  String get progressLocalNote =>
      'Your weight and measurements are stored with your account on our servers in Turkey, so they aren\'t lost when you change phones.';

  @override
  String get progressScoreTitle => 'Form score';

  @override
  String get progressScoreEmptyTitle =>
      'At least 2 analyses needed for a trend';

  @override
  String get progressScoreEmptyBody =>
      'As you do more analyses, you\'ll see how your form score changes here.';

  @override
  String get progressWeightTitle => 'Weight';

  @override
  String get progressGoalAndHeight => 'Goal and height';

  @override
  String get progressWeightEmptyTitle => 'Log your weight';

  @override
  String get progressWeightEmptyBody =>
      'Log your weight regularly to see how it changes over time.';

  @override
  String get progressAddWeight => 'Log weight';

  @override
  String progressGoal(String target) {
    return 'Goal: $target kg';
  }

  @override
  String get progressHeight => 'Height';

  @override
  String get progressTargetWeight => 'Target weight';

  @override
  String get progressCurrentWeight => 'Current weight';

  @override
  String get bodySetupTitle => 'Let\'s calculate your BMI';

  @override
  String get bodySetupBody =>
      'Enter your height and current weight; the BMI uses your current weight. Add a target too and see how close you get as you log your weight each week.';

  @override
  String get bodySetupSave => 'Save and calculate';

  @override
  String get progressTargetWeightOptional => 'Target weight (optional)';

  @override
  String get progressRequired => 'This field is required.';

  @override
  String progressToGoal(String kg) {
    return '$kg kg to go';
  }

  @override
  String get progressGoalReached => 'You reached your target weight! 🎉';

  @override
  String progressLastWeighIn(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Last weigh-in: $days days ago',
      one: 'Last weigh-in: yesterday',
      zero: 'Last weigh-in: today',
    );
    return '$_temp0';
  }

  @override
  String get progressWeighInDue =>
      'Time for your weekly weigh-in: log this week\'s weight.';

  @override
  String get progressAddWeightThisWeek => 'Log this week\'s weight';

  @override
  String progressRangeError(String min, String max, String unit) {
    return 'Enter a value between $min and $max $unit.';
  }

  @override
  String get progressMeasurementsTitle => 'Body measurements';

  @override
  String get progressMeasurementsEmptyTitle => 'No measurements yet';

  @override
  String get progressMeasurementsEmptyBody =>
      'Add measurements like waist and hips to track how they change.';

  @override
  String get progressAddMeasurement => 'Add measurement';

  @override
  String progressMeasurementFrom(String value) {
    return 'Started at $value cm';
  }

  @override
  String get measureWaist => 'Waist';

  @override
  String get measureHip => 'Hips';

  @override
  String get measureChest => 'Chest';

  @override
  String get measureArm => 'Arm';

  @override
  String get measureThigh => 'Thigh';

  @override
  String get bmiTitle => 'Body mass index';

  @override
  String get bmiUnder => 'Underweight';

  @override
  String get bmiNormal => 'Normal';

  @override
  String get bmiOver => 'Overweight';

  @override
  String get bmiObese => 'Obese';

  @override
  String get bmiNote => 'BMI doesn\'t account for muscle mass.';

  @override
  String get programTitle => 'Plan';

  @override
  String get programSubtitle =>
      'Put your workouts on the days that suit you and check them off.';

  @override
  String get programThisWeek => 'This week';

  @override
  String programDaysDone(int done, int total) {
    return '$done/$total workouts';
  }

  @override
  String get programToday => 'Today';

  @override
  String get programMarkDone => 'Mark the workout as done';

  @override
  String get programAnalyze => 'Record and analyze';

  @override
  String get programRestDayBody =>
      'Rest day. A light walk or some stretching is fine.';

  @override
  String programWorkoutTitle(int number) {
    return 'Workout $number';
  }

  @override
  String get programPickDay => 'Pick a day';

  @override
  String get programDayHint => 'Which day will you do this workout?';

  @override
  String programStars(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count-week streak',
      one: '1-week streak',
      zero: 'No stars yet',
    );
    return '$_temp0';
  }

  @override
  String get programStarsHint =>
      'Finish every workout of the week to earn a star. Miss a week and the streak starts over.';

  @override
  String get programCongratsTitle => 'Congratulations!';

  @override
  String programCongratsBody(int stars) {
    return 'You finished every workout this week and earned a star. Your streak: $stars weeks.';
  }

  @override
  String get programCongratsAction => 'Great';

  @override
  String get programWeekCalendar => 'Weekly calendar';

  @override
  String get profileTitle => 'Profile';

  @override
  String get profileAnalyses => 'Analyses';

  @override
  String get profileAchievements => 'Achievements';

  @override
  String get profileFavorites => 'Favorite exercises';

  @override
  String get profileVerified => 'Verified';

  @override
  String get profileNotVerified => 'Not verified';

  @override
  String get profilePhotoChoose => 'Choose a photo';

  @override
  String get profilePhotoRemove => 'Remove photo';

  @override
  String get profilePhotoEdit => 'Change profile photo';

  @override
  String get profileSubtitle =>
      'Your account details, stats and achievements in one place.';

  @override
  String get profileAccountSettings => 'Account settings';

  @override
  String get historySubtitle =>
      'Review all your analyses and track your progress.';

  @override
  String get historyStatTotal => 'Total analyses';

  @override
  String get historyStatBest => 'Best score';

  @override
  String get historyStatAverage => 'Average score';

  @override
  String get settingsSubtitle =>
      'Manage your app preferences and account settings.';

  @override
  String get settingsAppearanceBody => 'Choose the app theme.';

  @override
  String get settingsLanguageBody => 'Choose the app language.';

  @override
  String get setsFilmingTipTitle => 'Filming tip';

  @override
  String get achievementUnlocked => 'unlocked';

  @override
  String get achievementLocked => 'locked';

  @override
  String get achievementFirstTitle => 'First step';

  @override
  String get achievementFirstBody => 'Complete your first analysis.';

  @override
  String get achievementTenTitle => 'Committed';

  @override
  String achievementTenBody(int count) {
    return 'Complete 10 analyses ($count/10).';
  }

  @override
  String get achievementNinetyTitle => 'Near perfect';

  @override
  String get achievementNinetyBody => 'Score 90 or more in an analysis.';

  @override
  String get achievementCleanTitle => 'Clean form';

  @override
  String get achievementCleanBody => 'Finish a set with no form issues.';

  @override
  String get achievementBothTitle => 'All-rounder';

  @override
  String get achievementBothBody => 'Analyze both squats and push-ups.';

  @override
  String get achievementStreakTitle => 'Weekly streak';

  @override
  String achievementStreakBody(int count) {
    return 'Analyze on 3 different days in a week ($count/3).';
  }

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsVoice => 'Sound';

  @override
  String get settingsVoiceTitle => 'Voice guidance';

  @override
  String get settingsVoiceBody =>
      'Reads the recording countdown and your result aloud.';

  @override
  String get settingsReminders => 'Notifications';

  @override
  String get settingsRemindersTitle => 'Workout reminder';

  @override
  String get settingsRemindersBody =>
      'Sends \"You have a workout today\" at 9:00 on workout days.';

  @override
  String get settingsRemindersWebBody =>
      'Notifications work in the Android and iOS app; browsers can\'t schedule them.';

  @override
  String get reminderChannelName => 'Workout reminders';

  @override
  String get reminderChannelDescription => 'Morning reminder on workout days';

  @override
  String get reminderTitle => 'You have a workout today 💪';

  @override
  String reminderBody(int number, String focus) {
    return 'Workout $number: $focus. Let\'s go!';
  }

  @override
  String get settingsAccount => 'Account';

  @override
  String get settingsSignOut => 'Sign out';

  @override
  String get settingsSignOutBody => 'You\'ll be signed out on this device.';

  @override
  String get settingsSignOutAll => 'Sign out of all devices';

  @override
  String get settingsSignOutAllBody =>
      'You\'ll be signed out on every device where your account is open.';

  @override
  String get settingsDeleteTitle => 'Delete account';

  @override
  String get settingsDeleteBody =>
      'Your account, all uploaded videos and analysis results will be permanently deleted. This can\'t be undone.';

  @override
  String get settingsDeleteAction => 'Delete permanently';

  @override
  String get settingsDeleted => 'Your account and all its data were deleted.';

  @override
  String get settingsDeletePasswordPrompt =>
      'Enter your password to confirm it\'s your account.';

  @override
  String settingsDeleteCodePrompt(String email) {
    return 'To confirm it\'s your account, we\'ll send a code to $email.';
  }

  @override
  String get settingsDeleteCodeSent =>
      'We sent the code to your e-mail. It\'s valid for 15 minutes.';

  @override
  String get settingsDeleteUseCode => 'Forgot your password? E-mail me a code';

  @override
  String get settingsDeleteUsePassword => 'Confirm with my password';

  @override
  String get settingsLegal => 'Legal';

  @override
  String settingsVersion(String version) {
    return 'AIT version $version';
  }

  @override
  String get legalKvkkTitle => 'KVKK Privacy Notice';

  @override
  String get legalConsentTitle => 'Explicit Consent Text';

  @override
  String legalLastUpdated(String date) {
    return 'Last updated: $date';
  }

  @override
  String homeGreetingMorning(String name) {
    return 'Good morning, $name';
  }

  @override
  String homeGreetingEvening(String name) {
    return 'Good evening, $name';
  }

  @override
  String homeSubtitle(String date) {
    return '$date · Let\'s take your form a step further today.';
  }

  @override
  String homeHeroStreak(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You\'ve done $count analyses this week. Keep it up!',
      one: 'You\'ve done 1 analysis this week. Keep it up!',
    );
    return '$_temp0';
  }

  @override
  String get menuTitle => 'Menu';

  @override
  String get menuOpen => 'Open menu';

  @override
  String get menuSubtitle => 'What would you like to do today?';

  @override
  String get menuProgressBody => 'Weight, measurements and BMI';

  @override
  String get menuHistoryBody => 'All your analyses';

  @override
  String get menuSettingsBody => 'Theme, language and account';

  @override
  String get progressMyDetails => 'My details';

  @override
  String get detailsTitle => 'Your details';

  @override
  String get detailsBody =>
      'Used only for your personal calculations and stored with your account on our servers in Turkey.';

  @override
  String get sexLabel => 'Sex';

  @override
  String get sexFemale => 'Female';

  @override
  String get sexMale => 'Male';

  @override
  String get birthYearLabel => 'Birth year';

  @override
  String get bmiPersonalizeTitle => 'Your personal assessment';

  @override
  String get bmiPersonalizeBody =>
      'Add your sex and birth year to get a body-fat estimate based on your sex.';

  @override
  String get bmiNeedHeight => 'Add your height to calculate your BMI.';

  @override
  String get bmiNeedWeight => 'Add your current weight to calculate your BMI.';

  @override
  String bmiBasedOn(String weight, String height) {
    return 'Calculated from your current weight ($weight kg) and height ($height cm).';
  }

  @override
  String get bmiBodyFat => 'Estimated body fat';

  @override
  String bmiBodyFatFor(String sex) {
    return 'for $sex';
  }

  @override
  String bmiHealthyRange(String min, String max) {
    return 'Healthy weight for your height: $min–$max kg';
  }

  @override
  String get bmiMethodNote =>
      'BMI uses the same formula for women and men. Body fat is estimated from sex and age (Deurenberg formula); it is not a measurement.';

  @override
  String get bmiAdultsOnly => 'The body-fat estimate applies to adults (18+).';

  @override
  String get bodyFatEssential => 'Essential fat';

  @override
  String get bodyFatAthletic => 'Athletic';

  @override
  String get bodyFatFitness => 'Fit';

  @override
  String get bodyFatAverage => 'Average';

  @override
  String get bodyFatHigh => 'High';

  @override
  String get detailsSaved => 'Your details were saved.';

  @override
  String get brandTagline => 'AI Training Intelligence';

  @override
  String homeDayStreak(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count-day streak',
      one: '1-day streak',
    );
    return '$_temp0';
  }

  @override
  String homeWeeklyGoal(int percent) {
    return 'Weekly goal: $percent%';
  }

  @override
  String get homeNewAnalysisShort =>
      'Record your movement and get instant form analysis.';

  @override
  String get homeMoreExercises => 'More';

  @override
  String get homePerformanceScore => 'Performance score';

  @override
  String get homeMetricValidReps => 'Valid reps';

  @override
  String get homeMetricCleanForm => 'Clean form';

  @override
  String get homeTrend => 'Performance trend';

  @override
  String get homeCoachTitle => 'AI coach note';

  @override
  String get homeCoachEmpty =>
      'Do your first analysis and your AI coach will comment on your form here.';

  @override
  String homeCoachFirst(String exercise) {
    return 'Your first $exercise analysis is ready. Do a few more and we will track your progress here.';
  }

  @override
  String homeCoachUp(String exercise, int diff) {
    return 'Your $exercise score is $diff points above your previous average.';
  }

  @override
  String homeCoachDown(String exercise, int diff) {
    return 'Your $exercise score is $diff points below your previous average.';
  }

  @override
  String homeCoachSame(String exercise) {
    return 'Your $exercise score matches your previous average.';
  }

  @override
  String homeCoachFocus(String fix) {
    return 'Focus: $fix';
  }

  @override
  String get homeCoachClean => 'No form issues in your last set, keep it up!';

  @override
  String get homeProgramAll => 'Open program';

  @override
  String homeExerciseCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count exercises',
      one: '1 exercise',
    );
    return '$_temp0';
  }

  @override
  String get homeWeekActivity => 'This week\'s activity';

  @override
  String homeWeekActivityCount(int count, int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count analyses',
      one: '1 analysis',
    );
    return '$_temp0 · $done/$total workouts';
  }

  @override
  String homeLatestTitle(String exercise) {
    return 'Latest analysis: $exercise';
  }

  @override
  String get navAnalyses => 'Analyses';

  @override
  String get homeTagline => 'Let\'s take your form one step further today.';

  @override
  String get homePerformanceInfo => 'Average score of your analyses';

  @override
  String get homeMetricTechnique => 'Technique';

  @override
  String get homeMetricStrength => 'Strength';

  @override
  String get homeMetricEndurance => 'Endurance';

  @override
  String homeWeekShort(int number) {
    return 'W$number';
  }

  @override
  String homeMinutes(int count) {
    return '~$count min';
  }

  @override
  String get homeLevelBeginner => 'Beginner';

  @override
  String get homeAchievementsTitle => 'Achievements';

  @override
  String get programComingSoonTitle => 'Coming soon';

  @override
  String get programComingSoonBody =>
      'This section will be available in a future version.';
}
