/// The staples the app can label in-language and illustrate. AGMARKNET
/// publishes several hundred commodity names in English only, so this covers
/// the handful farmers filter by most; anything else is carried as the
/// published `commodity` string with no `crop`.
enum MandiCrop { paddy, wheat, maize, mustard, tomato, potato, onion }

/// `unknown` means no comparison was possible — a first sighting of a series,
/// or a direction a future backend added. It is deliberately distinct from
/// `stable`, which is a real "price did not move" answer.
enum PriceTrend { up, down, stable, unknown }

enum MandiPriceProvenance { live, cached, bundledReference, unknown }

/// One board of quotes as the backend returns them.
///
/// `isLive` false means AGMARKNET is unreachable and these rows are
/// admin-entered only: real prices, but an incomplete picture the UI must
/// label as such. It is not the same as an empty list, which is a legitimate
/// answer for a district with no arrivals.
class MandiPriceBoard {
  const MandiPriceBoard({required this.prices, required this.isLive});

  final List<MandiPrice> prices;
  final bool isLive;

  bool get isEmpty => prices.isEmpty;
}

class MandiPrice {
  const MandiPrice({
    required this.id,
    required this.commodity,
    required this.state,
    required this.district,
    required this.marketName,
    required this.minPrice,
    required this.maxPrice,
    required this.modalPrice,
    required this.unit,
    required this.arrivalDate,
    required this.trend,
    this.variety,
    this.grade,
    this.previousModalPrice,
    this.provenance = MandiPriceProvenance.unknown,
  });

  final String id;

  /// As published upstream, in English. The source of truth for what produce
  /// this quote is for — `crop` is only a best-effort classification of it.
  final String commodity;
  final String? variety;
  final String? grade;

  final String state;
  final String district;
  final String marketName;

  /// Whole rupees per [unit], which the backend always reports as `quintal`.
  final int minPrice;
  final int maxPrice;
  final int modalPrice;
  final String unit;

  /// The day the produce arrived at the mandi, normalised upstream to a
  /// calendar date. Render it as a date, not a timestamp.
  final DateTime arrivalDate;

  final PriceTrend trend;

  /// The previous point on this series, when one exists. Null on a first
  /// sighting, which is also when [trend] is `unknown`.
  final int? previousModalPrice;

  final MandiPriceProvenance provenance;

  /// Best-effort classification of [commodity] into a staple the app can
  /// translate and illustrate. Null for anything outside that shortlist, which
  /// is the common case for the full AGMARKNET feed.
  MandiCrop? get crop => cropForCommodity(commodity);

  /// The view labels this as "last updated"; for a mandi quote the arrival day
  /// is the only date that means anything to a farmer.
  DateTime get updatedAt => arrivalDate;

  static MandiCrop? cropForCommodity(String commodity) =>
      switch (commodity.trim().toLowerCase()) {
        'paddy' ||
        'paddy(dhan)(common)' ||
        'paddy(dhan)(basmati)' ||
        'rice' => MandiCrop.paddy,
        'wheat' => MandiCrop.wheat,
        'maize' => MandiCrop.maize,
        'mustard' || 'mustard seed' || 'rape seed' => MandiCrop.mustard,
        'tomato' => MandiCrop.tomato,
        'potato' => MandiCrop.potato,
        'onion' => MandiCrop.onion,
        _ => null,
      };
}
