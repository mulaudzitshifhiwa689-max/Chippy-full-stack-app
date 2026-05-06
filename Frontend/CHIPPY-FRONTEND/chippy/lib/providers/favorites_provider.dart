import 'package:flutter/material.dart';
import '../models/favorites_models.dart';
import '../services/api_service.dart';

class FavoritesProvider extends ChangeNotifier {
  final Set<int> _favoriteItemIds = {};
  bool _isLoading = false;
  String? _error;

  Set<int> get favoriteItemIds => _favoriteItemIds;
  bool get isLoading => _isLoading;
  String? get error => _error;

  bool isFavorite(int menuItemId) {
    return _favoriteItemIds.contains(menuItemId);
  }

  Future<void> loadFavorites() async {
    _setLoading(true);
    _clearError();

    try {
      final response = await ApiService.getFavorites();
      _favoriteItemIds.clear();
      _favoriteItemIds.addAll(response.items.map((item) => item.menuItemId));
      notifyListeners();
    } catch (e) {
      _setError('Failed to load favorites: $e');
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> toggleFavorite(int menuItemId) async {
    try {
      final isCurrentlyFavorite = _favoriteItemIds.contains(menuItemId);
      
      if (isCurrentlyFavorite) {
        // Remove from favorites
        await ApiService.removeFromFavorites(
          RemoveFromFavoritesRequest(menuItemId: menuItemId),
        );
        _favoriteItemIds.remove(menuItemId);
      } else {
        // Add to favorites
        await ApiService.addToFavorites(
          AddToFavoritesRequest(menuItemId: menuItemId),
        );
        _favoriteItemIds.add(menuItemId);
      }
      
      notifyListeners();
      return !isCurrentlyFavorite; // Return new favorite status
    } catch (e) {
      _setError('Failed to toggle favorite: $e');
      return _favoriteItemIds.contains(menuItemId); // Return current status on error
    }
  }

  Future<void> checkFavoriteStatus(int menuItemId) async {
    try {
      final status = await ApiService.getFavoriteStatus(menuItemId);
      if (status.isFavourite && !_favoriteItemIds.contains(menuItemId)) {
        _favoriteItemIds.add(menuItemId);
        notifyListeners();
      } else if (!status.isFavourite && _favoriteItemIds.contains(menuItemId)) {
        _favoriteItemIds.remove(menuItemId);
        notifyListeners();
      }
    } catch (e) {
      // Silently fail for status checks
      print('Failed to check favorite status: $e');
    }
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String error) {
    _error = error;
    notifyListeners();
  }

  void _clearError() {
    _error = null;
  }
}
