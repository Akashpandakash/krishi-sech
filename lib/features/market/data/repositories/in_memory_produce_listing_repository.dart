import 'package:krishi_sech/features/market/domain/entities/produce_listing.dart';
import 'package:krishi_sech/features/market/domain/repositories/produce_listing_repository.dart';

class InMemoryProduceListingRepository implements ProduceListingRepository {
  InMemoryProduceListingRepository({
    Iterable<ProduceListing> initialListings = const [],
  }) : _listings = List.of(initialListings);

  final List<ProduceListing> _listings;

  @override
  Future<List<ProduceListing>> getListings() async =>
      List.unmodifiable(_listings);

  @override
  Future<ProduceListing> addListing(ProduceListing listing) async {
    _listings.add(listing);
    return listing;
  }

  @override
  Future<ProduceListing> updateListing(ProduceListing listing) async {
    final index = _listings.indexWhere((item) => item.id == listing.id);
    if (index < 0) throw StateError('Listing not found');
    _listings[index] = listing;
    return listing;
  }

  @override
  Future<void> deleteListing(String id) async {
    _listings.removeWhere((listing) => listing.id == id);
  }
}
