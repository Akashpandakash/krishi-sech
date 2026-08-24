import 'package:flutter/material.dart';
import 'package:krishi_sech/app/router/app_routes.dart';
import 'package:krishi_sech/app/theme/app_colors.dart';
import 'package:krishi_sech/features/disease_scan/domain/repositories/image_repository.dart';
import 'package:krishi_sech/features/market/data/datasources/local_mandi_price_data_source.dart';
import 'package:krishi_sech/features/market/data/datasources/local_market_data_source.dart';
import 'package:krishi_sech/features/market/data/demo/development_demo_produce_listing.dart';
import 'package:krishi_sech/features/market/data/repositories/in_memory_produce_listing_repository.dart';
import 'package:krishi_sech/features/market/data/repositories/mandi_price_repository_impl.dart';
import 'package:krishi_sech/features/market/data/repositories/market_repository_impl.dart';
import 'package:krishi_sech/features/market/domain/entities/market_product.dart';
import 'package:krishi_sech/features/market/domain/repositories/mandi_price_repository.dart';
import 'package:krishi_sech/features/market/domain/repositories/market_repository.dart';
import 'package:krishi_sech/features/market/domain/repositories/produce_listing_repository.dart';
import 'package:krishi_sech/core/config/app_environment.dart';
import 'package:krishi_sech/features/login/presentation/auth_scope.dart';
import 'package:krishi_sech/features/market/presentation/market_product_text.dart';
import 'package:krishi_sech/features/market/presentation/controllers/produce_listing_controller.dart';
import 'package:krishi_sech/features/market/presentation/widgets/mandi_prices_view.dart';
import 'package:krishi_sech/features/market/presentation/widgets/farmer_produce_view.dart';
import 'package:krishi_sech/features/market/presentation/widgets/sell_market_view.dart';
import 'package:krishi_sech/l10n/l10n.dart';
import 'package:krishi_sech/shared/presentation/widgets/app_pressable.dart';
import 'package:krishi_sech/shared/presentation/widgets/responsive_content.dart';

class MarketPage extends StatefulWidget {
  const MarketPage({
    super.key,
    this.repository,
    this.mandiRepository,
    this.sellImageRepository,
    this.listingRepository,
    this.initialTab = 0,
  });

  final MarketRepository? repository;
  final MandiPriceRepository? mandiRepository;
  final ImageRepository? sellImageRepository;
  final ProduceListingRepository? listingRepository;
  final int initialTab;

  @override
  State<MarketPage> createState() => _MarketPageState();
}

