import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/cart_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/favorites_provider.dart';
import 'screens/main_screen.dart';
import 'screens/splash_screen.dart';
import 'constants/colors.dart';
import 'screens/auth_screen.dart';
import 'screens/register_screen.dart';
import 'screens/phone_verification_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/favorites_screen.dart';
import 'screens/orders_screen.dart';
import 'screens/order_details_screen.dart';
import 'screens/menu_item_details_screen.dart';
import 'screens/checkout_screen.dart';
import 'screens/cart_checkout_screen.dart';
import 'screens/order_confirmation_screen.dart';
import 'screens/order_analytics_screen.dart';
import 'models/auth_models.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AuthService.loadAuthFromStorage();
  runApp(const ChippyApp());
}

class ChippyApp extends StatelessWidget {
  const ChippyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => FavoritesProvider()),
      ],
      child: MaterialApp(
        title: 'Chippy - Fish & Chips Delivery',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: AppColors.peach, // Primary peach color
            brightness: Brightness.light,
          ),
          useMaterial3: true,
          appBarTheme: const AppBarTheme(
            centerTitle: true,
            elevation: 0,
          ),
        ),
        home: const AppWrapper(),
        routes: {
              '/auth': (context) => const AuthScreen(),
              '/main': (context) => const MainScreen(),
              '/register': (context) => const RegisterScreen(),
              '/profile': (context) => const ProfileScreen(),
              '/favorites': (context) => const FavoritesScreen(),
              '/orders': (context) => const OrdersScreen(),
              '/order-analytics': (context) => const OrderAnalyticsScreen(),
              '/menu-item-details': (context) {
                final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;
                return MenuItemDetailsScreen(
                  menuItemId: args['menuItem'].id,
                  menuItem: args['menuItem'],
                );
              },
              '/order-confirmation': (context) {
                final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;
                return OrderConfirmationScreen(orderId: args['orderId']);
              },
              '/order-details': (context) {
                final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;
                return OrderDetailsScreen(orderId: args['orderId'].toString());
              },
              '/checkout': (context) {
                final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
                if (args != null && args.containsKey('orderId')) {
                  return CheckoutScreen(orderId: args['orderId']);
                }
                return const CartCheckoutScreen();
              },
            },
            onGenerateRoute: (settings) {
              if (settings.name == '/phone-verification') {
                final args = settings.arguments as Map<String, dynamic>;
                return MaterialPageRoute(
                  builder: (context) => PhoneVerificationScreen(
                    phoneNumber: args['phoneNumber'],
                    onVerified: args['onVerified'],
                  ),
                );
              }
              
              return null;
            },
            debugShowCheckedModeBanner: false,
          ));
  }
}

class AppWrapper extends StatefulWidget {
  const AppWrapper({super.key});

  @override
  State<AppWrapper> createState() => _AppWrapperState();
}

class _AppWrapperState extends State<AppWrapper> {
  bool _showSplash = true;

  @override
  void initState() {
    super.initState();
    _navigateToMain();
  }

  Future<void> _navigateToMain() async {
    // Show splash screen for 3 seconds
    await Future.delayed(const Duration(seconds: 3));
    
    if (mounted) {
      setState(() {
        _showSplash = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_showSplash) {
      return const SplashScreen();
    }

    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        return authProvider.isAuthenticated 
            ? const MainScreen() 
            : const AuthScreen();
      },
    );
  }
}