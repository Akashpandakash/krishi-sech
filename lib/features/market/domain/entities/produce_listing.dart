import 'package:krishi_sech/features/my_crop/domain/entities/crop.dart';

enum ProduceQuantityUnit { kg, quintal, ton }

enum ProduceAvailability { availableNow, availableFrom }

enum ProduceListingStatus { underReview, live, sold }

class ProduceListing {
  const ProduceListing({
    required this.id,
    required this.crop,
    required this.quantity,
    required this.quantityUnit,
    required this.askingPrice,
    required this.priceUnit,
    required this.availability,
    required this.location,
    required this.status,
    required this.createdAt,
    this.availableFrom,
    this.quality,
    this.notes,
    this.imagePath,
  });

  final String id;
  final CropKind crop;
  final double quantity;
  final ProduceQuantityUnit quantityUnit;
  final double askingPrice;
  final ProduceQuantityUnit priceUnit;
  final ProduceAvailability availability;
  final DateTime? availableFrom;
  final String location;
  final String? quality;
  final String? notes;
  final String? imagePath;
  final ProduceListingStatus status;
  final DateTime createdAt;
}
