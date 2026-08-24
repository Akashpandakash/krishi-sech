import 'package:flutter/widgets.dart';
import 'package:krishi_sech/features/market/domain/entities/produce_listing.dart';
import 'package:krishi_sech/features/my_crop/domain/entities/crop.dart';
import 'package:krishi_sech/l10n/l10n.dart';

String produceCropLabel(BuildContext context, CropKind crop) => switch (crop) {
  CropKind.paddy => context.l10n.cropPaddy,
  CropKind.wheat => context.l10n.cropWheat,
  CropKind.maize => context.l10n.cropMaize,
  CropKind.tomato => context.l10n.cropTomato,
  CropKind.brinjal => context.l10n.cropBrinjal,
  CropKind.chilli => context.l10n.cropChilli,
  CropKind.mustard => context.l10n.cropMustard,
  CropKind.potato => context.l10n.cropPotato,
  CropKind.onion => context.l10n.cropOnion,
  CropKind.other => context.l10n.cropOther,
};

String produceUnitLabel(BuildContext context, ProduceQuantityUnit unit) =>
    switch (unit) {
      ProduceQuantityUnit.kg => context.l10n.sellUnitKg,
      ProduceQuantityUnit.quintal => context.l10n.sellUnitQuintal,
      ProduceQuantityUnit.ton => context.l10n.sellUnitTon,
    };

String produceStatusLabel(BuildContext context, ProduceListingStatus status) =>
    switch (status) {
      ProduceListingStatus.underReview => context.l10n.sellUnderReview,
      ProduceListingStatus.live => context.l10n.sellLive,
      ProduceListingStatus.sold => context.l10n.sellSold,
    };
