import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../models/favorites_models.dart';
import '../models/menu_models.dart';
import '../providers/favorites_provider.dart';
import '../providers/cart_provider.dart';
import '../constants/colors.dart';
import 'menu_item_details_screen.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  @override
  void initState() {
    super.initState();
    // Load favorites when screen initializes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<FavoritesProvider>().loadFavorites();
    });
  }


  Widget _buildFavoriteItem(FavoritesItemResponse item) {
    return Card(
      margin: const EdgeInsets.all(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _navigateToItemDetails(item),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  // Item image
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppColors.peachBackground,
                          AppColors.peachSurface,
                        ],
                      ),
                    ),
                    child: item.menuItemImagePath != null && item.menuItemImagePath!.isNotEmpty
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.network(
                              '${ApiService.baseUrl.replaceAll('/api', '')}${item.menuItemImagePath}',
                              width: 80,
                              height: 80,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return _buildImagePlaceholder();
                              },
                              loadingBuilder: (context, child, loadingProgress) {
                                if (loadingProgress == null) return child;
                                return Center(
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation(AppColors.peach),
                                    value: loadingProgress.expectedTotalBytes != null
                                        ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                                        : null,
                                  ),
                                );
                              },
                            ),
                          )
                        : _buildImagePlaceholder(),
                  ),
                  
                  const SizedBox(width: 12),
                  
                  // Item details
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'R${item.price.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.categoryName ?? 'Category',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  // Action buttons
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Add to Cart button
                      ElevatedButton.icon(
                        onPressed: () => _addToCart(item),
                        icon: const FaIcon(FontAwesomeIcons.cartPlus, size: 14),
                        label: const Text('Add', style: TextStyle(fontSize: 12)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.peach,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // More options menu
                      Consumer<FavoritesProvider>(
                        builder: (context, favoritesProvider, child) {
                          return PopupMenuButton<String>(
                            icon: const Icon(Icons.more_vert),
                            onSelected: (String value) async {
                              switch (value) {
                                case 'remove':
                                  try {
                                    await favoritesProvider.toggleFavorite(item.menuItemId);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Removed ${item.name} from favorites'),
                                        backgroundColor: Colors.red,
                                      ),
                                    );
                                  } catch (e) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Failed to remove from favorites: $e'),
                                        backgroundColor: Colors.red,
                                      ),
                                    );
                                  }
                                  break;
                              }
                            },
                            itemBuilder: (BuildContext context) => [
                              const PopupMenuItem<String>(
                                value: 'remove',
                                child: Row(
                                  children: [
                                    FaIcon(FontAwesomeIcons.heart, color: Colors.red),
                                    SizedBox(width: 8),
                                    Text('Remove from Favorites', style: TextStyle(color: Colors.red)),
                                  ],
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Favorites'),
        backgroundColor: AppColors.peach,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const FaIcon(FontAwesomeIcons.arrowsRotate),
            onPressed: () => context.read<FavoritesProvider>().loadFavorites(),
          ),
        ],
      ),
      body: Consumer<FavoritesProvider>(
        builder: (context, favoritesProvider, child) {
          if (favoritesProvider.isLoading) {
            return const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.peach),
              ),
            );
          }

          if (favoritesProvider.error != null) {
            return Center(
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
                    'Error',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    favoritesProvider.error!,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => favoritesProvider.loadFavorites(),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          // Get favorites from API for display
          return FutureBuilder<List<FavoritesItemResponse>>(
            future: _getFavoritesFromApi(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(AppColors.peach),
                  ),
                );
              }

              if (snapshot.hasError) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const FaIcon(
                        FontAwesomeIcons.triangleExclamation,
                        size: 64,
                        color: Colors.red,
                      ),
                      const SizedBox(height: 16),
                      Text('Error: ${snapshot.error}'),
                    ],
                  ),
                );
              }

              final favorites = snapshot.data ?? [];

              if (favorites.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const FaIcon(
                        FontAwesomeIcons.heart,
                        size: 80,
                        color: Colors.grey,
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'No favorites yet',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Browse our menu and add items to your favorites!',
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton.icon(
                        onPressed: () {
                          // Navigate back to main screen and switch to menu tab (index 0)
                          Navigator.of(context).popUntil((route) => route.isFirst);
                        },
                        icon: const FaIcon(FontAwesomeIcons.utensils),
                        label: const Text('Browse Menu'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.peach,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: () => favoritesProvider.loadFavorites(),
                child: ListView.builder(
                  padding: const EdgeInsets.all(16.0),
                  itemCount: favorites.length,
                  itemBuilder: (context, index) {
                    final favorite = favorites[index];
                    return _buildFavoriteItem(favorite);
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<List<FavoritesItemResponse>> _getFavoritesFromApi() async {
    try {
      final response = await ApiService.getFavorites();
      return response.items;
    } catch (e) {
      throw Exception('Failed to load favorites: $e');
    }
  }

  Future<void> _addToCart(FavoritesItemResponse item) async {
    try {
      final cartProvider = context.read<CartProvider>();
      final success = await cartProvider.addToCart(item.menuItemId, quantity: 1);
      
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Added ${item.name} to cart'),
            backgroundColor: Colors.green,
            action: SnackBarAction(
              label: 'View Cart',
              textColor: Colors.white,
              onPressed: () => Navigator.pushNamed(context, '/cart'),
            ),
          ),
        );
      } else if (cartProvider.error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(cartProvider.error!),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to add to cart: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _navigateToItemDetails(FavoritesItemResponse item) {
    try {
      // Create a MenuItemResponse from the FavoritesItemResponse
      final menuItem = MenuItemResponse(
        id: item.menuItemId,
        name: item.menuItemName,
        description: item.menuItemDescription ?? '',
        price: item.menuItemPrice,
        imagePath: item.menuItemImagePath,
        status: ItemStatus.available, // Assume available since it's in favorites
        categoryId: item.categoryId,
        categoryName: item.categoryName,
        createdAt: item.addedAt,
        updatedAt: item.addedAt,
      );

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => MenuItemDetailsScreen(
            menuItemId: item.menuItemId,
            menuItem: menuItem,
          ),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to open item details: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _buildImagePlaceholder() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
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
        child: FaIcon(
          FontAwesomeIcons.utensils,
          size: 30,
          color: AppColors.peachAccent,
        ),
      ),
    );
  }
}
