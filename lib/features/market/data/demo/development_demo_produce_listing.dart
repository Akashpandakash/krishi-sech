import 'package:krishi_sech/features/login/domain/entities/auth_session.dart';
import 'package:krishi_sech/features/login/domain/services/demo_session_policy.dart';
import 'package:krishi_sech/features/market/domain/entities/produce_listing.dart';
import 'package:krishi_sech/features/my_crop/domain/entities/crop.dart';

final developmentDemoProduceListing = ProduceListing(
  id: 'development-demo-live-mustard',
  crop: CropKind.mustard,
  quantity: 18,
  quantityUnit: ProduceQuantityUnit.quintal,
  askingPrice: 6450,
  priceUnit: ProduceQuantityUnit.quintal,
  availability: ProduceAvailability.availableNow,
  location: 'Hooghly, West Bengal',
  quality: 'Cleaned and graded',
  notes: 'Available for wholesale pickup.',
  status: ProduceListingStatus.live,
  createdAt: DateTime(2026, 8, 22),
);

bool shouldExposeDevelopmentDemoProduce({
  required bool developmentDemoEnabled,
  required AuthUser? user,
}) =>
    developmentDemoEnabled &&
    DemoSessionPolicy.matches(user, demoModeEnabled: true);
