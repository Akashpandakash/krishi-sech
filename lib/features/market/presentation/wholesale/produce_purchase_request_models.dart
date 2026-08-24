import 'package:krishi_sech/features/market/domain/entities/produce_listing.dart';

enum ProduceFulfillmentPreference { pickup, requestDelivery }

class ProducePurchaseRequestArguments {
  const ProducePurchaseRequestArguments({
    required this.listing,
    required this.requestedQuantity,
  });

  final ProduceListing listing;
  final double requestedQuantity;
}

class ProduceBuyerDetails {
  const ProduceBuyerDetails({
    required this.buyerName,
    required this.contactPerson,
    required this.mobileNumber,
    required this.locality,
    required this.district,
    required this.state,
    required this.pinCode,
    required this.fulfillmentPreference,
    this.businessName,
    this.message,
  });

  final String buyerName;
  final String contactPerson;
  final String mobileNumber;
  final String? businessName;
  final String locality;
  final String district;
  final String state;
  final String pinCode;
  final ProduceFulfillmentPreference fulfillmentPreference;
  final String? message;

  ProduceBuyerDetails copyWith({
    ProduceFulfillmentPreference? fulfillmentPreference,
  }) => ProduceBuyerDetails(
    buyerName: buyerName,
    contactPerson: contactPerson,
    mobileNumber: mobileNumber,
    businessName: businessName,
    locality: locality,
    district: district,
    state: state,
    pinCode: pinCode,
    fulfillmentPreference: fulfillmentPreference ?? this.fulfillmentPreference,
    message: message,
  );
}

class ProduceReviewRequestArguments {
  const ProduceReviewRequestArguments({
    required this.listing,
    required this.requestedQuantity,
    required this.buyerDetails,
  });

  final ProduceListing listing;
  final double requestedQuantity;
  final ProduceBuyerDetails buyerDetails;

  double get estimatedValue => listing.askingPrice * requestedQuantity;

  ProduceReviewRequestArguments copyWith({
    double? requestedQuantity,
    ProduceBuyerDetails? buyerDetails,
  }) => ProduceReviewRequestArguments(
    listing: listing,
    requestedQuantity: requestedQuantity ?? this.requestedQuantity,
    buyerDetails: buyerDetails ?? this.buyerDetails,
  );
}
