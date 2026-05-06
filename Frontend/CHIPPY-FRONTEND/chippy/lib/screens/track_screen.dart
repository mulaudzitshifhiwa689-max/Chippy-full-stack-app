import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../constants/colors.dart';
import '../models/order_models.dart';
import '../services/api_service.dart';
import 'here_maps_tracking_screen.dart';
import 'chat_screen.dart';

class TrackScreen extends StatefulWidget {
  const TrackScreen({super.key});

  @override
  State<TrackScreen> createState() => _TrackScreenState();
}

class _TrackScreenState extends State<TrackScreen> {
  bool _isLoading = true;
  String _error = '';
  List<OrderResponse> _orders = [];

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    try {
      print('TrackScreen: Starting to load orders');
      setState(() {
        _isLoading = true;
        _error = '';
      });

      print('TrackScreen: Calling API to get customer orders');
      final allOrders = await ApiService.getCustomerOrders();
      print('TrackScreen: Received ${allOrders.length} total orders from API');
      
      // Filter to show only orders that haven't been received yet
      // Exclude delivered and cancelled orders
      final activeOrders = allOrders.where((order) {
        final isActive = order.status != OrderStatus.delivered && 
                        order.status != OrderStatus.cancelled;
        print('TrackScreen: Order #${order.id} status: ${order.status.displayName}, isActive: $isActive');
        return isActive;
      }).toList();
      
      print('TrackScreen: Filtered to ${activeOrders.length} active orders');
      
      // Sort by creation date (newest first)
      activeOrders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      
      setState(() {
        _orders = activeOrders;
        _isLoading = false;
      });
      
      print('TrackScreen: Successfully loaded ${_orders.length} active orders');
    } catch (e) {
      print('TrackScreen: Error loading orders - $e');
      setState(() {
        _error = 'Failed to load orders: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Track Orders'),
        backgroundColor: AppColors.peach,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const FaIcon(FontAwesomeIcons.arrowsRotate),
            onPressed: _loadOrders,
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(AppColors.peach),
        ),
      );
    }

    if (_error.isNotEmpty) {
      return Center(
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
              onPressed: _loadOrders,
              icon: const FaIcon(FontAwesomeIcons.arrowsRotate),
              label: const Text('Retry'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.peach,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      );
    }

    if (_orders.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const FaIcon(
              FontAwesomeIcons.truck,
              size: 48,
              color: Colors.grey,
            ),
            const SizedBox(height: 16),
            Text(
              'No active orders',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              'You have no orders to track right now.\nPlace an order to see it here!',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadOrders,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _orders.length,
        itemBuilder: (context, index) {
          final order = _orders[index];
          return _buildOrderCard(order);
        },
      ),
    );
  }

  Widget _buildOrderCard(OrderResponse order) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Order header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _getStatusColor(order.status).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    order.status.displayName,
                    style: TextStyle(
                      color: _getStatusColor(order.status),
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  'Order #${order.id}',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 12),
            
            // Order details
            Text(
              order.deliveryAddress,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 16,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            
            if (order.deliveryInstructions != null && order.deliveryInstructions!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'Note: ${order.deliveryInstructions}',
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 12,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            
            const SizedBox(height: 12),
            
            // Order info
            Row(
              children: [
                _buildInfoItem(
                  FontAwesomeIcons.clock,
                  _formatDateTime(order.createdAt),
                  'Ordered',
                ),
                const SizedBox(width: 16),
                _buildInfoItem(
                  FontAwesomeIcons.moneyBill,
                  'R${order.total.toStringAsFixed(2)}',
                  'Total',
                ),
                if (order.estimatedDeliveryTimeMinutes != null) ...[
                  const SizedBox(width: 16),
                  _buildInfoItem(
                    FontAwesomeIcons.truck,
                    '${order.estimatedDeliveryTimeMinutes}min',
                    'ETA',
                  ),
                ],
              ],
            ),
            
            const SizedBox(height: 16),
            
            // Action buttons
            if (_canTrackOrder(order)) ...[
              // Track and Chat buttons for trackable orders
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _navigateToTracking(order),
                      icon: const FaIcon(FontAwesomeIcons.locationDot, size: 16),
                      label: const Text('Track Order'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.peach,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _navigateToChat(order),
                      icon: const FaIcon(FontAwesomeIcons.message, size: 16),
                      label: const Text('Chat'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.peach,
                        side: const BorderSide(color: AppColors.peach),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ] else if (_canChatWithDriver(order)) ...[
              // Only Chat button for orders with driver but not trackable
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _navigateToChat(order),
                  icon: const FaIcon(FontAwesomeIcons.message, size: 16),
                  label: const Text('Chat with Driver'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.peach,
                    side: const BorderSide(color: AppColors.peach),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
            ] else ...[
              // Status message for orders that can't be tracked or chatted
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _getTrackMessage(order.status),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInfoItem(IconData icon, String value, String label) {
    return Expanded(
      child: Row(
        children: [
          FaIcon(
            icon,
            size: 12,
            color: Colors.grey[600],
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 12,
                  ),
                ),
                Text(
                  label,
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending:
        return Colors.orange;
      case OrderStatus.confirmed:
        return Colors.blue;
      case OrderStatus.preparing:
        return Colors.purple;
      case OrderStatus.ready:
        return Colors.green;
      case OrderStatus.outForDelivery:
        return AppColors.peach;
      case OrderStatus.delivered:
        return Colors.green;
      case OrderStatus.cancelled:
        return Colors.red;
    }
  }

  bool _canTrackOrder(OrderResponse order) {
    // Orders can only be tracked if they are out for delivery
    // and have customer location data
    return order.status == OrderStatus.outForDelivery &&
           order.customerLatitude != null && 
           order.customerLongitude != null;
  }

  String _getTrackMessage(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending:
        return 'Order is being processed';
      case OrderStatus.confirmed:
        return 'Order confirmed, waiting for preparation';
      case OrderStatus.preparing:
        return 'Order is being prepared';
      case OrderStatus.ready:
        return 'Order is ready, waiting for driver';
      case OrderStatus.outForDelivery:
        return 'Track your order in real-time';
      case OrderStatus.delivered:
        return 'Order has been delivered';
      case OrderStatus.cancelled:
        return 'Order was cancelled';
    }
  }

  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);
    
    if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }

  void _navigateToTracking(OrderResponse order) {
    try {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => HereMapsTrackingScreen(order: order),
        ),
      );
    } catch (e) {
      print('Error navigating to tracking screen: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to open tracking map: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  bool _canChatWithDriver(OrderResponse order) {
    // Can chat if order has a driver assigned and is not cancelled
    return order.driverId != null && 
           order.status != OrderStatus.cancelled &&
           order.status != OrderStatus.pending;
  }

  void _navigateToChat(OrderResponse order) {
    try {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ChatScreen(order: order),
        ),
      );
    } catch (e) {
      print('Error navigating to chat screen: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to open chat: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
