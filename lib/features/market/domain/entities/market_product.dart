enum MarketCategory { seeds, fertilizers, tools }

enum MarketProductKind {
  premiumWheatSeeds,
  organicFertilizer,
  gardenSprayer,
  tomatoSeeds,
}

/// `kg` and `litre` exist only in the backend catalogue; the bundled reference
/// products never use them.
enum MarketUnit { bag, pack, piece, kg, litre }

enum MarketProductProvenance { liveInventory, bundledCatalog, unknown }

class MarketProduct {
  const MarketProduct({
    required this.id,
    required this.category,
    required this.price,
    required this.unit,
    required this.stockQuantity,
    required this.vendor,
    this.kind,
    this.name = '',
    this.description = '',
    this.provenance = MarketProductProvenance.unknown,
  });

  final String id;

  /// Set only for the bundled reference catalogue, whose four products have
  /// translated names in the ARB files. Backend products are null here and
  /// carry server-resolved `name`/`description` instead.
  final MarketProductKind? kind;

  /// Seller-authored text, already resolved to one language by the backend.
  /// Empty for bundled products — see `MarketProductText.resolvedName`.
  final String name;
  final String description;

  final MarketCategory category;
  final int price;
  final MarketUnit unit;
  final int stockQuantity;
  final String vendor;
  final MarketProductProvenance provenance;

  bool get isAvailable => stockQuantity > 0;
  bool get hasVerifiedLiveInventory =>
      provenance == MarketProductProvenance.liveInventory;
}
