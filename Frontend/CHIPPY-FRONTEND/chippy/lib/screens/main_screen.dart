import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../constants/colors.dart';
import '../providers/cart_provider.dart';
import '../providers/auth_provider.dart';
import 'home_screen.dart';
import 'cart_screen.dart';
import 'track_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    // Initialize cart data after auth state is loaded
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeCartData();
    });
  }

  void _initializeCartData() async {
    final authProvider = context.read<AuthProvider>();
    print('MainScreen: Initializing cart data. Auth status: ${authProvider.status}');
    
    // Wait a bit for auth to settle, then load cart
    await Future.delayed(const Duration(milliseconds: 100));
    
    if (authProvider.isAuthenticated) {
      print('MainScreen: User authenticated, loading cart from backend');
      await context.read<CartProvider>().refreshCart();
    } else {
      print('MainScreen: User not authenticated, skipping cart load');
    }
  }
  
  final List<Widget> _screens = [
    const MenuScreen(), 
    const CartScreen(),
    const TrackScreen(),
    const MoreScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Consumer2<AuthProvider, CartProvider>(
      builder: (context, authProvider, cartProvider, child) {
        // Redirect to auth screen if not authenticated
        if (!authProvider.isAuthenticated) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            Navigator.pushReplacementNamed(context, '/auth');
          });
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        
        // Cart initialization: If user becomes authenticated, load cart
        if (authProvider.isAuthenticated && cartProvider.cartItems.isEmpty && !cartProvider.isLoading) {
          WidgetsBinding.instance.addPostFrameCallback((_) async {
            print('MainScreen: User became authenticated, loading cart');
            await cartProvider.refreshCart();
          });
        }

        return Scaffold(
          body: IndexedStack(
            index: _currentIndex,
            children: _screens,
          ),
          bottomNavigationBar: _buildBottomNavigationBar(),
        );
      },
    );
  }

  Widget _buildBottomNavigationBar() {
    return Container(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: Colors.grey.shade300,
            width: 0.5,
          ),
        ),
      ),
      child: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: AppColors.peach,
        unselectedItemColor: Colors.grey.shade600,
        selectedFontSize: 12,
        unselectedFontSize: 12,
        iconSize: 24,
        items: [
          BottomNavigationBarItem(
            icon: Icon(_currentIndex == 0 ? FontAwesomeIcons.fish : FontAwesomeIcons.fish),
            label: 'Menu',
          ),
          BottomNavigationBarItem(
            icon: Stack(
              children: [
                Icon(_currentIndex == 1 ? FontAwesomeIcons.cartShopping : FontAwesomeIcons.basketShopping),
                Consumer<CartProvider>(
                  builder: (context, cartProvider, child) {
                    if (cartProvider.totalItems > 0) {
                      return Positioned(
                        right: 0,
                        top: 0,
                        child: Container(
                          padding: EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: AppColors.darkPeach,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          constraints: BoxConstraints(
                            minWidth: 12,
                            minHeight: 12,
                          ),
                          child: Text(
                            '${cartProvider.totalItems}',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      );
                    }
                    return const SizedBox.shrink();
                  },
                ),
              ],
            ),
            label: 'Cart',
          ),
          BottomNavigationBarItem(
            icon: Icon(_currentIndex == 2 ? FontAwesomeIcons.locationDot : FontAwesomeIcons.locationDot),
            label: 'Track',
          ),
          BottomNavigationBarItem(
            icon: Icon(_currentIndex == 3 ? FontAwesomeIcons.bars : FontAwesomeIcons.bars),
            label: 'More',
          ),
        ],
      ),
    );
  }
}

// Menu Screen - Dedicated to showing menu items
class MenuScreen extends StatelessWidget {
  const MenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Use the clean HomeScreen without header for Menu tab
    return const HomeScreen();
  }
}

// More Screen - Contains drawer/anchor for Profile, Favorites, Orders, Logout
class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('More'),
        backgroundColor: AppColors.peach,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SizedBox(height: 20),
          
          // Profile Section
          _buildProfileCard(context),
          
          const SizedBox(height: 20),
          
          // Menu Items
          _buildMenuItem(
            context,
            icon: FontAwesomeIcons.user,
            title: 'Profile',
            subtitle: 'Manage your account details',
            onTap: () => Navigator.of(context).pushNamed('/profile'),
          ),
          
          _buildMenuItem(
            context,
            icon: FontAwesomeIcons.heart,
            title: 'Favourites',
            subtitle: 'Your favorite dishes',
            onTap: () => Navigator.of(context).pushNamed('/favorites'),
          ),
          
          _buildMenuItem(
            context,
            icon: FontAwesomeIcons.clipboardList,
            title: 'Orders',
            subtitle: 'Order history & tracking',
            onTap: () => Navigator.of(context).pushNamed('/orders'),
          ),
          
          const SizedBox(height: 20),
          
          // Quick Actions
          _buildSectionHeader('Quick Actions'),
          
          _buildMenuItem(
            context,
            icon: FontAwesomeIcons.circleQuestion,
            title: 'Help & Support',
            subtitle: 'Get help with your orders',
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Help & Support coming soon!')),
              );
            },
          ),
          
          _buildMenuItem(
            context,
            icon: FontAwesomeIcons.star,
            title: 'Rate App',
            subtitle: 'Rate us on app store',
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Rate App coming soon!')),
              );
            },
          ),
          
          _buildMenuItem(
            context,
            icon: FontAwesomeIcons.share,
            title: 'Share App',
            subtitle: 'Tell your friends about Chippy',
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Share App coming soon!')),
              );
            },
          ),
          
          const SizedBox(height: 40),
          
          // Logout Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _showLogoutDialog(context),
              icon: const FaIcon(FontAwesomeIcons.rightFromBracket),
              label: const Text('Log Out'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.errorPeach,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildProfileCard(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.darkPeach,
                AppColors.peachAccent,
              ],
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: Colors.white,
                  child: FaIcon(
                    FontAwesomeIcons.user,
                    size: 30,
                    color: AppColors.darkPeach,
                  ),
                ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      authProvider.user?.firstName ?? 'Guest User',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      authProvider.user?.email ?? 'guest@example.com',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: Colors.grey.shade700,
        ),
      ),
    );
  }

  Widget _buildMenuItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: onTap,
        trailing: Icon(
          FontAwesomeIcons.chevronRight,
          size: 14,
          color: Colors.grey.shade400,
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w500,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(
            color: Colors.grey.shade600,
            fontSize: 12,
          ),
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        tileColor: Colors.grey.shade50,
      ),
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Log Out'),
          content: const Text('Are you sure you want to log out?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                context.read<AuthProvider>().logout();
                Navigator.of(context).pushReplacementNamed('/auth');
              },
                child: const Text(
                  'Log Out',
                  style: TextStyle(color: AppColors.errorPeach),
                ),
            ),
          ],
        );
      },
    );
  }
}
