/// The one password rule for every place a caregiver sets a password:
/// creating an account and changing the password. Firebase's own minimum is
/// just 6 characters with no complexity requirement, which is too weak on
/// its own for a health-monitoring app, so this runs client-side first.
const passwordRuleHint = 'At least 8 characters, with a letter and a number';

/// What's wrong with [password] as a new password, or null if it's fine.
String? passwordProblem(String password) {
  if (password.length < 8) return 'Password must be at least 8 characters';
  if (!RegExp(r'[A-Za-z]').hasMatch(password)) return 'Password must include at least one letter';
  if (!RegExp(r'[0-9]').hasMatch(password)) return 'Password must include at least one number';
  return null;
}
