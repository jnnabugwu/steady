import 'package:flutter_test/flutter_test.dart';
import 'package:groups_domain/groups_domain.dart';

/// Pins the facts the consent has to state (#409,
/// `docs/PRIVACY.md`, "Groups"), so a wording edit can't drop one.
void main() {
  final everything = [
    ...GroupsConsent.shared,
    ...GroupsConsent.neverShared,
    ...GroupsConsent.kept,
    GroupsConsent.waves,
  ].join('\n');

  test('says who can see it, how long it lasts and how to delete it', () {
    expect(everything, contains('server, where the developer can see it'));
    expect(everything, contains('Stones and waves are deleted after 8 weeks'));
    expect(everything, contains('6 months'));
    expect(everything, contains('delete it all in Settings → Groups'));
  });

  test('says wave notifications are on, and where to turn them off', () {
    expect(GroupsConsent.waves, contains("They're on unless you turn them "));
    expect(GroupsConsent.waves, contains('Settings → Groups'));
    expect(GroupsConsent.waves, contains('Apple'));
    expect(GroupsConsent.waves, contains('time zone'));
  });

  test('says a wave can carry a line or sticker, who sees it, and that the '
      'server keeps it', () {
    final shared = GroupsConsent.shared.join('\n');
    expect(
      shared,
      contains('Only to the friend you wave at: your wave, and its line or'),
    );
    expect(GroupsConsent.keeps, contains('the line or sticker sent with each'));
    expect(GroupsConsent.waves, contains('shows their line'));
  });

  test('says what never goes to a group, a skipped day included', () {
    final never = GroupsConsent.neverShared.join('\n').toLowerCase();
    for (final kind in [
      'calories',
      'food',
      'steps',
      'weight',
      'workouts',
      'cravings',
      'charles',
      'promise',
      'skipped a day',
    ]) {
      expect(never, contains(kind));
    }
  });

  test('never says "admin", "missed" or "streak"', () {
    expect(
      everything.toLowerCase(),
      isNot(matches(RegExp('admin|missed|streak'))),
    );
  });
}
