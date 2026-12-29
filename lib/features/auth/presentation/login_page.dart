import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:learn_relay/core/routes/route_name.dart';
import 'package:learn_relay/core/theme/theme.dart';
import 'package:learn_relay/core/utils/common_widget/common_widgets.dart';
import 'package:learn_relay/features/auth/data/google_auth_service.dart';
import 'package:learn_relay/features/learning/riverpod/learning_controller.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:material_ui/material_ui.dart';
import 'google_sign_in_button_stub.dart'
    if (dart.library.js_interop) 'google_sign_in_button_web.dart' as google_web;

class LoginPage extends StatefulWidget {
  final LearningController vm;
  const LoginPage(this.vm, {super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final email = TextEditingController(),
      password = TextEditingController(),
      form = GlobalKey<FormState>();
  StreamSubscription<GoogleSignInAuthenticationEvent>? _googleEvents;
  String? _googleError;
  bool _googleReady = false;
  bool obscure = true;

  @override
  void initState() {
    super.initState();
    if (GoogleAuthService.instance.isConfigured) {
      unawaited(_initializeGoogle());
    }
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    _googleEvents?.cancel();
    super.dispose();
  }

  Future<void> _initializeGoogle() async {
    try {
      final google = GoogleAuthService.instance;
      await google.initialize();
      if (kIsWeb) {
        _googleEvents = google.authenticationEvents.listen(
          _handleGoogleEvent,
          onError: (Object error) {
            if (mounted) setState(() => _googleError = error.toString());
          },
        );
      }
      if (mounted) setState(() => _googleReady = true);
    } catch (error) {
      if (mounted) setState(() => _googleError = error.toString());
    }
  }

  void _handleGoogleEvent(GoogleSignInAuthenticationEvent event) {
    if (event is! GoogleSignInAuthenticationEventSignIn) return;
    final idToken = event.user.authentication.idToken;
    if (idToken == null || idToken.isEmpty) {
      setState(() => _googleError = 'Google did not return an ID token.');
      return;
    }
    unawaited(widget.vm.loginWithGoogle(idToken));
  }

  Future<void> _signInWithGoogle() async {
    try {
      final idToken = await GoogleAuthService.instance.authenticate();
      if (mounted) unawaited(widget.vm.loginWithGoogle(idToken));
    } catch (error) {
      if (mounted) setState(() => _googleError = error.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.vm;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Logo(),
                    const SizedBox(height: 32),
                    Container(
                      height: 156,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: ink,
                        borderRadius: BorderRadius.circular(28),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(
                        children: [
                          Positioned(
                            top: -28,
                            right: -5,
                            child: Container(
                              width: 178,
                              height: 178,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: const Color(0xFF315649),
                                  width: 28,
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            right: 22,
                            top: 30,
                            child: Transform.rotate(
                              angle: .12,
                              child: Container(
                                width: 92,
                                height: 92,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF326856),
                                  borderRadius: BorderRadius.circular(23),
                                ),
                                child: const Icon(
                                  Icons.auto_stories_rounded,
                                  color: Color(0xFFD7EF92),
                                  size: 56,
                                ),
                              ),
                            ),
                          ),
                          const Positioned(
                            left: 20,
                            top: 25,
                            right: 123,
                            child: Text(
                              'Learn anywhere.',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 28,
                                height: 1.1,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -.8,
                              ),
                            ),
                          ),
                          const Positioned(
                            left: 20,
                            bottom: 19,
                            right: 123,
                            child: Text(
                              'Stay on track, even offline.',
                              style: TextStyle(
                                color: Color(0xFFD1E3D8),
                                fontSize: 13,
                                height: 1.25,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),
                    Text(
                      'Welcome back',
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Sign in to your student account.',
                      style: TextStyle(color: muted),
                    ),
                    const SizedBox(height: 22),
                    TextFormField(
                      controller: email,
                      enabled: !vm.signing,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      validator: (v) => v == null || !v.trim().contains('@')
                          ? 'Enter a valid email'
                          : null,
                      decoration: const InputDecoration(
                        labelText: 'Email address',
                        prefixIcon: Icon(Icons.mail_outline),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: password,
                      obscureText: obscure,
                      enabled: !vm.signing,
                      autofillHints: const [AutofillHints.password],
                      validator: (v) =>
                          v == null || v.isEmpty ? 'Enter your password' : null,
                      onFieldSubmitted: (_) => submit(),
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          tooltip: obscure ? 'Show password' : 'Hide password',
                          onPressed: () => setState(() => obscure = !obscure),
                          icon: Icon(
                            obscure
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: vm.signing
                              ? null
                              : () => context
                                  .pushNamed(RouteName.passwordRecovery),
                          child: const Text('Forgot password?'),
                        ),
                      ),
                    if (vm.error != null) ...[
                      const SizedBox(height: 12),
                      Panel(
                        color: const Color(0xFFFFE8DE),
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          vm.error!,
                          style: const TextStyle(color: Color(0xFF9C3926)),
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: vm.signing ? null : submit,
                        child: vm.signing
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Sign in'),
                      ),
                    ),
                    if (GoogleAuthService.instance.isConfigured) ...[
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: kIsWeb
                              ? _googleReady
                                  ? google_web.buildGoogleSignInButton()
                                  : const Center(
                                      child: CircularProgressIndicator(),
                                    )
                              : OutlinedButton.icon(
                                  onPressed:
                                      !_googleReady || vm.signing
                                          ? null
                                          : _signInWithGoogle,
                                  icon: const Icon(Icons.g_mobiledata, size: 26),
                                  label: const Text('Continue with Google'),
                                ),
                      ),
                      if (_googleError != null) ...[
                        const SizedBox(height: 8),
                        Text(
                            _googleError!,
                            style: const TextStyle(
                              color: Color(0xFF9C3926),
                              fontSize: 12,
                            ),
                        ),
                      ],
                    ] else ...[
                      const SizedBox(height: 8),
                      const Center(
                        child: Text(
                            'Google sign-in needs OAuth client IDs configured.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: muted, fontSize: 12),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: vm.signing
                            ? null
                            : () => report(context, vm.startDemo),
                        icon: const Icon(Icons.explore_outlined),
                        label: const Text('Try interactive demo'),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Center(
                      child: TextButton(
                        onPressed: vm.signing
                            ? null
                            : () {
                                email.text = 'student@lms.test';
                                password.text = 'password123';
                              },
                        child: const Text('Fill documented test credentials'),
                      ),
                    ),
                    if (kDebugMode &&
                        const bool.fromEnvironment('API_LOG',
                            defaultValue: true))
                      Center(
                          child: TextButton.icon(
                              onPressed: () =>
                                  context.pushNamed(RouteName.network),
                              icon: const Icon(Icons.bug_report_outlined,
                                  size: 16),
                              label: const Text('Network diagnostics'))),
                    const Center(
                      child: Text(
                        'Demo mode uses sample lessons. Live mode uses your LMS account.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: muted, fontSize: 12),
                      ),
                    ),
                    Center(
                      child: TextButton(
                        onPressed: vm.signing
                            ? null
                            : () => context.pushNamed(RouteName.register),
                        child: const Text('Create a student account'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void submit() {
    if (form.currentState?.validate() != true) return;
    FocusScope.of(context).unfocus();
    unawaited(widget.vm.login(email.text.trim(), password.text));
  }
}
