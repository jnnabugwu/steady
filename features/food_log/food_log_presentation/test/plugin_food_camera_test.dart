import 'dart:io';

import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/food_log_presentation.dart';

/// The camera's temporary picture, deleted after it's read (#230), on the
/// real file system.
void main() {
  late Directory dir;

  setUp(() => dir = Directory.systemTemp.createTempSync('food_camera_'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('a picture is deleted', () async {
    final file = File('${dir.path}/picture.jpg')..writeAsBytesSync([1, 2]);
    expect(await deleteTemporaryPicture(file.path), isA<Ok<Unit>>());
    expect(file.existsSync(), isFalse);
  });

  test('one already gone counts as deleted', () async {
    expect(
      await deleteTemporaryPicture('${dir.path}/missing.jpg'),
      isA<Ok<Unit>>(),
    );
  });

  test(
    'one that can’t be deleted is a camera failure, not a success',
    () async {
      // A directory where the picture should be: File.delete refuses it.
      final notAFile = Directory('${dir.path}/picture.jpg')..createSync();
      File('${notAFile.path}/inside').writeAsBytesSync([1]);
      final result = await deleteTemporaryPicture(notAFile.path);
      expect(
        result,
        isA<Err<Unit>>().having(
          (e) => e.failure,
          'failure',
          isA<FoodPhotoCameraFailure>(),
        ),
      );
    },
  );
}
