import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';
import '../models/menu_models.dart';
import '../services/api_service.dart';
import '../providers/cart_provider.dart';
import '../providers/favorites_provider.dart';
import '../widgets/menu_item_card.dart';
import '../constants/colors.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isLoading = true;
  String _error = '';
  MenuWithCategoriesResponse? _menuData;

  @override
  void initState() {
    super.initState();
    _loadMenu();
    // Load favorites when screen initializes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<FavoritesProvider>().loadFavorites();
    });
  }

  Future<void> _loadMenu() async {
    try {
      setState(() {
        _isLoading = true;
        _error = '';
      });

      // Using public menu endpoint for demo purposes
      final menuData = await ApiService.getPublicMenu();
      
      setState(() {
        _menuData = menuData;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Failed to load menu: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // Top padding to account for removed header
          SliverPadding(
            padding: const EdgeInsets.only(top: 60),
            sliver: SliverList(
              delegate: SliverChildListDelegate([]),
            ),
          ),
          
          // Content
          if (_isLoading)
            const SliverFillRemaining(
              child: Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.peach),
                ),
              ),
            )
          else if (_error.isNotEmpty)
            SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const FaIcon(
                      FontAwesomeIcons.triangleExclamation,
                      size: 48,
                      color: Colors.red,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Oops! Something went wrong',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _error,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _loadMenu,
                      icon: const FaIcon(FontAwesomeIcons.arrowsRotate),
                      label: const Text('Retry'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        foregroundColor: Colors.white,
                      )
                    ),
                  ],
                ),
              ),
            )
          else if (_menuData?.categories.isEmpty ?? true)
            SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const FaIcon(
                      FontAwesomeIcons.utensils,
                      size: 48,
                      color: Colors.grey,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No menu available',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Check back later for our delicious fish & chips menu!',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final category = _menuData!.categories[index];
                    return _buildCategorySection(category);
                  },
                  childCount: _menuData!.categories.length,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCategorySection(CategoryResponse category) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Category header
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Row(
            children: [
              FaIcon(
                _getCategoryIcon(category.name.toLowerCase()),
                size: 20,
                color: Colors.orange,
              ),
              const SizedBox(width: 8),
              Text(
                category.name,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
                ),
              ),
              const Spacer(),
              Text(
                '${category.itemCount} items',
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        
        // Category description (if available)
        if (category.description != null && category.description!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Text(
              category.description!,
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 14,
              ),
            ),
          ),
        
        // Menu items grid
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            childAspectRatio: 0.75,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemCount: _menuData!.items.where((item) => item.categoryId == category.id).length,
          itemBuilder: (context, index) {
            final categoryItems = _menuData!.items.where((item) => item.categoryId == category.id).toList();
            final item = categoryItems[index];
            return Consumer<CartProvider>(
              builder: (context, cartProvider, child) {
                return MenuItemCard(
                  menuItem: item,
                  onAddToCart: () async {
                    final success = await cartProvider.addToCart(item.id, quantity: 1);
                    if (success) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Added ${item.name} to cart'),
                          backgroundColor: Colors.green,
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
                  },
                );
              },
            );
          },
        ),
        
        const SizedBox(height: 24),
      ],
    );
  }

  IconData _getCategoryIcon(String categoryName) {
    if (categoryName.contains('fish')) {
      return FontAwesomeIcons.fish;
    } else if (categoryName.contains('chips')) {
      return FontAwesomeIcons.utensils;
    } else if (categoryName.contains('drink') || categoryName.contains('beverage')) {
      return FontAwesomeIcons.glassWater;
    } else if (categoryName.contains('sauce')) {
      return FontAwesomeIcons.cookieBite;
    } else if (categoryName.contains('salad')) {
      return FontAwesomeIcons.leaf;
    } else if (categoryName.contains('dessert')) {
      return FontAwesomeIcons.iceCream;
    } else {
      return FontAwesomeIcons.utensils;
    }
  }
}