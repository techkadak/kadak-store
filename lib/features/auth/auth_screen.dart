import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/configuration/app_config.dart';
import '../../design_system/tokens/kadak_tokens.dart';
import '../../shared/providers/app_providers.dart';
import '../../shared/widgets/buttons/kadak_buttons.dart';
import '../../shared/widgets/cards/kadak_cards.dart';
import '../../shared/widgets/dialogs/kadak_dialogs.dart';
import '../onboarding/onboarding_screens.dart';

/// Auth welcome — Guest asal local session, Google/Email ke liye
/// Firebase config chahiye jo abhi invent nahi ki gayi (docs/firebase.md).
class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  bool _busy = false;

  Future<void> _guest() async {
    setState(() => _busy = true);
    await ref.read(authProvider.notifier).continueAsGuest();
    if (mounted) context.go('/apps');
  }

  void _firebaseNotConfigured(String method) {
    final tokens = ref.read(themeProvider);
    showInfoDialog(
      context,
      tokens: tokens,
      title: '$method abhi setup baki hai',
      message:
          'Firebase project abhi Kadak Store se juda nahi hai, isliye '
          '$method login asal mein nahi chal sakta — nakli login nahi '
          'dikhayenge.\n\n'
          'Tab tak Guest mode mein pura app chalega. Firebase Console '
          'ke steps docs/firebase.md mein likhe hain; config milte hi '
          'guest data link karke account ban jayega, kuch khoyega nahi.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ref.watch(themeProvider);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Opacity(
            opacity: 0.28,
            child: Image.asset(
              KadakAssets.animeBackground,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const SizedBox.expand(),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(KadakSpacing.screenInset),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Spacer(),
                  Center(
                    child: Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(26),
                          child: Image.asset(
                            KadakAssets.character(4),
                            width: 132,
                            height: 165,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) =>
                                const KadakLogo(size: 104),
                          ),
                        ),
                        const KadakLogo(size: 58),
                      ],
                    ),
                  ),
                  const SizedBox(height: 26),
                  Text(
                    'Welcome to Kadak Store',
                    textAlign: TextAlign.center,
                    style: text.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Discover. Download. Explore. Your way.',
                    textAlign: TextAlign.center,
                    style: text.bodyLarge,
                  ),
                  const SizedBox(height: 30),
                  GlassCard(
                    tokens: tokens,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        PrimaryButton(
                          label: 'Continue as Guest',
                          tokens: tokens,
                          icon: Icons.person_outline,
                          loading: _busy,
                          onPressed: _guest,
                        ),
                        const SizedBox(height: 12),
                        SecondaryButton(
                          label: 'Continue with Google',
                          tokens: tokens,
                          icon: Icons.g_mobiledata,
                          onPressed: () => _firebaseNotConfigured('Google'),
                        ),
                        const SizedBox(height: 12),
                        SecondaryButton(
                          label: 'Sign in with Email',
                          tokens: tokens,
                          icon: Icons.mail_outline,
                          onPressed: () => context.push('/auth/email'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      TextButton(
                        onPressed: () =>
                            context.push('/auth/email?mode=create'),
                        child: const Text('Create Account'),
                      ),
                      TextButton(
                        onPressed: () =>
                            _firebaseNotConfigured('Forgot Password'),
                        child: const Text('Forgot Password'),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    'Aage badhne par Terms aur Privacy Policy manzoor hai.',
                    textAlign: TextAlign.center,
                    style: text.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Email form — validation asal, submit par Firebase config ki sach baat.
class EmailAuthScreen extends ConsumerStatefulWidget {
  const EmailAuthScreen({super.key, this.createMode = false});
  final bool createMode;

  @override
  ConsumerState<EmailAuthScreen> createState() => _EmailAuthScreenState();
}

class _EmailAuthScreenState extends ConsumerState<EmailAuthScreen> {
  final _formKey = GlobalKey<FormState>();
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

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final tokens = ref.read(themeProvider);
    showInfoDialog(
      context,
      tokens: tokens,
      title: 'Firebase setup baki hai',
      message:
          'Form sahi bhara hai, par Firebase project abhi juda nahi hai '
          'isliye account asal mein nahi ban sakta. Password kahin save '
          'nahi kiya gaya.\n\n'
          'Guest mode se abhi pura app chalao; config milte hi yahi '
          'screen asal login karegi. Steps: docs/firebase.md',
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ref.watch(themeProvider);
    final create = widget.createMode;
    return Scaffold(
      appBar: AppBar(title: Text(create ? 'Create Account' : 'Sign in')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(KadakSpacing.screenInset),
            children: [
              if (create) ...[
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(
                    labelText: 'Display Name',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().length < 2) ? 'Naam likho' : null,
                ),
                const SizedBox(height: 16),
              ],
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  prefixIcon: Icon(Icons.mail_outline),
                ),
                validator: (v) {
                  final value = v?.trim() ?? '';
                  final ok = RegExp(
                    r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                  ).hasMatch(value);
                  return ok ? null : 'Sahi email likho';
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _password,
                obscureText: _obscure,
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscure ? Icons.visibility : Icons.visibility_off,
                    ),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
                validator: (v) =>
                    (v == null || v.length < 6) ? 'Kam se kam 6 akshar' : null,
              ),
              if (create) ...[
                const SizedBox(height: 16),
                TextFormField(
                  controller: _confirm,
                  obscureText: _obscure,
                  decoration: const InputDecoration(
                    labelText: 'Confirm Password',
                    prefixIcon: Icon(Icons.lock_outline),
                  ),
                  validator: (v) =>
                      v != _password.text ? 'Password match nahi hua' : null,
                ),
              ],
              const SizedBox(height: 24),
              PrimaryButton(
                label: create ? 'Create Account' : 'Sign in',
                tokens: tokens,
                onPressed: _submit,
              ),
              const SizedBox(height: 12),
              SecondaryButton(
                label: 'Guest mode mein chalao',
                tokens: tokens,
                onPressed: () async {
                  await ref.read(authProvider.notifier).continueAsGuest();
                  if (context.mounted) context.go('/apps');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
