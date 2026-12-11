import 'package:failures/failures.dart';
import 'package:food_log_domain/src/food_camera.dart';
import 'package:food_log_domain/src/food_product.dart';

/// Scans a product's barcode with the iPhone's camera (#238). The camera's
/// picture never leaves the phone; only the barcode's digits come back.
abstract interface class BarcodeScanner {
  /// Opens the scanner and answers the first EAN-13, UPC-A or UPC-E code it
  /// reads, already checked and normalized ([normalizeBarcode]). `Ok(null)`
  /// when the person closed it without scanning one. Fails with a
  /// [FoodCameraFailure].
  ResultFuture<String?> scanBarcode();
}

/// Looks a barcode up in Open Food Facts (#238): straight from the iPhone,
/// with the barcode's number plus the request's usual metadata (a
/// User-Agent naming Steady, and the IP address any server sees), and no
/// account or identifier.
abstract interface class ProductLookup {
  /// The product with [barcode], or `Ok(null)` when Open Food Facts doesn't
  /// have it. Fails with a [ProductLookupFailure].
  ResultFuture<FoodProduct?> lookUp(String barcode);
}

/// Why a barcode couldn't be looked up. Mapped from transport and HTTP
/// errors at the `food_log_data` boundary (CLAUDE.md §9).
sealed class ProductLookupFailure extends Failure {
  /// Creates the failure with a plain-English [message].
  const ProductLookupFailure(super.message, {super.cause});
}

/// No connection: the lookup never reached Open Food Facts.
final class ProductLookupOfflineFailure extends ProductLookupFailure {
  /// Creates the failure; [message] defaults to plain-English copy.
  const ProductLookupOfflineFailure({
    String message = "Couldn't reach Open Food Facts.",
    super.cause,
  }) : super(message);
}

/// Open Food Facts didn't answer in time.
final class ProductLookupTimeoutFailure extends ProductLookupFailure {
  /// Creates the failure; [message] defaults to plain-English copy.
  const ProductLookupTimeoutFailure({
    String message = "Open Food Facts didn't answer in time.",
    super.cause,
  }) : super(message);
}

/// Open Food Facts answered with an error (busy, rate-limited, or a reply
/// Steady couldn't read). Trying again later may work.
final class ProductLookupServerFailure extends ProductLookupFailure {
  /// Creates the failure; [message] defaults to plain-English copy.
  const ProductLookupServerFailure({
    String message = 'Open Food Facts had a problem.',
    this.statusCode,
    super.cause,
  }) : super(message);

  /// The HTTP status, or `null` when the reply couldn't be read.
  final int? statusCode;

  @override
  List<Object?> get props => [message, statusCode];
}
