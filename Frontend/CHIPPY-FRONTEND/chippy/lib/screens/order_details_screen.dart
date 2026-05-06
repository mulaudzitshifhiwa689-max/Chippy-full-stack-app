import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../constants/colors.dart';
import '../services/api_service.dart';
import '../models/order_models.dart';
import 'chat_screen.dart';

class OrderDetailsScreen extends StatefulWidget {
  final String orderId;

  const OrderDetailsScreen({super.key, required this.orderId});

  @override
  State<OrderDetailsScreen> createState() => _OrderDetailsScreenState();
  
  // Factory for route arguments
  static Future<void> navigate(BuildContext context, String orderId) async {
    try {
      await Navigator.pushNamed(
        context,
        '/order-details',
        arguments: {'orderId': orderId},
      );
    } catch (e) {
      print('Navigation error: $e');
    }
  }
  
  // Constructor from route arguments with error handling
  static OrderDetailsScreen? fromRouteArguments(BuildContext context) {
    try {
      final Map<String, dynamic> arguments = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>? ?? {};
      final String orderId = arguments['orderId']?.toString() ?? '';
      
      if (orderId.isEmpty) {
        throw Exception('Order ID is required');
      }
      
      return OrderDetailsScreen(orderId: orderId);
    } catch (e) {
      print('Error creating OrderDetailsScreen: $e');
      return null;
    }
  }
}

