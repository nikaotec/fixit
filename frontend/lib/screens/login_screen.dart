import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../providers/user_provider.dart';
import '../theme/app_typography.dart';
import 'package:go_router/go_router.dart';
import 'registration_screen.dart';

/// Fixit Login Screen
/// Responsive login screen that adapts to all screen sizes
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _isGoogleLoading = false;
  bool _obscurePassword = true;

  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeIn),
    );
    _fadeController.forward();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isLoading = true);

    final success = await Provider.of<UserProvider>(
      context,
      listen: false,
    ).login(_emailController.text, _passwordController.text);

    if (!mounted) return;

    setState(() => _isLoading = false);

    if (success) {
      debugPrint('✅ Login successful');
      context.go('/');
    } else {
      final l10n = AppLocalizations.of(context)!;
      final errorMessage = l10n.loginFailed;
      debugPrint('❌ Login error: $errorMessage');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMessage),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _handleGoogleSignIn() async {
    setState(() => _isGoogleLoading = true);

    final result = await Provider.of<UserProvider>(
      context,
      listen: false,
    ).signInWithGoogle();

    if (!mounted) return;

    setState(() => _isGoogleLoading = false);

    if (result['success']) {
      final successMessage = result['message'];
      debugPrint('✅ Google Sign-In successful: $successMessage');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(successMessage),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
      context.go('/');
    } else {
      final errorMessage = result['message'];
      debugPrint('❌ Google Sign-In error: $errorMessage');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMessage),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final size = MediaQuery.of(context).size;
    final isSmallScreen = size.width < 600;
    const bgColor = Color(0xFF0D0D0D); // True black

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(
                    child: Column(
                      children: [
                        // Header with language button
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: IconButton(
                              onPressed: () {
                                _showLanguageSelector(context);
                              },
                              icon: const Icon(Icons.language),
                              color: const Color(0xFFFF6D00),
                              tooltip: l10n.languageLabel,
                            ),
                          ),
                        ),

                        // Main content
                        Expanded(
                          child: Center(
                            child: Container(
                              width: 480,
                              padding: EdgeInsets.symmetric(
                                horizontal: isSmallScreen ? 24 : 32,
                                vertical: 32,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF141414),
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.1),
                                  width: 1,
                                ),
                              ),
                              child: Form(
                                key: _formKey,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    // Logo and branding
                                    _buildBranding(),

                                    SizedBox(height: isSmallScreen ? 40 : 48),

                                    // Email field
                                    _buildEmailField(l10n),

                                    const SizedBox(height: 16),

                                    // Password field
                                    _buildPasswordField(l10n),

                                    const SizedBox(height: 24),

                                    // Login button
                                    _buildLoginButton(l10n),

                                    const SizedBox(height: 24),

                                    // Divider with "OR"
                                    _buildDivider(),

                                    const SizedBox(height: 24),

                                    // Google Sign-In button
                                    _buildGoogleButton(),

                                    SizedBox(height: isSmallScreen ? 32 : 40),

                                    // Sign up link
                                    _buildSignUpLink(l10n),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),

                        // Bottom indicator (iOS style)
                        const SizedBox(height: 16),
                        _buildBottomIndicator(),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildBranding() {
    return Column(
      children: [
        // Logo container
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: const Color(0xFF0D0D0D),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFFF6D00).withValues(alpha: 0.5)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFFF6D00).withValues(alpha: 0.3),
                blurRadius: 15,
                spreadRadius: 2,
              ),
            ],
          ),
          child: const Icon(Icons.build, size: 40, color: Color(0xFFFF6D00)),
        ),

        const SizedBox(height: 16),

        // App name
        Text(
          'Fixit',
          style: AppTypography.headline1.copyWith(
            fontSize: 32,
            color: Colors.white,
          ),
        ),

        const SizedBox(height: 8),

        // Tagline
        Text(
          AppLocalizations.of(context)!.appTagline,
          style: AppTypography.bodyText.copyWith(
            color: Colors.grey[400],
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  InputDecoration _getInputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.grey),
      filled: true,
      fillColor: const Color(0xFF141414), // Dark charcoal background
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF2A2A2A)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF2A2A2A)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFFF6D00)), // Orange focus border
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.red),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.red),
      ),
    );
  }

  Widget _buildEmailField(AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.emailLabel,
          style: AppTypography.label.copyWith(color: Colors.white),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _emailController,
          style: const TextStyle(color: Colors.white),
          keyboardType: TextInputType.emailAddress,
          decoration: _getInputDecoration(l10n.emailHintLogin),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return l10n.emailRequired;
            }
            if (!value.contains('@')) {
              return l10n.emailInvalid;
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildPasswordField(AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              l10n.passwordLabel,
              style: AppTypography.label.copyWith(color: Colors.white),
            ),
            TextButton(
              onPressed: () {
                _showForgotPassword(context);
              },
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 0),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                l10n.forgotPassword,
                style: AppTypography.captionSmall.copyWith(
                  color: Colors.grey, // Gray text for forgot password
                  fontWeight: AppTypography.semiBold,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _passwordController,
          obscureText: _obscurePassword,
          style: const TextStyle(color: Colors.white),
          decoration: _getInputDecoration('••••••••').copyWith(
            suffixIcon: IconButton(
              icon: Icon(
                _obscurePassword ? Icons.visibility : Icons.visibility_off,
                color: Colors.grey,
              ),
              onPressed: () {
                setState(() {
                  _obscurePassword = !_obscurePassword;
                });
              },
            ),
          ),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return l10n.passwordRequired;
            }
            if (value.length < 6) {
              return l10n.passwordMin6;
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildLoginButton(AppLocalizations l10n) {
    return SizedBox(
      height: 56,
      child: ElevatedButton(
        onPressed: _isLoading ? () {} : _submit,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFFF6D00), // Solid orange
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28), // Pill shape
          ),
        ),
        child: _isLoading
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.black),
                ),
              )
            : Text(
                l10n.loginButton,
                style: AppTypography.button.copyWith(
                  fontSize: 18,
                  letterSpacing: 0.5,
                  color: Colors.black, // Dark text
                  fontWeight: FontWeight.bold,
                ),
              ),
      ),
    );
  }

  Widget _buildDivider() {
    final l10n = AppLocalizations.of(context)!;
    return Row(
      children: [
        const Expanded(
          child: Divider(
            color: Color(0xFF2A2A2A),
            thickness: 1,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            l10n.orDivider.toUpperCase(),
            style: AppTypography.caption.copyWith(
              color: Colors.grey,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const Expanded(
          child: Divider(
            color: Color(0xFF2A2A2A),
            thickness: 1,
          ),
        ),
      ],
    );
  }

  Widget _buildGoogleButton() {
    return SizedBox(
      height: 56,
      child: InkWell(
        onTap: _isGoogleLoading || _isLoading ? () {} : _handleGoogleSignIn,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFF141414), // Glass card style background
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.1)), // White borders
          ),
          child: _isGoogleLoading
              ? const Center(
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFFF6D00)),
                    ),
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildGoogleLogo(),
                    const SizedBox(width: 12),
                    Text(
                      AppLocalizations.of(context)!.continueWithGoogle,
                      style: AppTypography.button.copyWith(
                        fontSize: 16,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildGoogleLogo() {
    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(4),
      ),
      child: const Center(
        child: Text(
          'G',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFF4285F4), // Google Blue
            fontFamily: 'Product Sans',
          ),
        ),
      ),
    );
  }

  Widget _buildSignUpLink(AppLocalizations l10n) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          l10n.noAccountQuestion,
          style: AppTypography.bodyText.copyWith(
            color: Colors.grey,
          ),
        ),
        TextButton(
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => const RegistrationScreen(),
              ),
            );
          },
          style: TextButton.styleFrom(
            padding: EdgeInsets.zero,
            minimumSize: const Size(0, 0),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text(
            l10n.createAccount,
            style: AppTypography.bodyText.copyWith(
              color: const Color(0xFFFF6D00), // Orange text
              fontWeight: AppTypography.bold,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBottomIndicator() {
    return Container(
      width: 128,
      height: 6,
      decoration: BoxDecoration(
        color: const Color(0xFF2A2A2A),
        borderRadius: BorderRadius.circular(999),
      ),
    );
  }

  void _showLanguageSelector(BuildContext context) {
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    final l10n = AppLocalizations.of(context)!;
    final languages = [
      {'code': 'en', 'label': '🇺🇸 ${l10n.englishLabel} (US)'},
      {'code': 'pt', 'label': '🇧🇷 ${l10n.portugueseLabel} (BR)'},
      {'code': 'es', 'label': '🇪🇸 Español'},
      {'code': 'fr', 'label': '🇫🇷 Français'},
      {'code': 'it', 'label': '🇮🇹 Italiano'},
      {'code': 'de', 'label': '🇩🇪 Deutsch'},
      {'code': 'zh', 'label': '🇨🇳 简体中文'},
      {'code': 'ko', 'label': '🇰🇷 한국어'},
      {'code': 'ja', 'label': '🇯🇵 日本語'},
      {'code': 'hi', 'label': '🇮🇳 हिन्दी'},
      {'code': 'th', 'label': '🇹🇭 ไทย'},
      {'code': 'fil', 'label': '🇵🇭 Filipino'},
    ];
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF141414),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: languages.map((lang) {
                return ListTile(
                  leading: const Icon(Icons.language, color: Colors.white),
                  title: Text(lang['label']!, style: const TextStyle(color: Colors.white)),
                  onTap: () {
                    userProvider.setLocale(Locale(lang['code']!));
                    Navigator.pop(context);
                  },
                );
              }).toList(),
            ),
          ),
        );
      },
    );
  }

  void _showForgotPassword(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF141414),
        title: Text(l10n.forgotPasswordTitle, style: const TextStyle(color: Colors.white)),
        content: Text(l10n.forgotPasswordBody, style: const TextStyle(color: Colors.grey)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.ok, style: const TextStyle(color: Color(0xFFFF6D00))),
          ),
        ],
      ),
    );
  }
}