class _MarketPageState extends State<MarketPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  late final ProduceListingController _listingController;
  late final ProduceListingRepository _listingRepository;
  late final bool _usesDefaultInMemoryListings;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3,
      initialIndex: widget.initialTab.clamp(0, 2),
      vsync: this,
    );
    _usesDefaultInMemoryListings = widget.listingRepository == null;
    _listingRepository =
        widget.listingRepository ?? InMemoryProduceListingRepository();
    _listingController = ProduceListingController(_listingRepository)..load();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _seedDevelopmentDemoListingIfEligible();
    });
  }

  Future<void> _seedDevelopmentDemoListingIfEligible() async {
    if (!mounted || !_usesDefaultInMemoryListings) return;
    final user = AuthScope.maybeOf(context)?.session?.user;
    if (!shouldExposeDevelopmentDemoProduce(
      developmentDemoEnabled: AppEnvironment.developmentDemoLoginEnabled,
      user: user,
    )) {
      return;
    }
    final existing = await _listingRepository.getListings();
    if (existing.any(
      (listing) => listing.id == developmentDemoProduceListing.id,
    )) {
      return;
    }
    await _listingRepository.addListing(developmentDemoProduceListing);
    if (mounted) await _listingController.load();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _listingController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          ResponsiveContent(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 9),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.lightGreen,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Icon(
                    Icons.storefront_rounded,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    context.l10n.krishiMarket,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          ResponsiveContent(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              height: 46,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F5F1),
                borderRadius: BorderRadius.circular(15),
              ),
              child: TabBar(
                controller: _tabController,
                indicatorSize: TabBarIndicatorSize.tab,
                indicator: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(11),
                ),
                dividerColor: Colors.transparent,
                labelColor: Colors.white,
                unselectedLabelColor: const Color(0xFF526158),
                labelStyle: const TextStyle(fontWeight: FontWeight.w700),
                tabs: [
                  Tab(
                    key: const Key('market_mandi_tab'),
                    text: context.l10n.mandiPrices,
                  ),
                  Tab(
                    key: const Key('market_sell_tab'),
                    text: context.l10n.marketSell,
                  ),
                  Tab(
                    key: const Key('market_shop_tab'),
                    text: context.l10n.marketShop,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 2),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                MandiPricesView(
                  repository:
                      widget.mandiRepository ??
                      const MandiPriceRepositoryImpl(
                        LocalMandiPriceDataSource(),
                      ),
                ),
                SellMarketView(
                  controller: _listingController,
                  imageRepository: widget.sellImageRepository,
                ),
                ShopCatalogView(
                  repository: widget.repository,
                  listingController: _listingController,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ShopCatalogView extends StatefulWidget {
  const ShopCatalogView({
    super.key,
    this.repository,
    required this.listingController,
  });

  final MarketRepository? repository;
  final ProduceListingController listingController;

  @override
  State<ShopCatalogView> createState() => _ShopCatalogViewState();
}

class _ShopCatalogViewState extends State<ShopCatalogView> {
  late final MarketRepository _repository;
  final _searchController = TextEditingController();
  List<MarketProduct> _products = const [];
  MarketCategory? _category;
  Object? _error;
  bool _loading = true;
  bool _showFarmerProduce = true;

  @override
  void initState() {
    super.initState();
    _repository =
        widget.repository ??
        const MarketRepositoryImpl(LocalMarketDataSource());
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final products = await _repository.getProducts();
      if (!mounted) return;
      setState(() => _products = products);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<MarketProduct> _filteredProducts(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    return _products
        .where((product) {
          final matchesCategory =
              _category == null || product.category == _category;
          final matchesQuery =
              query.isEmpty ||
              product.resolvedName(context).toLowerCase().contains(query) ||
              product.categoryName(context).toLowerCase().contains(query);
          return matchesCategory && matchesQuery;
        })
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: Container(
            height: 42,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F6F2),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _ShopAreaButton(
                    key: const Key('shop_farmer_produce_tab'),
                    label: context.l10n.farmerProduce,
                    selected: _showFarmerProduce,
                    onTap: () => setState(() => _showFarmerProduce = true),
                  ),
                ),
                Expanded(
                  child: _ShopAreaButton(
                    key: const Key('shop_agri_supplies_tab'),
                    label: context.l10n.agriSupplies,
                    selected: !_showFarmerProduce,
                    onTap: () => setState(() => _showFarmerProduce = false),
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: _showFarmerProduce
              ? FarmerProduceView(controller: widget.listingController)
              : _buildAgriSupplies(context),
        ),
      ],
    );
  }

  Widget _buildAgriSupplies(BuildContext context) {
    final products = _filteredProducts(context);
    return SafeArea(
      child: CustomScrollView(
        key: const Key('market_scroll_view'),
        slivers: [
          SliverToBoxAdapter(
            child: ResponsiveContent(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    key: const Key('market_search_field'),
                    controller: _searchController,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search),
                      hintText: context.l10n.searchMarket,
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 42,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        _CategoryChip(
                          label: context.l10n.all,
                          selected: _category == null,
                          onSelected: () => setState(() => _category = null),
                        ),
                        for (final category in MarketCategory.values)
                          _CategoryChip(
                            key: Key('market_category_${category.name}'),
                            label: _categoryLabel(context, category),
                            selected: _category == category,
                            onSelected: () =>
                                setState(() => _category = category),
                          ),
                      ],
                    ),
                  ),
                  if (_products.isNotEmpty &&
                      _products.every(
                        (product) => !product.hasVerifiedLiveInventory,
                      )) ...[
                    const SizedBox(height: 10),
                    _CatalogNotice(
                      key: const Key('market_reference_catalog_notice'),
                      text: context.l10n.marketReferenceCatalogNotice,
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (_loading)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            SliverFillRemaining(
              hasScrollBody: false,
              child: _MarketMessage(
                icon: Icons.cloud_off_outlined,
                message: context.l10n.marketLoadError,
                actionLabel: context.l10n.retry,
                onAction: _load,
              ),
            )
          else if (products.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: _MarketMessage(
                key: const Key('market_empty_state'),
                icon: Icons.search_off,
                message: context.l10n.noMarketProducts,
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
              sliver: SliverLayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.crossAxisExtent;
                  final columns = width >= 600
                      ? 3
                      : width < 340
                      ? 1
                      : 2;
                  return SliverGrid.builder(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      mainAxisSpacing: 14,
                      crossAxisSpacing: 14,
                      childAspectRatio: columns == 1 ? 1.52 : 0.82,
                    ),
                    itemCount: products.length,
                    itemBuilder: (context, index) => _ProductCard(
                      product: products[index],
                      onTap: () => Navigator.of(context).pushNamed(
                        AppRoutes.marketProductDetails,
                        arguments: products[index],
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  String _categoryLabel(BuildContext context, MarketCategory category) =>
      switch (category) {
        MarketCategory.seeds => context.l10n.seeds,
        MarketCategory.fertilizers => context.l10n.fertilizers,
        MarketCategory.tools => context.l10n.tools,
      };
}

class _CatalogNotice extends StatelessWidget {
  const _CatalogNotice({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Icon(
        Icons.info_outline_rounded,
        size: 16,
        color: Color(0xFF65736A),
      ),
      const SizedBox(width: 7),
      Expanded(
        child: Text(
          text,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: const Color(0xFF65736A),
            height: 1.3,
          ),
        ),
      ),
    ],
  );
}

class _ShopAreaButton extends StatelessWidget {
  const _ShopAreaButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppPressable(
    onTap: onTap,
    haptic: AppPressableHaptic.selection,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: selected ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(11),
        boxShadow: selected
            ? const [BoxShadow(color: Color(0x12173E25), blurRadius: 8)]
            : null,
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: selected ? AppColors.primaryDark : const Color(0xFF65736A),
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
  );
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: AppPressable(
        haptic: AppPressableHaptic.selection,
        child: FilterChip(
          selected: selected,
          onSelected: (_) => onSelected(),
          label: Text(label),
        ),
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({required this.product, required this.onTap});

  final MarketProduct product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final visualHeight = constraints.maxWidth > 240 ? 72.0 : 92.0;
        return Card(
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
          child: AppPressable(
            key: Key('market_product_${product.id}'),
            onTap: onTap,
            semanticLabel: product.resolvedName(context),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: visualHeight,
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(9, 9, 9, 0),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0F7F1),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: product.visualAssetPath == null
                      ? Icon(
                          product.icon,
                          key: Key('market_product_fallback_${product.id}'),
                          size: 40,
                          color: AppColors.primary,
                        )
                      : Padding(
                          padding: const EdgeInsets.all(7),
                          child: Image.asset(
                            product.visualAssetPath!,
                            key: Key('market_product_asset_${product.id}'),
                            fit: BoxFit.contain,
                          ),
                        ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(11, 8, 11, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.resolvedName(context),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          product.categoryName(context),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: const Color(0xFF69766D)),
                        ),
                        const Spacer(),
                        Text(
                          product.priceLabel(context),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MarketMessage extends StatelessWidget {
  const _MarketMessage({
    super.key,
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: AppColors.primary),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            if (onAction != null && actionLabel != null) ...[
              const SizedBox(height: 16),
              FilledButton.tonal(
                onPressed: onAction,
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
