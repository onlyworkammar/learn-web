import 'package:flutter/material.dart';
import '../api_client.dart';
import '../models.dart';

class AnalyticsProvider extends ChangeNotifier {
  TokenUsageSummary? _summary;
  bool _isLoading = false;

  TokenUsageSummary? get summary => _summary;
  bool get isLoading => _isLoading;

  Future<void> loadUsage() async {
    _isLoading = true;
    notifyListeners();

    _summary = await ApiClient.fetchTokenUsage();
    _isLoading = false;
    notifyListeners();
  }

  Future<bool> clearUsage() async {
    _isLoading = true;
    notifyListeners();

    final success = await ApiClient.clearTokenUsage();
    if (success) {
      // Refresh the usage summary (which will be 0 on backend side now).
      _summary = await ApiClient.fetchTokenUsage();
    }
    
    _isLoading = false;
    notifyListeners();
    return success;
  }
}
