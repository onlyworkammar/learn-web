import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../theme.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isRegisterMode = false;

  @override
  void dispose() {
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() async {
    if (!_formKey.currentState!.validate()) return;
    
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final phone = _phoneController.text.trim();
    final pass = _passwordController.text.trim();

    bool success;
    if (_isRegisterMode) {
      success = await auth.register(phone, pass);
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Registration successful! Please login."),
            backgroundColor: AppTheme.successGreen,
          ),
        );
        setState(() {
          _isRegisterMode = false;
        });
      }
    } else {
      success = await auth.login(phone, pass);
      // Main dashboard shows automatically due to ChangeNotifier listener in main.dart
    }

    if (!success && auth.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(auth.error!),
          backgroundColor: AppTheme.errorRed,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final size = MediaQuery.of(context).size;
    final isDesktop = size.width > 600;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          color: AppTheme.darkBg,
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Decorative Glowing Background Blobs
            Positioned(
              top: -size.height * 0.2,
              left: -size.width * 0.1,
              child: Container(
                width: size.width * 0.5,
                height: size.height * 0.6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppTheme.accentViolet.withOpacity(0.08),
                ),
              ),
            ),
            Positioned(
              bottom: -size.height * 0.2,
              right: -size.width * 0.1,
              child: Container(
                width: size.width * 0.5,
                height: size.height * 0.6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppTheme.accentAzure.withOpacity(0.08),
                ),
              ),
            ),

            // Authentication Form Card
            SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Form(
                key: _formKey,
                child: Container(
                  width: isDesktop ? 420 : double.infinity,
                  padding: const EdgeInsets.all(32.0),
                  decoration: AppTheme.glassCardDecoration(
                    color: AppTheme.obsidianBg,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Header Icon & Logo
                      Center(
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: AppTheme.primaryGradient,
                          ),
                          child: const Icon(
                            Icons.auto_awesome_mosaic_rounded,
                            size: 36,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        _isRegisterMode ? "Create Account" : "Welcome Back",
                        style: Theme.of(context).textTheme.displayMedium,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _isRegisterMode 
                            ? "Sign up with your phone to start learning"
                            : "Enter credentials to access screenshot workspace",
                        style: Theme.of(context).textTheme.bodyMedium,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 32),

                      // Phone Field
                      TextFormField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: "Phone Number",
                          prefixIcon: Icon(Icons.phone_rounded, color: AppTheme.textMuted),
                        ),
                        validator: (v) {
                          if (v == null || v.isEmpty) return "Phone number is required";
                          return null;
                        },
                      ),
                      const SizedBox(height: 20),

                      // Password Field
                      TextFormField(
                        controller: _passwordController,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: "Password",
                          prefixIcon: Icon(Icons.lock_outline_rounded, color: AppTheme.textMuted),
                        ),
                        validator: (v) {
                          if (v == null || v.isEmpty) return "Password is required";
                          if (v.length < 4) return "Password must be at least 4 characters";
                          return null;
                        },
                      ),
                      const SizedBox(height: 32),

                      // Action Button
                      auth.isLoading
                          ? const Center(
                              child: CircularProgressIndicator(
                                valueColor: AlwaysStoppedAnimation<Color>(AppTheme.accentAzure),
                              ),
                            )
                          : Container(
                              height: 50,
                              decoration: BoxDecoration(
                                gradient: AppTheme.primaryGradient,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.transparent,
                                  shadowColor: Colors.transparent,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: _submit,
                                child: Text(
                                  _isRegisterMode ? "REGISTER" : "LOGIN",
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                    color: Colors.white,
                                    letterSpacing: 1.1,
                                  ),
                                ),
                              ),
                            ),
                      const SizedBox(height: 24),

                      // Toggle Register Mode
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _isRegisterMode = !_isRegisterMode;
                          });
                        },
                        child: Text(
                          _isRegisterMode
                              ? "Already have an account? Login here"
                              : "New here? Create an account",
                          style: const TextStyle(
                            color: AppTheme.accentAzure,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
