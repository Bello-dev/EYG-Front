import 'package:flutter/foundation.dart';

import '../model/resource_model.dart';

/// Resources ViewModel
///
/// Manages educational resources state.
class ResourcesViewModel extends ChangeNotifier {
  bool _isLoading = false;
  String? _errorMessage;
  List<ResourceModel> _resources = [];
  ResourceModel? _selectedResource;
  String _searchQuery = '';
  ResourceCategory? _filterCategory;
  ResourceType? _filterType;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<ResourceModel> get resources => _filteredResources;
  ResourceModel? get selectedResource => _selectedResource;
  List<ResourceModel> get featuredResources =>
      _resources.where((r) => r.isFeatured).toList();

  List<ResourceModel> get _filteredResources {
    var result = _resources;
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      result = result.where((r) =>
          r.title.toLowerCase().contains(query) ||
          (r.description?.toLowerCase().contains(query) ?? false) ||
          r.tags.any((t) => t.toLowerCase().contains(query))).toList();
    }
    if (_filterCategory != null) {
      result = result.where((r) => r.category == _filterCategory).toList();
    }
    if (_filterType != null) {
      result = result.where((r) => r.type == _filterType).toList();
    }
    return result;
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setFilterCategory(ResourceCategory? category) {
    _filterCategory = category;
    notifyListeners();
  }

  void setFilterType(ResourceType? type) {
    _filterType = type;
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    _filterCategory = null;
    _filterType = null;
    notifyListeners();
  }

  Future<void> loadResources() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await Future.delayed(const Duration(seconds: 1));
      _resources = [];
    } catch (e) {
      _errorMessage = 'Failed to load resources';
    }

    _isLoading = false;
    notifyListeners();
  }

  void selectResource(ResourceModel resource) {
    _selectedResource = resource;
    notifyListeners();
  }

  void clearSelectedResource() {
    _selectedResource = null;
    notifyListeners();
  }

  @override
  void dispose() {
    super.dispose();
  }
}
