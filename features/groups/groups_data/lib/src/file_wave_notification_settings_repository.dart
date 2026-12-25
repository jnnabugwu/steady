import 'dart:convert';
import 'dart:io';

import 'package:failures/failures.dart';
import 'package:groups_domain/groups_domain.dart';

/// A [WaveNotificationSettingsRepository] in one small JSON file on this
/// iPhone, `wave_notifications.json`:
/// `{"version": 1, "on": bool, "sentToken"?: string}`.
///
/// **Device-only, by design** (CLAUDE.md §7): next to `groups_consent.json`,
/// never SwiftData or CloudKit, in the person's own iOS device backup.
///
/// - **Lazy and serialized**: the file is located on first use, and
///   operations run one at a time in call order, so two changes can't undo
///   each other.
/// - **Missing is the defaults; contents that can't be read as the above are
///   off.** A file-system error is a [GroupsStorageFailure].
/// - **Atomic writes**: `<file>.tmp`, then a rename.
///
/// Nothing here puts the token in a failure.
class FileWaveNotificationSettingsRepository
    implements WaveNotificationSettingsRepository {
  /// Creates a store whose file is found by [locate] on first use.
  FileWaveNotificationSettingsRepository.locatedBy(
    Future<File> Function() locate,
  ) : _locate = locate;

  final Future<File> Function() _locate;
  File? _file;
  Future<void> _queue = Future<void>.value();

  @override
  ResultFuture<WaveNotificationSettings> read() => _run(_read);

  @override
  ResultFuture<WaveNotificationSettings> setOn({required bool on}) => _change(
    (kept) => WaveNotificationSettings(on: on, sentToken: kept.sentToken),
  );

  @override
  ResultFuture<WaveNotificationSettings> setSentToken(String? token) => _change(
    (kept) => WaveNotificationSettings(on: kept.on, sentToken: token),
  );

  ResultFuture<WaveNotificationSettings> _change(
    WaveNotificationSettings Function(WaveNotificationSettings kept) change,
  ) => _run((file) async {
    final kept = await _read(file);
    final next = change(kept);
    if (next == kept && file.existsSync()) return next;
    await file.parent.create(recursive: true);
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(
      jsonEncode({'version': 1, 'on': next.on, 'sentToken': ?next.sentToken}),
      flush: true,
    );
    await tmp.rename(file.path);
    return next;
  });

  static Future<WaveNotificationSettings> _read(File file) async {
    final List<int> contents;
    try {
      contents = await file.readAsBytes();
    } on PathNotFoundException {
      return const WaveNotificationSettings();
    }
    try {
      if (jsonDecode(utf8.decode(contents))
          case {'version': 1, 'on': final bool on} &&
              final Map<String, Object?> json) {
        return WaveNotificationSettings(
          on: on,
          sentToken: switch (json['sentToken']) {
            final String token when token.isNotEmpty => token,
            _ => null,
          },
        );
      }
    } on FormatException {
      // Below.
    }
    return const WaveNotificationSettings(on: false);
  }

  Future<Result<WaveNotificationSettings>> _run(
    Future<WaveNotificationSettings> Function(File file) op,
  ) {
    final next = _queue.then<Result<WaveNotificationSettings>>((_) async {
      try {
        return Ok(await op(_file ??= await _locate()));
      } on Object catch (error) {
        return Err(
          GroupsStorageFailure(
            "Couldn't read or save that on this iPhone. Try again.",
            cause: error,
          ),
        );
      }
    });
    _queue = next.then<void>((_) {}, onError: (Object _) {});
    return next;
  }
}
