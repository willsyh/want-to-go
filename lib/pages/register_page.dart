import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';

// ─── Gender enum ──────────────────────────────────────────────────────────────
/// Prepared for future business-logic: Male users can see budget information,
/// Female users cannot. The value is captured here but not yet used.
enum Gender { male, female }

// ─── RegisterPage ─────────────────────────────────────────────────────────────
class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();

  // Controllers
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  // UI state
  Gender? _selectedGender;
  bool _showPassword = false;
  bool _showConfirmPassword = false;
  bool _isLoading = false;

  /// Errors are only shown after the first submit attempt, so typing in one
  /// field doesn't flag the other fields the user hasn't reached yet.
  bool _submitAttempted = false;

  /// Inline error message shown beneath the Gender selector.
  /// SegmentedButton is not a FormField, so we manage its error state manually.
  String? _genderError;

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  /// Called when the Register button is tapped.
  /// Validates all fields, calls [AuthService.register], then navigates
  /// to LoginPage on success or shows an error SnackBar on failure.
  Future<void> _onRegister() async {
    if (!_submitAttempted) setState(() => _submitAttempted = true);
    // Validate gender separately (SegmentedButton is not a FormField).
    final genderError = _selectedGender == null ? 'Please select your gender' : null;
    setState(() => _genderError = genderError);

    // Validate all TextFormField widgets.
    final textFieldsValid = _formKey.currentState!.validate();

    if (!textFieldsValid || genderError != null) return;

    setState(() => _isLoading = true);

    try {
      await AuthService.register(
        fullName: _fullNameController.text.trim(),
        gender: _selectedGender!.name, // 'male' or 'female'
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Account created successfully! Please log in.'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Color(0xFF2E7D32), // success green
        ),
      );

      Navigator.pushReplacementNamed(context, '/login');
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(friendlyAuthError(error)),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Form(
            key: _formKey,
            autovalidateMode: _submitAttempted
                ? AutovalidateMode.onUserInteraction
                : AutovalidateMode.disabled,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ── App title ───────────────────────────────────────────────
                const _AppTitle(),
                const SizedBox(height: 8),
                _SubTitle(),
                const SizedBox(height: 32),

                // ── Full Name ───────────────────────────────────────────────
                _FormTextField(
                  controller: _fullNameController,
                  label: 'Full Name',
                  hint: 'e.g. Jane Doe',
                  prefixIcon: Icons.person_outline_rounded,
                  keyboardType: TextInputType.name,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Full name is required';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // ── Gender ──────────────────────────────────────────────────
                _GenderSelector(
                  selected: _selectedGender,
                  errorText: _genderError,
                  onChanged: (g) {
                    setState(() {
                      _selectedGender = g;
                      _genderError = null; // clear error on selection
                    });
                  },
                ),
                const SizedBox(height: 16),

                // ── Email ───────────────────────────────────────────────────
                _FormTextField(
                  controller: _emailController,
                  label: 'Email',
                  hint: 'you@example.com',
                  prefixIcon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Email is required';
                    }
                    if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value.trim())) {
                      return 'Enter a valid email address';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // ── Password ────────────────────────────────────────────────
                _FormTextField(
                  controller: _passwordController,
                  label: 'Password',
                  hint: 'Minimum 6 characters',
                  prefixIcon: Icons.lock_outline_rounded,
                  obscureText: !_showPassword,
                  textInputAction: TextInputAction.next,
                  suffixIcon: _PasswordToggle(
                    isVisible: _showPassword,
                    onTap: () => setState(() => _showPassword = !_showPassword),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Password is required';
                    }
                    if (value.length < 6) {
                      return 'Password must be at least 6 characters';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // ── Confirm Password ────────────────────────────────────────
                _FormTextField(
                  controller: _confirmPasswordController,
                  label: 'Confirm Password',
                  hint: 'Re-enter your password',
                  prefixIcon: Icons.lock_outline_rounded,
                  obscureText: !_showConfirmPassword,
                  textInputAction: TextInputAction.done,
                  suffixIcon: _PasswordToggle(
                    isVisible: _showConfirmPassword,
                    onTap: () => setState(
                        () => _showConfirmPassword = !_showConfirmPassword),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Confirm password is required';
                    }
                    if (value != _passwordController.text) {
                      return 'Passwords do not match';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 28),

                // ── Register button ─────────────────────────────────────────
                ElevatedButton(
                  onPressed: _isLoading ? null : _onRegister,
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Register'),
                ),
                const SizedBox(height: 24),

                // ── Login link ──────────────────────────────────────────────
                _LoginLink(),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Extracted reusable widgets
// ─────────────────────────────────────────────────────────────────────────────

/// Application title displayed at the top of the page.
class _AppTitle extends StatelessWidget {
  const _AppTitle();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.place_rounded,
          color: AppColors.primary,
          size: 28,
        ),
        const SizedBox(width: 8),
        Text(
          'Want To Go',
          style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                color: AppColors.primary,
              ),
        ),
      ],
    );
  }
}

