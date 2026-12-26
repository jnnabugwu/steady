import 'package:groups_domain/groups_domain.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'your_stickers.g.dart';

/// The stickers this person has unlocked, newest first: "Yours" in the wave
/// sheet. None until unlocking is built (#474).
///
/// `keepAlive`: one answer for the whole app.
@Riverpod(keepAlive: true)
List<WaveSticker> yourStickers(Ref ref) => const [];
