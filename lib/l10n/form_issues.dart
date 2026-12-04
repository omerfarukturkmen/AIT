import 'app_localizations.dart';

/// A detected form issue and how to correct it, in the user's language.
class FormIssue {
  final String title;
  final String fix;

  const FormIssue(this.title, this.fix);
}

/// Codes that name the same problem. The analyzer reports a shallow squat
/// under three codes; without merging, one shallow rep showed as three cards.
const Map<String, String> _issueAliases = {
  'squat_depth_reach': 'insufficient_depth',
  'knee_angle_insufficient': 'insufficient_depth',
  'excessive_forward_lean': 'torso_lean',
  'hips_not_aligned': 'hips_sagging',
  'back_bending': 'back_bent',
  'shoulder_position': 'shoulder_alignment_issue',
};

/// The code used for display and counting when several codes mean the same.
String canonicalIssueCode(String code) => _issueAliases[code] ?? code;

/// Maps analyzer codes (every analyzed exercise) to localized text. Several codes
/// are aliases produced by different analyzer versions.
FormIssue formIssue(AppLocalizations l10n, String code) {
  return switch (code) {
    'insufficient_depth' || 'squat_depth_reach' || 'knee_angle_insufficient' =>
      FormIssue(l10n.issueInsufficientDepth, l10n.issueInsufficientDepthFix),
    'too_deep_or_unstable' => FormIssue(
      l10n.issueTooDeep,
      l10n.issueTooDeepFix,
    ),
    'too_fast' => FormIssue(l10n.issueTooFast, l10n.issueTooFastFix),
    'incomplete_rep' => FormIssue(
      l10n.issueIncompleteRep,
      l10n.issueIncompleteRepFix,
    ),
    'no_completed_reps' => FormIssue(l10n.issueNoReps, l10n.issueNoRepsFix),
    'torso_lean' || 'excessive_forward_lean' || 'lunge_torso_lean' => FormIssue(
      l10n.issueTorsoLean,
      l10n.issueTorsoLeanFix,
    ),
    'knee_valgus' || 'lunge_knee_valgus' => FormIssue(
      l10n.issueKneeValgus,
      l10n.issueKneeValgusFix,
    ),
    'knee_lateral_shift' => FormIssue(
      l10n.issueKneeShift,
      l10n.issueKneeShiftFix,
    ),
    'hip_flexion_mismatch' => FormIssue(
      l10n.issueHipHinge,
      l10n.issueHipHingeFix,
    ),
    'heel_rise' => FormIssue(l10n.issueHeelRise, l10n.issueHeelRiseFix),
    'hips_sagging' || 'hips_not_aligned' || 'plank_hips_sagging' => FormIssue(
      l10n.issueHipsSagging,
      l10n.issueHipsSaggingFix,
    ),
    'hips_too_high' || 'plank_hips_too_high' => FormIssue(
      l10n.issueHipsTooHigh,
      l10n.issueHipsTooHighFix,
    ),
    'back_bent' ||
    'back_bending' => FormIssue(l10n.issueBackBent, l10n.issueBackBentFix),
    'not_low_enough' => FormIssue(
      l10n.issueNotLowEnough,
      l10n.issueNotLowEnoughFix,
    ),
    'incomplete_up' => FormIssue(
      l10n.issueIncompleteUp,
      l10n.issueIncompleteUpFix,
    ),
    'elbows_flared' => FormIssue(
      l10n.issueElbowsFlared,
      l10n.issueElbowsFlaredFix,
    ),
    'shoulder_alignment_issue' || 'shoulder_position' => FormIssue(
      l10n.issueShoulders,
      l10n.issueShouldersFix,
    ),
    'curl_partial_range' => FormIssue(
      l10n.issueCurlPartialRange,
      l10n.issueCurlPartialRangeFix,
    ),
    'curl_too_fast' => FormIssue(
      l10n.issueCurlTooFast,
      l10n.issueCurlTooFastFix,
    ),
    'curl_body_swing' => FormIssue(
      l10n.issueCurlBodySwing,
      l10n.issueCurlBodySwingFix,
    ),
    'curl_elbow_drift' => FormIssue(
      l10n.issueCurlElbowDrift,
      l10n.issueCurlElbowDriftFix,
    ),
    'lunge_shallow' => FormIssue(
      l10n.issueLungeShallow,
      l10n.issueLungeShallowFix,
    ),
    'lunge_knee_past_toes' => FormIssue(
      l10n.issueLungeKneePastToes,
      l10n.issueLungeKneePastToesFix,
    ),
    'plank_head_dropped' => FormIssue(
      l10n.issuePlankHeadDropped,
      l10n.issuePlankHeadDroppedFix,
    ),
    _ => FormIssue(l10n.issueGeneric, l10n.issueGenericFix),
  };
}
