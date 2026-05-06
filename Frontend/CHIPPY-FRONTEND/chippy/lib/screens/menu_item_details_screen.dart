import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';
import '../models/menu_models.dart';
import '../services/api_service.dart';
import '../providers/cart_provider.dart';
import '../providers/favorites_provider.dart';
import '../constants/colors.dart';

class MenuItemDetailsScreen extends StatefulWidget {
  final int menuItemId;
  final MenuItemResponse? menuItem;

  const MenuItemDetailsScreen({
    super.key,
    required this.menuItemId,
    this.menuItem,
  });

  @override
  State<MenuItemDetailsScreen> createState() => _MenuItemDetailsScreenState();
}

class _MenuItemDetailsScreenState extends State<MenuItemDetailsScreen> {
  int _localQuantity = 1;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: widget.menuItem != null
          ? _buildDetails(context, widget.menuItem!)
          : FutureBuilder<MenuItemResponse>(
              future: ApiService.getMenuItem(widget.menuItemId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Scaffold(
                    body: Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(AppColors.peach),
                      ),
                    ),
                  );
                }

                if (snapshot.hasError) {
                  return Scaffold(
                    appBar: AppBar(
                      backgroundColor: AppColors.peach,
                      foregroundColor: Colors.white,
                      elevation: 0,
                    ),
                    body: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const FaIcon(
                            FontAwesomeIcons.triangleExclamation,
                            size: 64,
                            color: Colors.red,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Error loading item details',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            snapshot.error.toString(),
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey[600]),
                          ),
                          const SizedBox(height: 24),
                          ElevatedButton(
                            onPressed: () => Navigator.pop(context),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.peach,
                              foregroundColor: Colors.white,
                            ),
                            child: const Text('Go Back'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                if (snapshot.hasData) {
                  return _buildDetails(context, snapshot.data!);
                }

                return Scaffold(
                  appBar: AppBar(
                    backgroundColor: AppColors.peach,
                    foregroundColor: Colors.white,
                    elevation: 0,
                  ),
                  body: const Center(
                    child: Text('Item not found'),
                  ),
                );
              },
            ),
    );
  }

  Widget _buildDetails(BuildContext context, MenuItemResponse item) {
    return CustomScrollView(
      slivers: [
        // Image header
        SliverAppBar(
          expandedHeight: 350,
          pinned: true,
          backgroundColor: AppColors.peach,
          flexibleSpace: FlexibleSpaceBar(
            background: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.peachBackground,
                    AppColors.peachSurface,
                  ],
                ),
              ),
              child: Stack(
                children: [
                  // Full-size item image
                  if (item.imagePath != null && item.imagePath!.isNotEmpty)
                    Center(
                      child: Image.network(
                        '${ApiService.baseUrl.replaceAll('/api', '')}${item.imagePath}',
                        width: double.infinity,
                        height: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return _buildImagePlaceholder(item.name);
                        },
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return Center(
                            child: CircularProgressIndicator(
                              strokeWidth: 3,
                              valueColor: AlwaysStoppedAnimation(AppColors.peach),
                              value: loadingProgress.expectedTotalBytes != null
                                  ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                                  : null,
                            ),
                          );
                        },
                      ),
                    )
                  else
                    _buildImagePlaceholder(item.name),
                ],
              ),
            ),
          ),
          actions: [
            Consumer<FavoritesProvider>(
              builder: (context, favoritesProvider, child) {
                final isFavorite = favoritesProvider.isFavorite(item.id);
                
                return IconButton(
                  icon: FaIcon(
                    isFavorite ? FontAwesomeIcons.solidHeart : FontAwesomeIcons.heart,
                    color: isFavorite ? Colors.red : Colors.white,
                  ),
                  onPressed: () async {
                    try {
                      final wasAdded = await favoritesProvider.toggleFavorite(item.id);
                      
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            wasAdded 
                              ? 'Added ${item.name} to favorites' 
                              : 'Removed ${item.name} from favorites'
                          ),
                          backgroundColor: wasAdded ? Colors.green : Colors.red,
                        ),
                      );
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Failed to update favorites: $e'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  },
                  color: Colors.white,
                );
              },
            ),
            IconButton(
              icon: const FaIcon(FontAwesomeIcons.share),
              onPressed: () {
                // TODO: Share functionality
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Share functionality coming soon'),
                    backgroundColor: AppColors.peach,
                  ),
                );
              },
              color: Colors.white,
            ),
          ],
        ),

        // Content
        SliverPadding(
          padding: const EdgeInsets.all(20),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              // Item name and category
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppColors.peachText,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.peachBackground,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.peachAccent),
                          ),
                          child: Text(
                            item.categoryName,
                            style: TextStyle(
                              color: AppColors.peachText,
                              fontWeight: FontWeight.w500,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Price
                  Text(
                    'R${item.price.toStringAsFixed(2)}',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: AppColors.peachText,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // Description
              if (item.description != null && item.description!.isNotEmpty) ...[
                Text(
                  'About this dish',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppColors.peachText,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  item.description!,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: AppColors.peachTextLight,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 24),
              ],

              // Status
              Row(
                children: [
                  FaIcon(
                    item.status == ItemStatus.available
                        ? FontAwesomeIcons.circleCheck
                        : FontAwesomeIcons.circleXmark,
                    size: 16,
                    color: item.status == ItemStatus.available
                        ? AppColors.successPeach
                        : AppColors.errorPeach,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    item.status == ItemStatus.available
                        ? 'Currently available'
                        : 'Currently unavailable',
                    style: TextStyle(
                      color: item.status == ItemStatus.available
                          ? AppColors.successPeach
                          : AppColors.errorPeach,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 32),

              // Quantity selector and Add to Cart
              _buildAddToCartSection(context, item),
            ]),
          ),
        ),
      ],
    );
  }

  Widget _buildImagePlaceholder(String itemName) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.peachBackground,
            AppColors.peachSurface,
          ],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FaIcon(
              FontAwesomeIcons.fish,
              size: 80,
              color: AppColors.peachAccent,
            ),
            const SizedBox(height: 16),
            Text(
              itemName,
              style: TextStyle(
                color: AppColors.peachText,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAddToCartSection(BuildContext context, MenuItemResponse item) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.peachAccent.withValues(alpha: 0.3)),
        boxShadow: [
          BoxShadow(
            color: AppColors.peachAccent.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Quantity selector
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Quantity',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppColors.peachText,
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.peachAccent),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: _localQuantity <= 1 ? null : () {
                        setState(() {
                          _localQuantity--;
                        });
                      },
                      icon: FaIcon(
                        FontAwesomeIcons.minus,
                        size: 16,
                        color: _localQuantity <= 1 ? Colors.grey : AppColors.peachText,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        '$_localQuantity',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.peachText,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        setState(() {
                          _localQuantity++;
                        });
                      },
                      icon: const FaIcon(
                        FontAwesomeIcons.plus,
                        size: 16,
                        color: AppColors.peachText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Add to Cart button
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton.icon(
              onPressed: item.status != ItemStatus.available ? null : () async {
                final cartProvider = context.read<CartProvider>();
                final success = await cartProvider.addToCart(item.id, quantity: _localQuantity);
                if (success && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Added $_localQuantity x ${item.name} to cart'),
                      backgroundColor: AppColors.successPeach,
                      action: SnackBarAction(
                        label: 'View Cart',
                        textColor: Colors.white,
                        onPressed: () {
                          ScaffoldMessenger.of(context).hideCurrentSnackBar();
                          Navigator.pop(context);
                        },
                      ),
                    ),
                  );
                  // Reset quantity to 1 after successful add
                  setState(() {
                    _localQuantity = 1;
                  });
                } else if (!success && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Failed to add item to cart'),
                      backgroundColor: AppColors.errorPeach,
                    ),
                  );
                }
              },
              icon: const FaIcon(FontAwesomeIcons.basketShopping),
              label: Text(
                _localQuantity > 1
                    ? 'Add $_localQuantity to Cart'
                    : 'Add to Cart',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: item.status == ItemStatus.available
                    ? AppColors.peach
                    : Colors.grey,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
