import 'package:flutter_test/flutter_test.dart';
import 'package:mediwrist/password_rule.dart';

/// Creating an account and changing the password share this one rule, so a
/// password refused at sign-up can't be set later through Profile.
void main() {
  test('a good password passes', () {
    expect(passwordProblem('aminah2026'), isNull);
    expect(passwordProblem('12345abc'), isNull);
  });

  test('a 6-character password is refused, as it is at sign-up', () {
    expect(passwordProblem('abc123'), 'Password must be at least 8 characters');
  });

  test('it needs a letter and a number', () {
    expect(passwordProblem('12345678'), 'Password must include at least one letter');
    expect(passwordProblem('abcdefgh'), 'Password must include at least one number');
  });

  test('the hint states the same rule the check enforces', () {
    expect(passwordRuleHint, contains('8 characters'));
    expect(passwordRuleHint, contains('letter'));
    expect(passwordRuleHint, contains('number'));
  });
}
