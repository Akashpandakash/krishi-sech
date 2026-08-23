import 'package:krishi_sech/features/market/domain/entities/produce_listing.dart';

abstract interface class ProduceListingRepository {
  Future<List<ProduceListing>> getListings();

  Future<ProduceListing> addListing(ProduceListing listing);

  Future<ProduceListing> updateListing(ProduceListing listing);

  Future<void> deleteListing(String id);
}
