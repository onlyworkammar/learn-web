import 'package:flutter/material.dart';
import '../api_client.dart';

class AuthProvider extends ChangeNotifier {
  bool _isAuthenticated = false;
  bool _isLoading = false;
  String? _error;
  String? _phoneNumber;

  bool get isAuthenticated => _isAuthenticated;
  bool get isLoading => _isLoading;
  String? get error => _error;
  String? get phoneNumber => _phoneNumber;

  Future<void> checkSavedAuth() async {
    await ApiClient.init();
    // In a production app, we would validate the token.
    // For this dashboard, if a token exists we auto-authenticate.
  }

  Future<bool> login(String phone, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final success = await ApiClient.login(phone, password);
    _isLoading = false;
    if (success) {
      _isAuthenticated = true;
      _phoneNumber = phone;
    } else {
      _error = "Invalid phone number or password.";
    }
    notifyListeners();
    return success;
  }

  Future<bool> register(String phone, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final success = await ApiClient.register(phone, password);
    _isLoading = false;
    if (!success) {
      _error = "Registration failed. Phone number might be already registered.";
    }
    notifyListeners();
    return success;
  }

  Future<void> logout() async {
    await ApiClient.logout();
    _isAuthenticated = false;
    _phoneNumber = null;
    notifyListeners();
  }
}
