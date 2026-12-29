import 'package:go_router/go_router.dart';
import 'package:learn_relay/core/routes/route_name.dart';
import 'package:learn_relay/core/theme/theme.dart';
import 'package:learn_relay/core/utils/common_widget/common_widgets.dart';
import 'package:learn_relay/features/learning/riverpod/learning_controller.dart';
import 'package:material_ui/material_ui.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage(this.vm, {super.key});
  final LearningController vm;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Logo(),
                      const SizedBox(height: 32),
                      Text(
                        'Create your account',
                        style: Theme.of(context).textTheme.headlineLarge,
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Create a student account to keep your learning in sync.',
                        style: TextStyle(color: muted),
                      ),
                      const SizedBox(height: 22),
                      TextFormField(
                        controller: _name,
                        enabled: !widget.vm.signing,
                        maxLength: 100,
                        textCapitalization: TextCapitalization.words,
                        validator: (value) => value == null ||
                                value.trim().isEmpty
                            ? 'Enter your name'
                            : null,
                        decoration: const InputDecoration(
                          labelText: 'Name',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _email,
                        enabled: !widget.vm.signing,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        validator: (value) => value == null ||
                                !value.trim().contains('@')
                            ? 'Enter a valid email'
                            : null,
                        decoration: const InputDecoration(
                          labelText: 'Email address',
                          prefixIcon: Icon(Icons.mail_outline),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _password,
                        enabled: !widget.vm.signing,
                        obscureText: _obscure,
                        autofillHints: const [AutofillHints.newPassword],
                        validator: (value) => value == null ||
                                value.length < 8
                            ? 'Use at least 8 characters'
                            : null,
                        decoration: InputDecoration(
                          labelText: 'Password',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            tooltip: _obscure ? 'Show password' : 'Hide password',
                            onPressed: () =>
                                setState(() => _obscure = !_obscure),
                            icon: Icon(
                              _obscure
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _confirm,
                        enabled: !widget.vm.signing,
                        obscureText: true,
                        validator: (value) => value != _password.text
                            ? 'Passwords do not match'
                            : null,
                        decoration: const InputDecoration(
                          labelText: 'Confirm password',
                          prefixIcon: Icon(Icons.lock_outline),
                        ),
                      ),
                      if (widget.vm.error != null) ...[
                        const SizedBox(height: 12),
                        Panel(
                          color: const Color(0xFFFFE8DE),
                          padding: const EdgeInsets.all(12),
                          child: Text(
                            widget.vm.error!,
                            style: const TextStyle(color: Color(0xFF9C3926)),
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed:
                              widget.vm.signing ? null : _submit,
                          child: widget.vm.signing
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('Create account'),
                        ),
                      ),
                      Center(
                        child: TextButton(
                          onPressed: () => context.goNamed(RouteName.login),
                          child: const Text('Already have an account? Sign in'),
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

  void _submit() {
    if (_form.currentState?.validate() != true) return;
    FocusScope.of(context).unfocus();
    widget.vm.register(
      _name.text.trim(),
      _email.text.trim(),
      _password.text,
    );
  }
}
