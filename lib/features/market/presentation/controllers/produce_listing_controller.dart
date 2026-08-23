import 'package:flutter/foundation.dart';
import 'package:krishi_sech/features/market/domain/entities/produce_listing.dart';
import 'package:krishi_sech/features/market/domain/repositories/produce_listing_repository.dart';

class ProduceListingController extends ChangeNotifier {
  ProduceListingController(this.repository);

  final ProduceListingRepository repository;
  List<ProduceListing> listings = const [];
  bool isLoading = false;
  Object? error;

  Future<void> load() => _run(() async {
    listings = await repository.getListings();
  });

  Future<bool> add(ProduceListing listing) async {
    var saved = false;
    await _run(() async {
      await repository.addListing(listing);
      listings = await repository.getListings();
      saved = true;
    });
    return saved;
  }

  Future<bool> update(ProduceListing listing) async {
    var saved = false;
    await _run(() async {
      await repository.updateListing(listing);
      listings = await repository.getListings();
      saved = true;
    });
    return saved;
  }

  Future<bool> delete(String id) async {
    var deleted = false;
    await _run(() async {
      await repository.deleteListing(id);
      listings = await repository.getListings();
      deleted = true;
    });
    return deleted;
  }

  Future<void> _run(Future<void> Function() action) async {
    if (isLoading) return;
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      await action();
    } catch (value) {
      error = value;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
