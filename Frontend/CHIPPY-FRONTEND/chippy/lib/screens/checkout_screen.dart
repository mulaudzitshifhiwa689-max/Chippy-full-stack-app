import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../models/order_models.dart';
import '../providers/cart_provider.dart';

class CheckoutScreen extends StatefulWidget {
  final String orderId;

  const CheckoutScreen({super.key, required this.orderId});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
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
      final order = await ApiService.getOrder(int.parse(widget.orderId));
      
      setState(() {
        _order = order;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Failed to load order details: $e';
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
      // TODO: Add proper logging framework
    }
  }

  Future<void> _confirmOrder() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final request = OrderConfirmationRequest(
        deliveryAddress: _order!.deliveryAddress,
        deliveryInstructions: _order!.deliveryInstructions,
        customerLatitude: _order!.customerLatitude ?? 0.0,
        customerLongitude: _order!.customerLongitude ?? 0.0,
        paymentMethod: PaymentMethodEnum.cashOnDelivery,
        confirmOrder: true,
      );
      
      await ApiService.confirmOrder(request);
      
      // Clear cart on successful order confirmation
      final cartProvider = context.read<CartProvider>();
      await cartProvider.clearCart();
      
      if (mounted) {
        Navigator.pushReplacementNamed(
          context,
          '/order-confirmation',
          arguments: {
            'orderId': widget.orderId,
          },
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to confirm order: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Checkout'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.orange,
      ),
      body: _isLoading && _order == null
          ? const Center(child: CircularProgressIndicator(
                backgroundColor: Colors.amber,
                color: Colors.white,
                strokeWidth: 3,
                strokeAlign: BorderSide.strokeAlignCenter,
              ))
          : Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        if (_error != null) ...[
                          Container(
                            padding: const EdgeInsets.all(16),
                            margin: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.red[50],
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.red[200]!),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.error, color: Colors.red),
                                const SizedBox(width: 8),
                                Expanded(child: Text(_error!, style: const TextStyle(color: Colors.red))),
                              ],
                            ),
                          ),
                        ],
                        
                        if (_trackingInfo != null) _buildDeliveryStatus(),
                        if (_order != null) ...[
                          _buildOrderSummary(),
                          _buildPaymentInfo(),
                        ],
                      ],
                    ),
                  ),
                ),
                
                if (_order != null) _buildConfirmButton(),
              ],
            ),
    );
  }

  Widget _buildDeliveryStatus() {
    return Card(
      margin: const EdgeInsets.all(16),
      color: Colors.yellow[50],
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _trackingInfo!.status == OrderStatus.delivered
                        ? Colors.green
                        : Colors.amber,
                  ),
                  child: const Icon(Icons.check, color: Colors.white),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    'Status: ${_trackingInfo!.status.name.toUpperCase()}',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: _trackingInfo!.status == OrderStatus.delivered
                          ? Colors.green
                          : Colors.orange,
                    ),
                  ),
                ),
              ],
            ),
            
            if (_trackingInfo!.estimatedDeliveryTimeMinutes != null) ...[
              const SizedBox(height: 16),
              Text(
                'Estimated delivery: ${_trackingInfo!.estimatedDeliveryTimeMinutes} minutes',
                style: TextStyle(color: Colors.grey[600]),
              ),
            ],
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
                const FaIcon(FontAwesomeIcons.receipt, color: Colors.orange),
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
            
            // Order items
            for (final item in _order!.items) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    item.menuItemName,
                    style: const TextStyle(fontSize: 14),
                  ),
                  Text(
                    'R${item.totalPrice.toStringAsFixed(2)}',
                    style: const TextStyle(fontSize: 14),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
             
            const Divider(),
             
            // Total
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Total',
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
                    color: Colors.green,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentInfo() {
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
                const FaIcon(FontAwesomeIcons.creditCard, color: Colors.orange),
                const SizedBox(width: 8),
                const Text(
                  'Payment Method',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 16),
            
            Text(
              'Cash on Delivery',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConfirmButton() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.3),
            spreadRadius: 1,
            blurRadius: 1,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: _isLoading ? null : _confirmOrder,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.orange,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          minimumSize: const Size(double.infinity, 56),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: _isLoading
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : const Text(
                'Confirm Order',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
      ),
    );
  }
}