/// Subtitle / call-to-action under the app title.
class _SubTitle extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Text(
      'Create your account to start saving places',
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.bodyMedium,
    );
  }
}

/// A labelled [TextFormField] with consistent styling.
class _FormTextField extends StatelessWidget {
  const _FormTextField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.prefixIcon,
    required this.validator,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.textInputAction,
    this.obscureText = false,
    this.suffixIcon,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData prefixIcon;
  final String? Function(String?) validator;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final TextInputAction? textInputAction;
  final bool obscureText;
  final Widget? suffixIcon;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      textInputAction: textInputAction,
      obscureText: obscureText,
      validator: validator,
      style: Theme.of(context).textTheme.titleMedium,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(prefixIcon),
        suffixIcon: suffixIcon,
      ),
    );
  }
}

/// Segmented button for gender selection.
///
/// [errorText] is shown beneath the button when gender is required but not
/// selected. The selected value is surfaced to the parent for future use
/// (budget visibility is gated by gender in a later PBI – not implemented yet).
class _GenderSelector extends StatelessWidget {
  const _GenderSelector({
    required this.selected,
    required this.onChanged,
    this.errorText,
  });

  final Gender? selected;
  final ValueChanged<Gender> onChanged;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasError = errorText != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Label styled like an input field label
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            'Gender',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: isDark
                      ? AppColors.textSecondaryDark
                      : AppColors.textSecondaryLight,
                  fontSize: 14,
                ),
          ),
        ),

        SegmentedButton<Gender>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(
              value: Gender.male,
              icon: Icon(Icons.male_rounded, size: 18),
              label: Text('Male'),
            ),
            ButtonSegment(
              value: Gender.female,
              icon: Icon(Icons.female_rounded, size: 18),
              label: Text('Female'),
            ),
          ],
          selected: selected != null ? {selected!} : const {},
          emptySelectionAllowed: true,
          onSelectionChanged: (Set<Gender> newSelection) {
            if (newSelection.isNotEmpty) {
              onChanged(newSelection.first);
            }
          },
        ),

        // Inline error message matching TextFormField error style
        if (hasError)
          Padding(
            padding: const EdgeInsets.only(left: 12, top: 6),
            child: Text(
              errorText!,
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.error,
              ),
            ),
          ),
      ],
    );
  }
}

/// Show / hide password icon button.
class _PasswordToggle extends StatelessWidget {
  const _PasswordToggle({required this.isVisible, required this.onTap});

  final bool isVisible;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(
        isVisible ? Icons.visibility_outlined : Icons.visibility_off_outlined,
      ),
      onPressed: onTap,
      tooltip: isVisible ? 'Hide password' : 'Show password',
    );
  }
}

/// "Already have an account? Login" link.
class _LoginLink extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'Already have an account? ',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        GestureDetector(
          onTap: () => Navigator.pushReplacementNamed(context, '/login'),
          child: Text(
            'Login',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                  decoration: TextDecoration.underline,
                  decorationColor: AppColors.primary,
                ),
          ),
        ),
      ],
    );
  }
}
