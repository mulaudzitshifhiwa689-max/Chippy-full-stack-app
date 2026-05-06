import 'dart:async';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../constants/colors.dart';
import '../models/order_models.dart';
import '../services/api_service.dart';

class HereMapsTrackingScreen extends StatefulWidget {
  final OrderResponse order;

  const HereMapsTrackingScreen({
    super.key,
    required this.order,
  });

  @override
  State<HereMapsTrackingScreen> createState() => _HereMapsTrackingScreenState();
}

class _HereMapsTrackingScreenState extends State<HereMapsTrackingScreen> {
  late WebViewController _controller;
  bool _isLoading = true;
  String _error = '';
  RouteDisplayResponse? _routeData;
  Timer? _updateTimer;
  bool _isInfoPanelExpanded = true;

  @override
  void initState() {
    super.initState();
    _initializeWebView();
    _loadRouteData();
    _startPeriodicUpdates();
  }

  @override
  void dispose() {
    _updateTimer?.cancel();
    super.dispose();
  }

  void _initializeWebView() {
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (String url) {
            print('Page started loading: $url');
          },
          onPageFinished: (String url) {
            print('Page finished loading: $url');
            setState(() {
              _isLoading = false;
            });
          },
          onWebResourceError: (WebResourceError error) {
            print('WebView error: ${error.description}');
            setState(() {
              _error = 'Failed to load map: ${error.description}';
              _isLoading = false;
            });
          },
        ),
      );
  }

  Future<void> _loadRouteData() async {
    try {
      setState(() {
        _isLoading = true;
        _error = '';
      });

      print('Loading route data for order ${widget.order.id}');
      print('Order status: ${widget.order.status}');
      print('Order has driver location: ${widget.order.driverLatitude != null && widget.order.driverLongitude != null}');
      print('Order has customer location: ${widget.order.customerLatitude != null && widget.order.customerLongitude != null}');

      // Try to get route data from API
      try {
        final routeData = await ApiService.getDeliveryRoute(widget.order.id);
        print('Successfully got route data from API');
        setState(() {
          _routeData = routeData;
          _isLoading = false;
        });
      } catch (apiError) {
        print('API route failed, using order data: $apiError');
        // Fallback to order data if API fails
        _createFallbackRouteData();
        setState(() {
          _isLoading = false;
        });
      }

      await _loadMap();
    } catch (e) {
      print('Error loading route data: $e');
      setState(() {
        _error = 'Failed to load route data: $e';
        _isLoading = false;
      });
    }
  }

  void _createFallbackRouteData() {
    // Create fallback route data from order information
    if (widget.order.customerLatitude != null && 
        widget.order.customerLongitude != null) {
      
      // Use restaurant location as fallback if driver location is not available
      double driverLat = widget.order.driverLatitude ?? -26.2041; // Johannesburg coordinates
      double driverLng = widget.order.driverLongitude ?? 28.0473;
      
      _routeData = RouteDisplayResponse(
        orderId: widget.order.id,
        status: widget.order.status,
        driverLatitude: driverLat,
        driverLongitude: driverLng,
        customerLatitude: widget.order.customerLatitude!,
        customerLongitude: widget.order.customerLongitude!,
        distanceKm: widget.order.estimatedDistanceKm ?? 0.0,
        durationMinutes: widget.order.estimatedDeliveryTimeMinutes ?? 0,
        routeGeometry: '',
        steps: [],
        lastUpdated: widget.order.updatedAt ?? widget.order.createdAt,
      );
    } else {
      throw Exception('Order missing customer location data');
    }
  }

  Future<void> _loadMap() async {
    print('_loadMap called');
    
    // First try a simple test to see if HERE Maps loads at all
    final testHtml = '''
<!DOCTYPE html>
<html>
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>HERE Maps Test</title>
    <link rel="stylesheet" type="text/css" href="https://js.api.here.com/v3/3.1/mapsjs-ui.css" />
    <script type="text/javascript" src="https://js.api.here.com/v3/3.1/mapsjs-core.js"></script>
    <script type="text/javascript" src="https://js.api.here.com/v3/3.1/mapsjs-service.js"></script>
    <script type="text/javascript" src="https://js.api.here.com/v3/3.1/mapsjs-ui.js"></script>
    <script type="text/javascript" src="https://js.api.here.com/v3/3.1/mapsjs-mapevents.js"></script>
    <style>
        body, html { margin: 0; padding: 0; height: 100%; }
        #mapContainer { height: 100vh; width: 100%; }
        .error { padding: 20px; color: red; text-align: center; }
    </style>
</head>
<body>
    <div id="mapContainer"></div>
    <script>
        console.log('Starting HERE Maps test...');
        
        try {
            if (typeof H === 'undefined') {
                throw new Error('HERE Maps API not loaded');
            }
            
            var platform = new H.service.Platform({
                'apikey': '1JrBkW50_eiesRL8FkYpr5BZ4goYDz46ua6K5iqLOEc'
            });
            
            var defaultLayers = platform.createDefaultLayers();
            
            var map = new H.Map(
                document.getElementById('mapContainer'),
                defaultLayers.vector.normal.map,
                {
                    zoom: 15,
                    center: { lat: -25.7486, lng: 28.10615 }
                }
            );
            
            var mapEvents = new H.mapevents.MapEvents(map);
            var behavior = new H.mapevents.Behavior(mapEvents);
            var ui = H.ui.UI.createDefault(map, defaultLayers);
            
            console.log('HERE Maps test successful!');
            
        } catch (error) {
            console.error('HERE Maps test failed:', error);
            document.getElementById('mapContainer').innerHTML = '<div class="error">HERE Maps Error: ' + error.message + '</div>';
        }
    </script>
</body>
</html>
    ''';
    
    print('Loading HERE Maps test...');
    try {
      await _controller.loadHtmlString(testHtml);
      print('HERE Maps test loaded');
      
      // Wait 3 seconds then load the full map
      await Future.delayed(const Duration(seconds: 3));
      
      final htmlContent = _generateMapHTML();
      print('Generated map HTML length: ${htmlContent.length}');
      
      await _controller.loadHtmlString(htmlContent);
      print('Full map HTML loaded successfully');
    } catch (e) {
      print('Error loading HTML: $e');
      setState(() {
        _error = 'Failed to load map: $e';
        _isLoading = false;
      });
    }
  }

  void _startPeriodicUpdates() {
    // Disable automatic updates for now to prevent constant reloading
    // _updateTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
    //   _loadRouteData();
    // });
  }

  String _generateMapHTML() {
    if (_routeData == null) {
      print('Route data is null, generating empty HTML');
      return '''
<!DOCTYPE html>
<html>
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Order Tracking - No Data</title>
    <style>
        body { 
            margin: 0; 
            padding: 20px; 
            font-family: Arial, sans-serif; 
            background: #f0f0f0;
            display: flex;
            align-items: center;
            justify-content: center;
            height: 100vh;
        }
        .error-container {
            text-align: center;
            background: white;
            padding: 20px;
            border-radius: 10px;
            box-shadow: 0 2px 10px rgba(0,0,0,0.1);
        }
    </style>
</head>
<body>
    <div class="error-container">
        <h2>No Route Data Available</h2>
        <p>Unable to load tracking information for this order.</p>
    </div>
</body>
</html>
      ''';
    }

    print('Generating map HTML with route data');
    return '''
<!DOCTYPE html>
<html>
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Order Tracking</title>
    <link rel="stylesheet" type="text/css" href="https://js.api.here.com/v3/3.1/mapsjs-ui.css" />
    <script type="text/javascript" src="https://js.api.here.com/v3/3.1/mapsjs-core.js"></script>
    <script type="text/javascript" src="https://js.api.here.com/v3/3.1/mapsjs-service.js"></script>
    <script type="text/javascript" src="https://js.api.here.com/v3/3.1/mapsjs-ui.js"></script>
    <script type="text/javascript" src="https://js.api.here.com/v3/3.1/mapsjs-mapevents.js"></script>
    <style>
        body, html {
            margin: 0;
            padding: 0;
            height: 100%;
            font-family: Arial, sans-serif;
        }
        #mapContainer {
            height: 100vh;
            width: 100%;
        }
    </style>
</head>
<body>
     <div id="mapContainer"></div>

    <script>
        console.log('Starting map initialization...');
        
        // Wait for the page to load completely
        window.addEventListener('load', function() {
            console.log('Page loaded, initializing map...');
            
            try {
                // Check if HERE Maps API is loaded
                if (typeof H === 'undefined') {
                    console.error('HERE Maps API not loaded');
                    document.getElementById('mapContainer').innerHTML = '<div style="padding: 20px; text-align: center; color: red;">HERE Maps API failed to load</div>';
                    return;
                }
                
                console.log('HERE Maps API loaded successfully');
                
                // Initialize the platform object:
                var platform = new H.service.Platform({
                    'apikey': '1JrBkW50_eiesRL8FkYpr5BZ4goYDz46ua6K5iqLOEc'
                });
                console.log('Platform initialized');

                // Obtain the default map types from the platform object:
                var defaultLayers = platform.createDefaultLayers();
                console.log('Default layers created');

                 // Instantiate (and display) a map object:
                 var map = new H.Map(
                     document.getElementById('mapContainer'),
                     defaultLayers.vector.normal.map,
                     {
                         zoom: 15,
                         center: { lat: ${_routeData!.customerLatitude}, lng: ${_routeData!.customerLongitude} }
                     });
                 console.log('Map created');
                 
                 // Add event listener for when map is ready
                 map.addEventListener('mapviewchangeend', function() {
                     console.log('Map tiles loaded successfully');
                 });

                // Add the basic map events with zoom support:
                var mapEvents = new H.mapevents.MapEvents(map);
                var behavior = new H.mapevents.Behavior(mapEvents, {
                    // Enable two-finger zoom
                    zoom: true,
                    // Enable pan
                    pan: true,
                    // Enable rotation
                    rotate: true,
                    // Enable tilt
                    tilt: true,
                    // Enable keyboard navigation
                    keyboard: true,
                    // Enable double-click zoom
                    doubleClickZoom: true,
                    // Enable mouse wheel zoom
                    mouseWheelZoom: true
                });
                console.log('Map events added with zoom support');

                 // Create the default UI components with zoom controls
                 var ui = H.ui.UI.createDefault(map, defaultLayers, 'en-US', {
                     // Enable zoom controls
                     zoom: 'visible',
                     // Enable map type selector
                     mapTypeSelector: 'visible',
                     // Enable scale bar
                     scalebar: 'visible'
                 });
                 console.log('UI created with zoom controls');

                 // Add markers
                 console.log('Adding markers...');
                var driverMarker = new H.map.Marker({
                    lat: ${_routeData!.driverLatitude},
                    lng: ${_routeData!.driverLongitude}
                });
                driverMarker.setIcon(new H.map.Icon('data:image/svg+xml;charset=utf-8,<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32" viewBox="0 0 32 32"><circle cx="16" cy="16" r="12" fill="%23ff6b35"/><text x="16" y="20" text-anchor="middle" fill="white" font-size="16" font-family="Arial">🛵</text></svg>'));
                map.addObject(driverMarker);
                console.log('Driver marker added');

                var customerMarker = new H.map.Marker({
                    lat: ${_routeData!.customerLatitude},
                    lng: ${_routeData!.customerLongitude}
                });
                customerMarker.setIcon(new H.map.Icon('data:image/svg+xml;charset=utf-8,<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32" viewBox="0 0 32 32"><circle cx="16" cy="16" r="12" fill="%23007bff"/><text x="16" y="20" text-anchor="middle" fill="white" font-size="16" font-family="Arial">🏠</text></svg>'));
                map.addObject(customerMarker);
                console.log('Customer marker added');

                 // Add route line
                 console.log('Adding route line...');
                 console.log('Route geometry: "${_routeData!.routeGeometry}"');
                 
                 var routeLine;
                 if ('${_routeData!.routeGeometry}'.trim() !== '') {
                     try {
                         // Try to use the route geometry from backend
                         var linestring = H.geo.LineString.fromFlexiblePolyline('${_routeData!.routeGeometry}');
                         routeLine = new H.map.Polyline(linestring, {
                             style: {
                                 lineWidth: 4,
                                 strokeColor: '#ff6b35',
                                 lineDash: [5, 5]
                             }
                         });
                         console.log('Route line created from geometry');
                     } catch (e) {
                         console.log('Failed to parse route geometry, using straight line: ' + e.message);
                         // Fallback to straight line
                         routeLine = new H.map.Polyline([
                             { lat: ${_routeData!.driverLatitude}, lng: ${_routeData!.driverLongitude} },
                             { lat: ${_routeData!.customerLatitude}, lng: ${_routeData!.customerLongitude} }
                         ], {
                             style: {
                                 lineWidth: 4,
                                 strokeColor: '#ff6b35',
                                 lineDash: [5, 5]
                             }
                         });
                         console.log('Route line created as straight line');
                     }
                 } else {
                     // No route geometry, create straight line
                     routeLine = new H.map.Polyline([
                         { lat: ${_routeData!.driverLatitude}, lng: ${_routeData!.driverLongitude} },
                         { lat: ${_routeData!.customerLatitude}, lng: ${_routeData!.customerLongitude} }
                     ], {
                         style: {
                             lineWidth: 4,
                             strokeColor: '#ff6b35',
                             lineDash: [5, 5]
                         }
                     });
                     console.log('Route line created as straight line (no geometry)');
                 }
                 
                 map.addObject(routeLine);
                 console.log('Route line added to map');

                // Fit map to show both markers
                console.log('Fitting map to markers...');
                var bounds = new H.geo.Rect(
                    Math.min(${_routeData!.driverLatitude}, ${_routeData!.customerLatitude}),
                    Math.min(${_routeData!.driverLongitude}, ${_routeData!.customerLongitude}),
                    Math.max(${_routeData!.driverLatitude}, ${_routeData!.customerLatitude}),
                    Math.max(${_routeData!.driverLongitude}, ${_routeData!.customerLongitude})
                );
                map.getViewModel().setLookAtData({
                    bounds: bounds,
                    tilt: 0
                });
                console.log('Map fitted to bounds');

                // Add info windows
                driverMarker.addEventListener('tap', function() {
                    var infoBubble = new H.ui.InfoBubble(
                        { lat: ${_routeData!.driverLatitude}, lng: ${_routeData!.driverLongitude} },
                        { content: 'Driver Location' }
                    );
                    ui.addBubble(infoBubble);
                });

                customerMarker.addEventListener('tap', function() {
                    var infoBubble = new H.ui.InfoBubble(
                        { lat: ${_routeData!.customerLatitude}, lng: ${_routeData!.customerLongitude} },
                        { content: 'Delivery Address' }
                    );
                    ui.addBubble(infoBubble);
                });
                
                 console.log('Map initialization completed successfully!');
                 
             } catch (error) {
                 console.error('Error initializing map:', error);
                 document.getElementById('mapContainer').innerHTML = '<div style="padding: 20px; text-align: center; color: red;">Error loading map: ' + error.message + '</div>';
             }
         });
    </script>
</body>
</html>
    ''';
  }

  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);
    
    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else {
      return '${difference.inDays}d ago';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Order #${widget.order.id}'),
        backgroundColor: AppColors.peach,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const FaIcon(FontAwesomeIcons.arrowsRotate),
            onPressed: _loadRouteData,
          ),
        ],
      ),
      body: Stack(
        children: [
          _buildBody(),
          if (_routeData != null) _buildCollapsibleInfoPanel(),
        ],
      ),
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
              'Failed to load map',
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
              onPressed: _loadRouteData,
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

    return WebViewWidget(controller: _controller);
  }

  Widget _buildCollapsibleInfoPanel() {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        height: _isInfoPanelExpanded ? 200 : 60,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 10,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Column(
            children: [
              // Drag handle and toggle button
              GestureDetector(
                onTap: () {
                  setState(() {
                    _isInfoPanelExpanded = !_isInfoPanelExpanded;
                  });
                },
                child: Container(
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        'Order #${_routeData!.orderId}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      FaIcon(
                        _isInfoPanelExpanded 
                            ? FontAwesomeIcons.chevronDown 
                            : FontAwesomeIcons.chevronUp,
                        size: 16,
                        color: Colors.grey[600],
                      ),
                    ],
                  ),
                ),
              ),
              
              // Expanded content
              if (_isInfoPanelExpanded) ...[
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      children: [
                        // Status badge
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: _getStatusColor(_routeData!.status),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _routeData!.status.value,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        
                        // Info rows
                        Row(
                          children: [
                            _buildInfoItem(
                              FontAwesomeIcons.motorcycle,
                              'Distance',
                              '${_routeData!.distanceKm.toStringAsFixed(1)} km',
                            ),
                            const SizedBox(width: 16),
                            _buildInfoItem(
                              FontAwesomeIcons.solidClock,
                              'ETA',
                              '${_routeData!.durationMinutes} min',
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        
                        Row(
                          children: [
                            _buildInfoItem(
                              FontAwesomeIcons.arrowsRotate,
                              'Last Update',
                              _formatDateTime(_routeData!.lastUpdated),
                            ),
                            const Spacer(),
                            // Refresh button
                            IconButton(
                              onPressed: _loadRouteData,
                              icon: const FaIcon(FontAwesomeIcons.arrowsRotate),
                              style: IconButton.styleFrom(
                                backgroundColor: AppColors.peach.withOpacity(0.1),
                                foregroundColor: AppColors.peach,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoItem(IconData icon, String label, String value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              FaIcon(icon, size: 16, color: AppColors.peach),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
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
}