class _OrderDetailsScreenState extends State<OrderDetailsScreen> {
  OrderResponse? _order;
  DeliveryTrackingResponse? _trackingInfo;
  bool _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadOrderDetails();
    _loadTrackingInfo();
  }

  Future<void> _loadOrderDetails() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      print('Order Details: Loading order with ID: ${widget.orderId}');
      print('Order Details: OrderId type: ${widget.orderId.runtimeType}');
      
      // Parse orderId with error handling
      int orderIdInt;
      try {
        orderIdInt = int.parse(widget.orderId);
        print('Order Details: Parsed orderId as int: $orderIdInt');
      } catch (parseError) {
        print('Order Details: Failed to parse orderId: $parseError');
        throw Exception('Invalid order ID format: ${widget.orderId}');
      }
      
      final order = await ApiService.getOrder(orderIdInt);
      
      print('Order Details: Successfully loaded order with ID: ${order.id}');
      print('Order Details: Order status: ${order.status}');
      print('Order Details: Order items count: ${order.orderItems.length}');
      
      setState(() {
        _order = order;
        _isLoading = false;
      });
    } catch (e, stackTrace) {
      print('Order Details Error: $e');
      print('Error type: ${e.runtimeType}');
      print('Stack trace: $stackTrace');
      
      if (e is TypeError) {
        print('TypeError details: ${e.toString()}');
      }

      setState(() {
        _error = 'Failed to load order details: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  Future<void> _loadTrackingInfo() async {
    try {
      final trackingInfo = await ApiService.trackDelivery(int.parse(widget.orderId));
      
      setState(() {
        _trackingInfo = trackingInfo;
      });
    } catch (e) {
      // Tracking info is optional, don't set error state
      // TODO: Add proper logging framework
    }
  }

  void _showCancelDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Cancel Order'),
          content: const Text('Are you sure you want to cancel this order? This action cannot be undone.'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('Keep Order'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.of(context).pop();
                
                try {
                  await ApiService.cancelOrder(
                    int.parse(widget.orderId),
                    CancelOrderRequest(orderId: _order!.id),
                  );
                  
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Order cancelled successfully'),
                      backgroundColor: Colors.green,
                    ),
                  );
                  
                  Navigator.pop(context); // Go back to orders screen
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Failed to cancel order: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
              child: const Text(
                'Cancel Order',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatusIndicator() {
    if (_order == null) return const SizedBox.shrink();

    Color color;
    String text;
    IconData icon;
    
    switch (_order!.status) {
      case OrderStatus.pending:
        color = Colors.orange;
        text = 'Pending Confirmation';
        icon = FontAwesomeIcons.clock;
        break;
      case OrderStatus.confirmed:
        color = Colors.blue;
        text = 'Confirmed';
        icon = FontAwesomeIcons.circleCheck;
        break;
      case OrderStatus.preparing:
        color = Colors.deepOrange;
        text = 'Being Prepared';
        icon = FontAwesomeIcons.fire;
        break;
      case OrderStatus.ready:
        color = Colors.purple;
        text = 'Ready for Pickup';
        icon = FontAwesomeIcons.truck;
        break;
      case OrderStatus.outForDelivery:
        color = AppColors.peach;
        text = 'Out for Delivery';
        icon = FontAwesomeIcons.motorcycle;
        break;
      case OrderStatus.delivered:
        color = Colors.green;
        text = 'Delivered';
        icon = FontAwesomeIcons.circleCheck;
        break;
      case OrderStatus.cancelled:
        color = Colors.red;
        text = 'Cancelled';
        icon = FontAwesomeIcons.circleXmark;
    }
    
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color.withValues(alpha: 0.1), color.withValues(alpha: 0.2)],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          FaIcon(icon, size: 30, color: color),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Order Status',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
                Text(
                  text,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
          if (_trackingInfo != null && _trackingInfo!.estimatedDeliveryTimeMinutes != null)
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  'Estimated Time',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
                Text(
                  '${_trackingInfo!.estimatedDeliveryTimeMinutes!}',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildStatusRoadmap() {
    if (_order == null) return const SizedBox.shrink();

    // Define all possible order stages with dates
    final stages = [
      {
        'status': OrderStatus.pending, 
        'title': 'Order Received', 
        'subtitle': 'Processing your order', 
        'icon': FontAwesomeIcons.shoppingCart,
        'date': _order!.createdAt,
        'time': _order!.createdAt,
      },
      {
        'status': OrderStatus.confirmed, 
        'title': 'Confirmed', 
        'subtitle': 'Order confirmed by restaurant', 
        'icon': FontAwesomeIcons.checkCircle,
        'date': _order!.confirmedAt ?? _order!.createdAt,
        'time': _order!.confirmedAt ?? _order!.createdAt,
      },
      {
        'status': OrderStatus.preparing, 
        'title': 'Preparing', 
        'subtitle': 'Food is being prepared', 
        'icon': FontAwesomeIcons.utensils,
        'date': _order!.confirmedAt ?? _order!.createdAt,
        'time': _order!.confirmedAt ?? _order!.createdAt,
      },
      {
        'status': OrderStatus.ready, 
        'title': 'Ready', 
        'subtitle': 'Ready for delivery', 
        'icon': FontAwesomeIcons.truck,
        'date': _order!.confirmedAt ?? _order!.createdAt,
        'time': _order!.confirmedAt ?? _order!.createdAt,
      },
      {
        'status': OrderStatus.outForDelivery, 
        'title': 'Out for Delivery', 
        'subtitle': 'On its way to you', 
        'icon': FontAwesomeIcons.truck,
        'date': _order!.confirmedAt ?? _order!.createdAt,
        'time': _order!.confirmedAt ?? _order!.createdAt,
      },
      {
        'status': OrderStatus.delivered, 
        'title': 'Delivered', 
        'subtitle': 'Enjoy your meal!', 
        'icon': FontAwesomeIcons.house,
        'date': _order!.deliveredAt ?? _order!.createdAt,
        'time': _order!.deliveredAt ?? _order!.createdAt,
      },
    ];

    int currentStageIndex = stages.indexWhere((stage) => stage['status'] == _order!.status);
    
    // If cancelled, show only up to the current stage
    if (_order!.status == OrderStatus.cancelled) {
      currentStageIndex = 0; // Only show order received
    }

    return Container(
      margin: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const FaIcon(FontAwesomeIcons.mapLocationDot, color: Colors.orange),
              const SizedBox(width: 8),
              const Text(
                'Order Progress',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          
          // Vertical timeline
          ...stages.asMap().entries.map((entry) {
            final index = entry.key;
            final stage = entry.value;
            final isCompleted = index <= currentStageIndex;
            final isCurrent = index == currentStageIndex;
            final isCancelled = _order!.status == OrderStatus.cancelled && index == 0;
            final isLast = index == stages.length - 1;
            
            Color stageColor;
            if (isCancelled) {
              stageColor = Colors.red;
            } else if (isCompleted) {
              stageColor = Colors.green;
            } else if (isCurrent) {
              stageColor = Colors.orange;
            } else {
              stageColor = Colors.grey;
            }

            return _buildTimelineStep(
              index: index,
              totalSteps: stages.length,
              title: stage['title'] as String,
              subtitle: stage['subtitle'] as String,
              icon: stage['icon'] as IconData,
              date: stage['date'] as DateTime,
              time: stage['time'] as DateTime,
              isCompleted: isCompleted,
              isCurrent: isCurrent,
              isCancelled: isCancelled,
              isLast: isLast,
              stageColor: stageColor,
            );
          }).toList(),
          
          const SizedBox(height: 16),
          
          // Current status with timestamp
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  (_order!.status == OrderStatus.cancelled ? Colors.red : Colors.green).withValues(alpha: 0.1),
                  (_order!.status == OrderStatus.cancelled ? Colors.red : Colors.green).withValues(alpha: 0.2),
                ],
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: (_order!.status == OrderStatus.cancelled ? Colors.red : Colors.green).withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              children: [
                FaIcon(
                  _order!.status == OrderStatus.cancelled ? FontAwesomeIcons.circleXmark : 
                  (_order!.status == OrderStatus.delivered ? FontAwesomeIcons.circleCheck : FontAwesomeIcons.clock),
                  size: 24,
                  color: _order!.status == OrderStatus.cancelled ? Colors.red : Colors.green,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _order!.status.displayName,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: _order!.status == OrderStatus.cancelled ? Colors.red : Colors.green,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Order ${_getStatusDescription()}',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                      if (_trackingInfo != null && _trackingInfo!.estimatedDeliveryTimeMinutes != null)
                        Text(
                          'ETA: ${_trackingInfo!.estimatedDeliveryTimeMinutes!} min',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
           ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineStep({
    required int index,
    required int totalSteps,
    required String title,
    required String subtitle,
    required IconData icon,
    required DateTime date,
    required DateTime time,
    required bool isCompleted,
    required bool isCurrent,
    required bool isCancelled,
    required bool isLast,
    required Color stageColor,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Left side - Date and time
        Container(
          width: 80,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _formatDate(date),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: isCompleted ? stageColor : Colors.grey[600],
                ),
              ),
              if (isCurrent || isCompleted)
                Text(
                  _formatTime(time),
                  style: TextStyle(
                    fontSize: 10,
                    color: isCompleted ? stageColor : Colors.grey[500],
                  ),
                ),
            ],
          ),
        ),
        
        // Center - Timeline line and circle
        Column(
          children: [
            // Timeline circle
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isCompleted ? stageColor : Colors.white,
                border: Border.all(
                  color: stageColor,
                  width: 3,
                ),
                boxShadow: isCurrent ? [
                  BoxShadow(
                    color: stageColor.withValues(alpha: 0.3),
                    blurRadius: 8,
                    spreadRadius: 2,
                  ),
                ] : null,
              ),
              child: Center(
                child: FaIcon(
                  icon,
                  size: 12,
                  color: isCompleted ? Colors.white : stageColor,
                ),
              ),
            ),
            
            // Vertical line (except for last item)
            if (!isLast)
              Container(
                width: 3,
                height: 60,
                margin: const EdgeInsets.symmetric(vertical: 4),
                decoration: BoxDecoration(
                  color: isCompleted ? stageColor : Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
          ],
        ),
        
        // Right side - Status details
        Expanded(
          child: Container(
            margin: const EdgeInsets.only(left: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: isCompleted ? stageColor : Colors.grey[800],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 14,
                    color: isCompleted ? Colors.grey[700] : Colors.grey[500],
                  ),
                ),
                if (isCurrent && !isCancelled)
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: stageColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: stageColor, width: 1),
                    ),
                    child: Text(
                      'Current Status',
                      style: TextStyle(
                        fontSize: 12,
                        color: stageColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    final months = ['JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', 
                   'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'];
    return '${date.day.toString().padLeft(2, '0')} ${months[date.month - 1]} ${date.year}';
  }

  String _formatTime(DateTime time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }

  String _getStatusDescription() {
    if (_order == null) return '';
    
    switch (_order!.status) {
      case OrderStatus.pending:
        final dateTimeStr = _order!.createdAt.toLocal().toString();
        final parts = dateTimeStr.split(' ');
        if (parts.length >= 2 && parts[1].length >= 5) {
          return 'created on ${parts[0]} at ${parts[1].substring(0, 5)}';
        }
        return 'created on ${parts.isNotEmpty ? parts[0] : 'unknown date'}';
      case OrderStatus.confirmed:
        final confirmedAt = _order!.confirmedAt?.toLocal().toString();
        if (confirmedAt != null) {
          final parts = confirmedAt.split(' ');
          if (parts.length >= 2 && parts[1].length >= 5) {
            return 'confirmed at ${parts[1].substring(0, 5)}';
          }
        }
        return 'confirmed';
      case OrderStatus.preparing:
        final confirmedAt = _order!.confirmedAt?.toLocal().toString();
        if (confirmedAt != null) {
          final parts = confirmedAt.split(' ');
          if (parts.length >= 2 && parts[1].length >= 5) {
            return 'being prepared since ${parts[1].substring(0, 5)}';
          }
        }
        return 'being prepared';
      case OrderStatus.ready:
        return 'ready for pickup';
      case OrderStatus.outForDelivery:
        return 'out for delivery';
      case OrderStatus.delivered:
        final deliveredAt = _order!.deliveredAt?.toLocal().toString();
        if (deliveredAt != null) {
          final parts = deliveredAt.split(' ');
          if (parts.length >= 2 && parts[1].length >= 5) {
            return 'delivered on ${parts[0]} at ${parts[1].substring(0, 5)}';
          }
          return 'delivered';
        }
        return 'delivered';
      case OrderStatus.cancelled:
        return 'cancelled';
    }
  }

  Widget _buildOrderItems() {
    if (_order == null) return const SizedBox.shrink();

    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const FaIcon(FontAwesomeIcons.list, color: Colors.orange),
                const SizedBox(width: 8),
                const Text(
                  'Order Items',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 16),
            
            ..._order!.orderItems.map((item) => Container(
              margin: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  // Item image
                  Container(
                    width: 60,
                    height: 60,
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
                              width: 60,
                              height: 60,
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
                          item.menuItemName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Quantity: ${item.quantity}',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 4),
                        if (item.notes != null && item.notes!.isNotEmpty)
                          Text(
                            'Note: ${item.notes!}',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 12,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                      ],
                    ),
                  ),
                  
                  // Price
                  Text(
                    'R${item.totalPrice.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.orange,
                    ),
                  ),
                ],
              ),
            )),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderSummary() {
    if (_order == null) return const SizedBox.shrink();

    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const FaIcon(FontAwesomeIcons.calculator, color: Colors.orange),
                const SizedBox(width: 8),
                const Text(
                  'Order Summary',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 16),
            
            // Order details
            _buildSummaryRow('Order ID', _order!.id.toString().length > 8 
                ? '${_order!.id.toString().substring(0, 8)}...'
                : _order!.id.toString()),
            _buildSummaryRow('Order Date', _order!.createdAt.toLocal().toString().split(' ')[0]),
            _buildSummaryRow('Payment Method', _order!.paymentMethod.toString().split('.').last),
            _buildSummaryRow('Payment Status', _order!.paymentStatus.toString().split('.').last),
            
            const Divider(),
            
            // Total
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Total Amount',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'R${_order!.totalAmount.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.orange,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(color: Colors.grey[600]),
          ),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    if (_order == null) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: _order != null ? () => _navigateToChat(_order!) : null,
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  FaIcon(FontAwesomeIcons.message, size: 16),
                  SizedBox(width: 8),
                  Text('Chat'),
                ],
              ),
            ),
          ),
          
          const SizedBox(width: 16),
          
          Expanded(
            child: ElevatedButton(
              onPressed: _order!.status == OrderStatus.pending ? _showCancelDialog : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: _order!.status == OrderStatus.pending ? Colors.red : Colors.grey,
                foregroundColor: Colors.white,
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  FaIcon(FontAwesomeIcons.xmark, size: 16),
                  SizedBox(width: 8),
                  Text('Cancel'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Order Details'),
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              _loadOrderDetails();
              _loadTrackingInfo();
            },
          ),
        ],
      ),
      body: _isLoading
? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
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
                        _error!,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _loadOrderDetails,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : _order == null
                  ? const Center(child: CircularProgressIndicator())
                  : SingleChildScrollView(
                      child: Column(
                        children: [
                          _buildStatusIndicator(),
                          _buildStatusRoadmap(),
                          _buildOrderItems(),
                          _buildOrderSummary(),
                          _buildActionButtons(),
                        ],
                      ),
                    ),
    );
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
          size: 24,
          color: AppColors.peachAccent,
        ),
      ),
    );
  }
}
