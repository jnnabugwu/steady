import 'package:announcements_domain/announcements_domain.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const a = Announcement(id: 'a', title: 'A', body: 'a', actionLabel: 'Go');
  const b = Announcement(id: 'b', title: 'B', body: 'b', actionLabel: 'Go');

  test('the first one not seen, in the given order', () {
    expect(nextAnnouncement([a, b], {}), a);
    expect(nextAnnouncement([a, b], {'a'}), b);
  });

  test('none once all are seen, or when there are none', () {
    expect(nextAnnouncement([a, b], {'a', 'b'}), isNull);
    expect(nextAnnouncement([], {}), isNull);
  });

  test('ids seen that are no longer offered change nothing', () {
    expect(nextAnnouncement([b], {'a', 'old'}), b);
  });
}
