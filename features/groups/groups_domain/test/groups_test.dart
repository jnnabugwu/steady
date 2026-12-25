import 'package:flutter_test/flutter_test.dart';
import 'package:groups_domain/groups_domain.dart';

void main() {
  group('an invite code', () {
    test('is read in any case, with spaces and any kind of dash', () {
      for (final typed in [
        'K7QM4XRD',
        'k7qm-4xrd',
        ' K7QM 4XRD\n',
        'K7QM\u20134XRD', // en dash
        'K7QM\u20114X\u200BRD', // non-breaking hyphen, zero-width space
      ]) {
        expect(readGroupInviteCode(typed), 'K7QM4XRD', reason: typed);
      }
    });

    test("is null for text that can't be one", () {
      for (final typed in [
        '',
        'K7QM',
        'K7QM-4XRD-9',
        'K7QM_4XRD',
        'KÄQM4XRD',
      ]) {
        expect(readGroupInviteCode(typed), isNull, reason: typed);
      }
    });

    test('is shown in two halves', () {
      GroupInvite invite(String code) =>
          GroupInvite(groupId: 'g', code: code, expiresAt: DateTime.utc(2027));
      expect(invite('K7QM4XRD').displayCode, 'K7QM-4XRD');
      // A longer code from a newer server is shown as it came.
      expect(invite('K7QM4XRD99').displayCode, 'K7QM4XRD99');
    });
  });

  group('MyGroups', () {
    FriendGroup crew(String id) => FriendGroup(
      id: id,
      name: 'Crew',
      youRunIt: false,
      inactiveMonths: 2,
      members: const [
        GroupMember(id: 'sam', name: 'Sam', runsGroup: true),
        GroupMember(id: 'me', name: 'Maya', runsGroup: false),
      ],
    );

    test("the limit is the server's: none said is never at it", () {
      expect(const MyGroups().atLimit, isFalse);
      expect(MyGroups(groups: [crew('a')]).atLimit, isFalse);
      expect(MyGroups(groups: [crew('a')], groupLimit: 2).atLimit, isFalse);
      expect(MyGroups(groups: [crew('a')], groupLimit: 1).atLimit, isTrue);
    });

    test('knows their own name, and a group by its ID', () {
      final mine = MyGroups(groups: [crew('a')], memberId: 'me');
      expect(mine.myName, 'Maya');
      expect(mine.byId('a'), crew('a'));
      expect(mine.byId('b'), isNull);
      expect(const MyGroups(memberId: 'me').myName, isNull);
    });
  });
}
