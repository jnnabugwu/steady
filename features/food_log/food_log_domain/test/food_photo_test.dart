import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_domain/food_log_domain.dart';

void main() {
  group('foodPhotoSize', () {
    test('a 4:3 photo from the camera: 1,268 × 951 at most, about 1.15 MP',
        () {
      final size = foodPhotoSize(4032, 3024);
      expect(size.width * size.height, lessThanOrEqualTo(foodPhotoMaxPixels));
      expect(size.width, inInclusiveRange(1266, 1268));
      expect(size.height, inInclusiveRange(949, 951));
    });

    test('a long panorama is held to 1,568 px on its long side', () {
      final size = foodPhotoSize(8000, 1000);
      expect(size.width, foodPhotoMaxLongSide);
      expect(size.height, 196);
    });

    test('portrait keeps its shape', () {
      final size = foodPhotoSize(3024, 4032);
      expect(size.height, greaterThan(size.width));
      expect(size.width * size.height, lessThanOrEqualTo(foodPhotoMaxPixels));
    });

    test('a small photo is never enlarged', () {
      expect(foodPhotoSize(640, 480), (width: 640, height: 480));
    });
  });
}
