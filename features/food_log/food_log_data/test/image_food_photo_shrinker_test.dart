import 'dart:io';
import 'dart:typed_data';

import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_data/food_log_data.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:image/image.dart' as img;

/// The photo that leaves the phone (#230). The fixture was written by
/// Apple's ImageIO the way an iPhone writes a photo: 1600 × 1200 stored,
/// EXIF orientation 6 (shown turned a quarter clockwise), a make and model,
/// and GPS. A made-up picture at a made-up place.
void main() {
  final fixture = File('test/fixtures/meal_with_gps.jpg').readAsBytesSync();

  /// Every JPEG segment marker in [jpeg] before the image data (`FF xx`).
  List<int> markers(Uint8List jpeg) {
    final found = <int>[];
    var i = 2; // after SOI
    while (i + 3 < jpeg.length && jpeg[i] == 0xFF) {
      final marker = jpeg[i + 1];
      found.add(marker);
      if (marker == 0xDA) break; // start of scan
      final length = (jpeg[i + 2] << 8) | jpeg[i + 3];
      i += 2 + length;
    }
    return found;
  }

  bool hasText(Uint8List bytes, String text) {
    final needle = text.codeUnits;
    outer:
    for (var i = 0; i + needle.length <= bytes.length; i++) {
      for (var j = 0; j < needle.length; j++) {
        if (bytes[i + j] != needle[j]) continue outer;
      }
      return true;
    }
    return false;
  }

  test('the fixture has what an iPhone photo has: EXIF with GPS', () {
    expect(markers(fixture), contains(0xE1)); // APP1: EXIF
    expect(hasText(fixture, 'Exif'), isTrue);
    expect(hasText(fixture, 'Example Phone 1'), isTrue);
    expect(img.decodeJpg(fixture)!.exif.gpsIfd.isEmpty, isFalse);
  });

  test('shrunk: at most about 1.15 MP with its long side at most 1,568 px, '
      'upright, and a JPEG with no EXIF, location or camera details', () async {
    final result = await const ImageFoodPhotoShrinker().shrink(fixture);
    final jpeg = (result as Ok<Uint8List>).value;

    expect(jpeg.sublist(0, 3), [0xFF, 0xD8, 0xFF]);
    final shrunk = img.decodeJpg(jpeg)!;
    expect(shrunk.width * shrunk.height, lessThanOrEqualTo(foodPhotoMaxPixels));
    expect(
      [shrunk.width, shrunk.height].reduce((a, b) => a > b ? a : b),
      lessThanOrEqualTo(foodPhotoMaxLongSide),
    );
    // Orientation 6 is turned upright: portrait now.
    expect(shrunk.height, greaterThan(shrunk.width));
    // 1,200 × 1,600 upright, shrunk to about 1.15 MP: about 951 × 1,268.
    expect(shrunk.width, inInclusiveRange(949, 951));
    expect(shrunk.height, inInclusiveRange(1266, 1268));

    // No metadata segment at all, read from the bytes, not the decoder.
    expect(markers(jpeg), isNot(contains(0xE1))); // no APP1 (EXIF, XMP)
    expect(markers(jpeg), isNot(contains(0xE2))); // no APP2 (ICC)
    expect(hasText(jpeg, 'Exif'), isFalse);
    expect(hasText(jpeg, 'Example'), isFalse);
    expect(shrunk.exif.isEmpty, isTrue);
    expect(jpeg.length, lessThanOrEqualTo(foodEstimateMaxPhotoBytes));
    expect(
      validateFoodEstimateRequest(
        FoodEstimateRequest.photo(
          requestId: '00000000-0000-4000-8000-000000000001',
          jpeg: jpeg,
          locale: 'en-US',
        ),
      ),
      isNull,
    );
  });

  test('a small photo keeps its size, and still loses its metadata', () async {
    final small = img.Image(width: 400, height: 300);
    small.exif.gpsIfd.setGpsLocation(latitude: 10, longitude: 10);
    final jpeg = (await const ImageFoodPhotoShrinker().shrink(
      img.encodeJpg(small),
    ) as Ok<Uint8List>).value;
    final decoded = img.decodeJpg(jpeg)!;
    expect((decoded.width, decoded.height), (400, 300));
    expect(markers(jpeg), isNot(contains(0xE1)));
  });

  test('a PNG (a screenshot) comes out as a JPEG', () async {
    final png = img.encodePng(img.Image(width: 2000, height: 1000));
    final jpeg = (await const ImageFoodPhotoShrinker().shrink(
      png,
    ) as Ok<Uint8List>).value;
    expect(jpeg.sublist(0, 3), [0xFF, 0xD8, 0xFF]);
  });

  test('not a picture: FoodPhotoUnreadableFailure', () async {
    final result = await const ImageFoodPhotoShrinker().shrink(
      Uint8List.fromList('not a photo'.codeUnits),
    );
    expect(
      result,
      isA<Err<Uint8List>>().having(
        (e) => e.failure,
        'failure',
        isA<FoodPhotoUnreadableFailure>(),
      ),
    );
  });
}
