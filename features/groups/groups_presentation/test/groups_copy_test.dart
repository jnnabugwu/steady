import 'package:flutter_test/flutter_test.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/groups_presentation.dart';

void main() {
  test("the limit is worded from the server's number", () {
    expect(GroupsCopy.limitTitle(1), "You're in one group");
    expect(GroupsCopy.limitTitle(3), "You're in three groups");
    expect(GroupsCopy.limitTitle(10), "You're in ten groups");
    expect(GroupsCopy.limitTitle(12), "You're in 12 groups");
    expect(
      GroupsCopy.limitTitle(null),
      "You're in as many groups as you can be",
    );
  });

  test('how long a code still works', () {
    final now = DateTime.utc(2026, 12, 24, 12);
    String after(Duration left) => GroupsCopy.worksFor(now.add(left), now);
    expect(after(const Duration(days: 7)), startsWith('Works for 7 days'));
    // The moment after it's made.
    expect(
      after(const Duration(days: 6, hours: 23, minutes: 59)),
      startsWith('Works for 7 days'),
    );
    expect(after(const Duration(days: 1, hours: 5)), contains('2 days'));
    expect(after(const Duration(hours: 24)), contains('less than a day'));
    expect(after(Duration.zero), contains('less than a day'));
  });

  test('how long to wait after too many tries', () {
    String wait(Duration? after) =>
        GroupsCopy.problem(GroupsRateLimitedFailure(retryAfter: after));
    expect(wait(null), "That's a lot of tries. Try again later.");
    expect(wait(const Duration(seconds: 20)), endsWith('in a minute.'));
    expect(wait(const Duration(seconds: 90)), endsWith('in 2 minutes.'));
    expect(wait(const Duration(minutes: 60)), endsWith('in an hour.'));
    expect(wait(const Duration(hours: 20)), endsWith('in 20 hours.'));
  });

  test("anything that isn't a Groups failure is still one plain line", () {
    expect(
      GroupsCopy.problem(StateError('x')),
      'Something went wrong. Try again.',
    );
  });

  test('managing: never "admin", a score, or whose fault it is', () {
    const alone = FriendGroup(
      id: 'g',
      name: 'Crew',
      youRunIt: true,
      inactiveMonths: 2,
      members: [GroupMember(id: 'me', name: 'Maya', runsGroup: true)],
    );
    final copy = [
      ...GroupsManageCopy.generalRules(alone),
      ...GroupsManageCopy.runningRules,
      GroupsManageCopy.leaveBody(alone, me: 'me', isLast: true),
      GroupsManageCopy.leftForBeingAway(1),
      GroupsManageCopy.awayConfirm(1),
      GroupsManageCopy.awayConfirm(3),
      GroupsManageCopy.nameReset,
      GroupsManageCopy.groupNameReset,
      GroupsManageCopy.tookOver,
      GroupsManageCopy.removeBody,
      GroupsManageCopy.deleteBody,
      GroupsManageCopy.awayHint,
      for (final reason in GroupReportReason.values)
        GroupsManageCopy.reason(reason),
    ].join('\n').toLowerCase();
    for (final word in ['admin', 'missed', 'streak', 'logged', 'inactive']) {
      expect(copy, isNot(contains(word)), reason: word);
    }
  });
}
