import 'package:flutter/material.dart';
import 'package:krishi_sech/features/market/domain/entities/market_product.dart';
import 'package:krishi_sech/features/my_crop/domain/entities/crop.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_asset.dart';
import 'package:krishi_sech/l10n/l10n.dart';

/// Backend products carry seller-authored text the backend has already
/// resolved to one language, so it is shown verbatim — it is free text with no
/// ARB key. The four bundled reference products carry a `kind` instead and read
/// their text from the catalogue.
extension MarketProductText on MarketProduct {
  String resolvedName(BuildContext context) {
    if (name.trim().isNotEmpty) return name.trim();
    return switch (kind) {
      MarketProductKind.premiumWheatSeeds => context.l10n.premiumWheatSeeds,
      MarketProductKind.organicFertilizer => context.l10n.organicFertilizer,
      MarketProductKind.gardenSprayer => context.l10n.gardenSprayer,
      MarketProductKind.tomatoSeeds => context.l10n.tomatoSeeds,
      null => '',
    };
  }

  String resolvedDescription(BuildContext context) {
    if (description.trim().isNotEmpty) return description.trim();
    return switch (kind) {
      MarketProductKind.premiumWheatSeeds =>
        context.l10n.premiumWheatSeedsDescription,
      MarketProductKind.organicFertilizer =>
        context.l10n.organicFertilizerDescription,
      MarketProductKind.gardenSprayer => context.l10n.gardenSprayerDescription,
      MarketProductKind.tomatoSeeds => context.l10n.tomatoSeedsDescription,
      null => '',
    };
  }

  String categoryName(BuildContext context) => switch (category) {
    MarketCategory.seeds => context.l10n.seeds,
    MarketCategory.fertilizers => context.l10n.fertilizers,
    MarketCategory.tools => context.l10n.tools,
  };

  String unitName(BuildContext context) => switch (unit) {
    MarketUnit.bag => context.l10n.marketBag,
    MarketUnit.pack => context.l10n.marketPack,
    MarketUnit.piece => context.l10n.marketPiece,
    // No ARB key exists for these two: they arrive only from the backend
    // catalogue, and both abbreviations are used untranslated in Indian
    // agricultural trade.
    MarketUnit.kg => 'kg',
    MarketUnit.litre => 'litre',
  };

  String priceLabel(BuildContext context) =>
      context.l10n.marketPrice('₹$price', unitName(context));

  IconData get icon => switch (kind) {
    MarketProductKind.premiumWheatSeeds => Icons.grass,
    MarketProductKind.organicFertilizer => Icons.compost,
    MarketProductKind.gardenSprayer => Icons.agriculture,
    MarketProductKind.tomatoSeeds => Icons.eco,
    // A backend product has no kind, so the icon comes from its category.
    null => switch (category) {
      MarketCategory.seeds => Icons.grass,
      MarketCategory.fertilizers => Icons.compost,
      MarketCategory.tools => Icons.agriculture,
    },
  };

  String? get visualAssetPath => switch (kind) {
    MarketProductKind.premiumWheatSeeds => cropAssetPath(CropKind.wheat),
    MarketProductKind.tomatoSeeds => cropAssetPath(CropKind.tomato),
    MarketProductKind.organicFertilizer ||
    MarketProductKind.gardenSprayer => null,
    // Backend products have no bundled artwork; the icon carries the visual.
    null => null,
  };
}
