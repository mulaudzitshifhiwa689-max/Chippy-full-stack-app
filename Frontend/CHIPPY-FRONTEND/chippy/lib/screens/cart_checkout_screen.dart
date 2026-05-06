import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import '../providers/cart_provider.dart';
import '../services/api_service.dart';
import '../models/order_models.dart';
import '../models/address_models.dart';
import '../constants/colors.dart';

class CartCheckoutScreen extends StatefulWidget {
  const CartCheckoutScreen({super.key});

  @override
  State<CartCheckoutScreen> createState() => _CartCheckoutScreenState();
}

class _CartCheckoutScreenState extends State<CartCheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _addressController = TextEditingController();
  final _instructionsController = TextEditingController();
  
  bool _isLoading = false;
  String? _error;
  
  double _customerLatitude = 0.0;
  double _customerLongitude = 0.0;
  String? _deliveryFee;
  
  // Address autocomplete
  bool _isSearchingAddress = false;
  List<AddressSuggestion> _addressSuggestions = [];
  Timer? _debounceTimer;
  AddressSuggestion? _selectedAddress;
  
  // Payment method
  PaymentMethodEnum _selectedPaymentMethod = PaymentMethodEnum.cashOnDelivery;

  @override
  void initState() {
    super.initState();
    _calculateDeliveryFee();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _addressController.dispose();
    _instructionsController.dispose();
    super.dispose();
  }

  Future<void> _calculateDeliveryFee() async {
    try {
      // Set default delivery fee
      setState(() {
        _deliveryFee = 'R20.00';
      });
    } catch (e) {
      print('Error calculating delivery fee: $e');
      setState(() {
        _deliveryFee = 'R20.00';
      });
    }
  }

  void _onAddressChanged(String query) {
    _debounceTimer?.cancel();
    
    if (query.trim().isEmpty) {
      setState(() {
        _addressSuggestions.clear();
        _isSearchingAddress = false;
        _selectedAddress = null;
      });
      return;
    }

    if (query.trim().length < 3) {
      setState(() {
        _addressSuggestions.clear();
        _isSearchingAddress = false;
      });
      return;
    }

    setState(() {
      _isSearchingAddress = true;
    });

    _debounceTimer = Timer(const Duration(milliseconds: 500), () async {
      try {
        print('Address: Searching for "$query"');
        final response = await ApiService.getAddressSuggestions(
          AddressSuggestionRequest(query: query.trim()),
        );
        
        if (mounted) {
          setState(() {
            _addressSuggestions = response.suggestions;
            _isSearchingAddress = false;
          });
          print('Address: Found ${response.suggestions.length} suggestions');
        }
      } catch (e) {
        if (mounted) {
          setState(() {
            _addressSuggestions.clear();
            _isSearchingAddress = false;
          });
        }
        print('Address: Error getting suggestions - $e');
      }
    });
  }

  void _onAddressSelected(AddressSuggestion suggestion) {
    setState(() {
      _selectedAddress = suggestion;
      _addressController.text = suggestion.formattedAddress;
      _customerLatitude = suggestion.latitude;
      _customerLongitude = suggestion.longitude;
      _addressSuggestions.clear();
    });
    print('Address: Selected "${suggestion.formattedAddress}" lat:${suggestion.latitude}, lng:${suggestion.longitude}');
  }

  Future<void> _placeOrder() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_addressController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter your delivery address'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    // Use selected address coordinates, or default if none selected
    final lat = _selectedAddress?.latitude ?? _customerLatitude;
    final lng = _selectedAddress?.longitude ?? _customerLongitude;

    try {
      final orderRequest = CreateOrderRequest(
        deliveryAddress: _addressController.text.trim(),
        deliveryInstructions: _instructionsController.text.trim().isEmpty 
            ? null 
            : _instructionsController.text.trim(),
        customerLatitude: lat,
        customerLongitude: lng,
        paymentMethod: _selectedPaymentMethod,
      );

      print('Order: Creating order with request: ${orderRequest.toJson()}');
      print('Order: Payment method being sent: ${PaymentMethod.toInt(_selectedPaymentMethod)}');
      final response = await ApiService.createOrder(orderRequest);
      print('Order: Created successfully with ID: ${response.id}');
      print('Order: Backend returned payment method: ${response.paymentMethod} (type: ${response.paymentMethod.runtimeType})');
      print('Order: Order total (includes backend delivery fee): R${response.total.toStringAsFixed(2)}');
      
      // Clear cart on successful order
      print('Order: About to clear cart after successful order');
      final cartProvider = context.read<CartProvider>();
      final clearSuccess = await cartProvider.clearCart();
      print('Order: Cart clear completed. Success: $clearSuccess, Cart items remaining: ${cartProvider.cartItems.length}');

      if (mounted) {
        // Show order details in snackbar before navigating
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Order Created! Total: R${response.total.toStringAsFixed(2)}'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );
        
        Navigator.pushReplacementNamed(
          context,
          '/order-confirmation',
          arguments: {'orderId': response.id.toString()},
        );
      }
    } catch (e) {
      print('Order: Error creating order - $e');
      print('Order: Error type: ${e.runtimeType}');
      if (e is TypeError) {
        print('Order: TypeError details: ${e}');
      }
      
      setState(() {
        _error = 'Failed to place order: $e';
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to place order: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cartProvider = context.watch<CartProvider>();
    final cartItems = cartProvider.cartItems;

    if (cartItems.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Checkout'),
          backgroundColor: AppColors.peach,
          foregroundColor: Colors.white,
        ),
        body: const Center(
          child: Text(
            'Your cart is empty. Add some items to checkout.',
            style: TextStyle(fontSize: 16),
          ),
        ),
      );
    }

    // Calculate total with fixed delivery fee
    final totalAmount = cartProvider.totalAmount + 20.00;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Checkout'),
        backgroundColor: AppColors.peach,
        foregroundColor: Colors.white,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Order Summary
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Order Summary',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.peachText,
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    // Cart Items
                    ...cartItems.map((item) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.menuItemName,
                                  style: const TextStyle(fontWeight: FontWeight.w500),
                                ),
                                Text(
                                  'Qty: ${item.quantity} × R${item.unitPrice.toStringAsFixed(2)}',
                                  style: TextStyle(color: Colors.grey[600]),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            'R${item.totalPrice.toStringAsFixed(2)}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    )).toList(),
                    
                    const Divider(),
                    
                    // Subtotals
                    _buildSummaryRow('Subtotal', 'R${cartProvider.totalAmount.toStringAsFixed(2)}'),
                    _buildSummaryRow('Delivery Fee', _deliveryFee ?? 'R20.00'),
                    const Divider(thickness: 2),
                    _buildSummaryRow('Total', 'R${(cartProvider.totalAmount + 20.00).toStringAsFixed(2)}', isTotal: true),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Delivery Address Form
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Delivery Information',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.peachText,
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    Autocomplete<AddressSuggestion>(
                      optionsBuilder: (TextEditingValue textEditingValue) {
                        if (textEditingValue.text.isEmpty) {
                          return const Iterable<AddressSuggestion>.empty();
                        }
                        
                        return _addressSuggestions.take(5); // Limit to 5 suggestions
                      },
                      onSelected: (AddressSuggestion suggestion) {
                        _onAddressSelected(suggestion);
                      },
                      fieldViewBuilder: (
                        BuildContext context,
                        TextEditingController textEditingController,
                        FocusNode focusNode,
                        VoidCallback onFieldSubmitted,
                      ) {
                        // Sync the controller with our main controller
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (textEditingController.text != _addressController.text) {
                            textEditingController.text = _addressController.text;
                          }
                        });
                        
                        return TextFormField(
                          controller: textEditingController,
                          focusNode: focusNode,
                          decoration: InputDecoration(
                            labelText: 'Delivery Address *',
                            hintText: 'Start typing your address...',
                            border: const OutlineInputBorder(),
                            prefixIcon: const Icon(Icons.location_on),
                            suffixIcon: _isSearchingAddress 
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: Padding(
                                      padding: EdgeInsets.all(12),
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    ),
                                  )
                                : null,
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Please enter your delivery address';
                            }
                            return null;
                          },
                          onChanged: (value) {
                            _addressController.text = value;
                            _onAddressChanged(value);
                          },
                          onFieldSubmitted: (String value) {
                            onFieldSubmitted();
                          },
                        );
                      },
                      optionsViewBuilder: (context, onSelected, options) {
                        return Align(
                          alignment: Alignment.topLeft,
                          child: Material(
                            elevation: 4.0,
                            borderRadius: BorderRadius.circular(8),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxHeight: 200),
                              child: ListView.builder(
                                padding: EdgeInsets.zero,
                                shrinkWrap: true,
                                itemCount: options.length,
                                itemBuilder: (context, index) {
                                  final suggestion = options.elementAt(index);
                                  return InkWell(
                                    onTap: () {
                                      onSelected(suggestion);
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.all(16),
                                      decoration: BoxDecoration(
                                        border: index < options.length - 1 
                                            ? Border(
                                                bottom: BorderSide(color: Colors.grey.shade200),
                                              )
                                            : null,
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            suggestion.formattedAddress,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w500,
                                              fontSize: 14,
                                            ),
                                          ),
                                          if (suggestion.streetName != null && suggestion.suburb != null)
                                            const SizedBox(height: 4),
                                          if (suggestion.streetName != null && suggestion.suburb != null)
                                            Text(
                                              '${suggestion.streetName}, ${suggestion.suburb}',
                                              style: TextStyle(
                                                color: Colors.grey[600],
                                                fontSize: 12,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    
                    const SizedBox(height: 16),
                    
                    TextFormField(
                      controller: _instructionsController,
                      decoration: const InputDecoration(
                        labelText: 'Delivery Instructions (Optional)',
                        hintText: 'Any special instructions for delivery',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.note),
                      ),
                      maxLines: 2,
                    ),
                    
                    const SizedBox(height: 24),
                    
                    // Payment Method Selection
                    Text(
                      'Payment Method *',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.peachText,
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            // Cash on Delivery option
                            ListTile(
                              leading: Icon(
                                Icons.money,
                                color: AppColors.peach,
                              ),
                              title: Text(
                                PaymentMethod.getDisplayName(PaymentMethodEnum.cashOnDelivery),
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              subtitle: const Text(
                                'Pay with cash when your order arrives',
                                style: TextStyle(fontSize: 14),
                              ),
                              trailing: Radio<PaymentMethodEnum>(
                                value: PaymentMethodEnum.cashOnDelivery,
                                groupValue: _selectedPaymentMethod,
                                onChanged: (PaymentMethodEnum? value) {
                                  setState(() {
                                    _selectedPaymentMethod = value ?? PaymentMethodEnum.cashOnDelivery;
                                  });
                                },
                                activeColor: AppColors.peach,
                              ),
                            ),
                            const Divider(height: 1),
                            // Card payment option
                            ListTile(
                              leading: Icon(
                                Icons.credit_card,
                                color: AppColors.peach,
                              ),
                              title: Text(
                                PaymentMethod.getDisplayName(PaymentMethodEnum.card),
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              subtitle: const Text(
                                'Pay securely with your card',
                                style: TextStyle(fontSize: 14),
                              ),
                              trailing: Radio<PaymentMethodEnum>(
                                value: PaymentMethodEnum.card,
                                groupValue: _selectedPaymentMethod,
                                onChanged: (PaymentMethodEnum? value) {
                                  setState(() {
                                    _selectedPaymentMethod = value ?? PaymentMethodEnum.cashOnDelivery;
                                  });
                                },
                                activeColor: AppColors.peach,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Place Order Button
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _placeOrder,
                icon: _isLoading 
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.shopping_cart_checkout),
                label: Text(
                  _isLoading ? 'Creating Order...' : 'Place Order - R${totalAmount.toStringAsFixed(2)}',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.successPeach,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
            
            if (_error != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  border: Border.all(color: Colors.red.shade300),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error, color: Colors.red.shade700),
                    const SizedBox(width: 8),
                    Expanded(child: Text(_error!, style: TextStyle(color: Colors.red.shade700))),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value, {bool isTotal = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
              fontSize: isTotal ? 16 : 14,
              color: isTotal ? AppColors.peachText : Colors.black87,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: isTotal ? 16 : 14,
              color: isTotal ? AppColors.peachText : Colors.black87,
            ),
          ),
        ],
      ),
    );
  }
}
