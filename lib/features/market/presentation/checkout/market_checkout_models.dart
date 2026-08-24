import 'package:krishi_sech/features/market/domain/entities/market_product.dart';

enum MarketFulfillmentMethod { delivery, pickup }

class MarketCheckoutArguments {
  const MarketCheckoutArguments({
    required this.product,
    required this.quantity,
  });

  final MarketProduct product;
  final int quantity;
}

class MarketDeliveryDetails {
  const MarketDeliveryDetails({
    required this.fullName,
    required this.phoneNumber,
    required this.address,
    required this.locality,
    required this.district,
    required this.state,
    required this.pinCode,
  });

  final String fullName;
  final String phoneNumber;
  final String address;
  final String locality;
  final String district;
  final String state;
  final String pinCode;
}

class MarketReviewOrderArguments {
  const MarketReviewOrderArguments({
    required this.product,
    required this.quantity,
    required this.deliveryDetails,
    required this.fulfillmentMethod,
  });

  final MarketProduct product;
  final int quantity;
  final MarketDeliveryDetails deliveryDetails;
  final MarketFulfillmentMethod fulfillmentMethod;

  int get subtotal => product.price * quantity;

  MarketReviewOrderArguments copyWith({int? quantity}) =>
      MarketReviewOrderArguments(
        product: product,
        quantity: quantity ?? this.quantity,
        deliveryDetails: deliveryDetails,
        fulfillmentMethod: fulfillmentMethod,
      );
}
