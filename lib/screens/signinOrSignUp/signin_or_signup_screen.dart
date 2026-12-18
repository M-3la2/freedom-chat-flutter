import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../components/primary_button.dart';
import '../../constants.dart';
import '../../models/app_state.dart';
import '../../services/firebase_chat_service.dart';
import '../../theme.dart';
import '../chats/chats_screen.dart';
import 'profile_setup_screen.dart';

class SigninOrSignupScreen extends StatefulWidget {
  const SigninOrSignupScreen({super.key});

  @override
  State<SigninOrSignupScreen> createState() => _SigninOrSignupScreenState();
}

class _SigninOrSignupScreenState extends State<SigninOrSignupScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isSignUp = false;
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  String? _authError;

  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  /// Generates a WhatsApp-style 4-digit OTP with 4 distinct digits (e.g. 4829)
  String _generateDistinct4DigitOtp() {
    final rng = Random.secure();
    final digits = List<int>.generate(10, (i) => i)..shuffle(rng);
    return digits.take(4).join();
  }

  Future<bool> _showPhoneOtpVerificationDialog(String phone) async {
    String currentOtp = _generateDistinct4DigitOtp();
    final controllers = List.generate(4, (_) => TextEditingController());
    final focusNodes = List.generate(4, (_) => FocusNode());
    String? otpError;
    int resendSeconds = 30;
    Timer? countdown;

    void startCountdown(void Function(void Function()) setDialogState) {
      countdown?.cancel();
      resendSeconds = 30;
      countdown = Timer.periodic(const Duration(seconds: 1), (t) {
        if (resendSeconds <= 1) {
          t.cancel();
          setDialogState(() => resendSeconds = 0);
        } else {
          setDialogState(() => resendSeconds--);
        }
      });
    }

    final verified = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) {
        bool timerStarted = false;
        return StatefulBuilder(
          builder: (dialogCtx, setDialogState) {
            if (!timerStarted) {
              timerStarted = true;
              startCountdown(setDialogState);
            }
            final colors = AppColors.of(dialogCtx);
            final formattedCode = currentOtp.split('').join(' ');

            void verifyNow() {
              final entered = controllers.map((c) => c.text.trim()).join();
              if (entered.length < 4) {
                setDialogState(
                  () => otpError = "Please enter all 4 verification digits.",
                );
                return;
              }
              if (entered != currentOtp) {
                setDialogState(
                  () => otpError = "Incorrect code. Check the SMS code above.",
                );
                return;
              }
              countdown?.cancel();
              Navigator.pop(dialogCtx, true);
            }

            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: const Row(
                children: [
                  Icon(Icons.sms_outlined, color: kPrimaryColor),
                  SizedBox(width: 8),
                  Text("Verify Phone Number"),
                ],
              ),
              content: SizedBox(
                width: 390,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Simulated WhatsApp SMS delivery banner
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: kAccentOnlineColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: kAccentOnlineColor.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.mark_chat_read_outlined,
                            color: kAccentOnlineColor,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "SMS sent to $phone",
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: kAccentOnlineColor,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  "Your Freedom Chat code is: $formattedCode",
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      "Enter the 4-digit verification code sent to $phone:",
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: colors.textMuted),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: List.generate(4, (i) {
                        return SizedBox(
                          width: 56,
                          child: TextField(
                            controller: controllers[i],
                            focusNode: focusNodes[i],
                            autofocus: i == 0,
                            textAlign: TextAlign.center,
                            keyboardType: TextInputType.number,
                            maxLength: 1,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                            ),
                            decoration: InputDecoration(
                              counterText: '',
                              contentPadding:
                                  const EdgeInsets.symmetric(vertical: 12),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onChanged: (val) {
                              setDialogState(() => otpError = null);
                              if (val.isNotEmpty && i < 3) {
                                focusNodes[i + 1].requestFocus();
                              } else if (val.isEmpty && i > 0) {
                                focusNodes[i - 1].requestFocus();
                              }
                            },
                            onSubmitted: (_) => verifyNow(),
                          ),
                        );
                      }),
                    ),
                    if (otpError != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        otpError!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: kErrorColor,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Center(
                      child: TextButton(
                        onPressed: resendSeconds > 0
                            ? null
                            : () {
                                setDialogState(() {
                                  currentOtp = _generateDistinct4DigitOtp();
                                  for (final c in controllers) {
                                    c.clear();
                                  }
                                  otpError = null;
                                });
                                focusNodes[0].requestFocus();
                                startCountdown(setDialogState);
                              },
                        child: Text(
                          resendSeconds > 0
                              ? "Resend code in ${resendSeconds}s"
                              : "Resend new 4-digit code",
                          style: const TextStyle(fontSize: 12.5),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    countdown?.cancel();
                    Navigator.pop(dialogCtx, false);
                  },
                  child: const Text("Cancel"),
                ),
                ElevatedButton.icon(
                  onPressed: verifyNow,
                  icon: const Icon(Icons.verified_outlined, size: 17),
                  label: const Text("Verify & Continue"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kPrimaryColor,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    countdown?.cancel();
    for (final c in controllers) {
      c.dispose();
    }
    for (final f in focusNodes) {
      f.dispose();
    }
    return verified == true;
  }

  void _switchMode(bool signUp) {
    if (_isSignUp == signUp) return;
    setState(() {
      _isSignUp = signUp;
      _authError = null;
    });
    _formKey.currentState?.reset();
  }

  void _fillDemoCredentials() {
    setState(() {
      _isSignUp = false;
      _authError = null;
      _emailController.text = "ahmed22@gmail.com";
      _passwordController.text = "222222";
    });
  }

  Future<void> _submit() async {
    if (_isLoading) return;
    setState(() => _authError = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (_isSignUp) {
      final phone = _phoneController.text.trim();
      final verified = await _showPhoneOtpVerificationDialog(phone);
      if (!mounted) return;
      if (!verified) return;
    }

    setState(() => _isLoading = true);
    String? error;
    if (_isSignUp) {
      error = await FirebaseChatService.signUp(
        name: _nameController.text,
        username: _usernameController.text,
        email: _emailController.text,
        password: _passwordController.text,
        phone: _phoneController.text,
      );
    } else {
      error = await FirebaseChatService.signIn(
        email: _emailController.text,
        password: _passwordController.text,
      );
    }

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (error != null) {
      setState(() => _authError = error);
      return;
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) =>
            _isSignUp ? const ProfileSetupScreen() : const ChatsScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(kSpaceLg),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Container(
                    padding: const EdgeInsets.all(kSpaceXl),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: colors.border),
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                color: kPrimaryColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const Icon(
                                Icons.forum_rounded,
                                color: kPrimaryColor,
                                size: 28,
                              ),
                            ),
                          ),
                          const SizedBox(height: kSpaceMd),
                          Text(
                            _isSignUp ? "Create Account" : "Welcome Back",
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.4,
                                ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _isSignUp
                                ? "Sign up to start messaging on Freedom Chat."
                                : "Sign in to continue to your conversations.",
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(color: colors.textMuted),
                          ),
                          const SizedBox(height: kSpaceLg),
                          // Segmented Sign In / Sign Up switcher
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: colors.surfaceMuted,
                              borderRadius: BorderRadius.circular(kRadiusMd),
                              border: Border.all(color: colors.border),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: _ModeTab(
                                    label: "Sign In",
                                    selected: !_isSignUp,
                                    onTap: () => _switchMode(false),
                                  ),
                                ),
                                Expanded(
                                  child: _ModeTab(
                                    label: "Sign Up",
                                    selected: _isSignUp,
                                    onTap: () => _switchMode(true),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: kSpaceLg),
                          if (_authError != null) ...[
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: kErrorColor.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(kRadiusMd),
                                border: Border.all(
                                  color: kErrorColor.withValues(alpha: 0.4),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.error_outline,
                                    color: kErrorColor,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _authError!,
                                      style: const TextStyle(
                                        color: kErrorColor,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: kSpaceMd),
                          ],
                          if (_isSignUp) ...[
                            TextFormField(
                              controller: _nameController,
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                labelText: "Full Name",
                                hintText: "e.g. Mohamed Alaa",
                                prefixIcon: Icon(Icons.person_outline),
                              ),
                              validator: (v) {
                                if (v == null || v.trim().length < 2) {
                                  return "Please enter your full name";
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _usernameController,
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                labelText: "Username",
                                hintText: "e.g. mohamed",
                                prefixIcon: Icon(Icons.alternate_email),
                              ),
                              validator: (v) {
                                if (v == null || v.trim().length < 2) {
                                  return "Please enter a username";
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _phoneController,
                              keyboardType: TextInputType.phone,
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                labelText: "Phone Number",
                                hintText: "e.g. +20 10 1234 5678",
                                prefixIcon: Icon(Icons.phone_outlined),
                              ),
                              validator: (v) {
                                final digits = (v ?? '')
                                    .replaceAll(RegExp(r'[^0-9]'), '');
                                if (digits.length < 8) {
                                  return "Enter a valid phone number (at least 8 digits)";
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                          ],
                          TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: "Email",
                              hintText: "you@example.com",
                              prefixIcon: Icon(Icons.email_outlined),
                            ),
                            validator: (v) {
                              final text = v?.trim() ?? '';
                              if (text.isEmpty || !text.contains('@')) {
                                return "Please enter a valid email";
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            textInputAction: _isSignUp
                                ? TextInputAction.next
                                : TextInputAction.done,
                            onFieldSubmitted: (_) {
                              if (!_isSignUp) _submit();
                            },
                            decoration: InputDecoration(
                              labelText: "Password",
                              hintText: "At least 6 characters",
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                                onPressed: () => setState(
                                  () => _obscurePassword = !_obscurePassword,
                                ),
                              ),
                            ),
                            validator: (v) {
                              if (v == null || v.length < 6) {
                                return "Password must be at least 6 characters";
                              }
                              return null;
                            },
                          ),
                          if (_isSignUp) ...[
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _confirmPasswordController,
                              obscureText: _obscureConfirm,
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) => _submit(),
                              decoration: InputDecoration(
                                labelText: "Confirm Password",
                                prefixIcon: const Icon(Icons.lock_reset_outlined),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscureConfirm
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                  ),
                                  onPressed: () => setState(
                                    () => _obscureConfirm = !_obscureConfirm,
                                  ),
                                ),
                              ),
                              validator: (v) {
                                if (v != _passwordController.text) {
                                  return "Passwords do not match";
                                }
                                return null;
                              },
                            ),
                          ],
                          const SizedBox(height: kSpaceLg),
                          PrimaryButton(
                            text: _isLoading
                                ? "Please wait..."
                                : (_isSignUp ? "Create Account" : "Sign In"),
                            press: _isLoading ? () {} : _submit,
                          ),
                          if (!_isSignUp) ...[
                            const SizedBox(height: 12),
                            TextButton(
                              onPressed: _fillDemoCredentials,
                              child: Text(
                                "Use Demo Account (ahmed22@gmail.com)",
                                style: TextStyle(
                                  color: colors.textMuted,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: kSpaceMd,
              right: kSpaceMd,
              child: IconButton.filledTonal(
                tooltip: isDark ? "Switch to Light Mode" : "Switch to Dark Mode",
                icon: Icon(
                  isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                ),
                onPressed: () {
                  appState.setThemeMode(
                    isDark ? ThemeMode.light : ThemeMode.dark,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeTab extends StatelessWidget {
  const _ModeTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? colors.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          border: selected ? Border.all(color: colors.border) : null,
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? kPrimaryColor : colors.textMuted,
          ),
        ),
      ),
    );
  }
}
