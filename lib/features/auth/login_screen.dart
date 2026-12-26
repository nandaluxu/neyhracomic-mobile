import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/neyhra_theme.dart';
import '../../shared/widgets/nc_logo.dart';
import '../../state/providers.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  bool _isRegister = false;
  bool _submitting = false;
  bool _obscure = true;
  String? _error;

  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  @override
  void dispose() {
    _userCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final u = _userCtrl.text.trim();
    final p = _passCtrl.text;
    if (u.length < 3 || p.length < 6) {
      setState(() => _error = 'Username min. 3 karakter & password min. 6 karakter.');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final auth = ref.read(authProvider.notifier);
      final user = _isRegister ? await auth.register(u, p) : await auth.login(u, p);
      HapticFeedback.mediumImpact();
      if (!mounted) return;
      if (!user.onboardingDone) {
        context.go('/onboarding');
      } else {
        context.go('/');
      }
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Akun NeyhraComic'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: NeyhraColors.surface,
                borderRadius: BorderRadius.circular(NeyhraColors.rMd),
                border: Border.all(color: NeyhraColors.lineStrong),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const NcLogo(size: 38),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('NEYHRACOMIC', style: NeyhraThemeBuilder.displayStyle(fontSize: 22)),
                          Text(
                            _isRegister ? 'Buat akun pembaca baru' : 'Masuk ke akunmu',
                            style: const TextStyle(fontSize: 12, color: NeyhraColors.muted),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: _TabBtn(
                          label: 'Masuk',
                          active: !_isRegister,
                          accent: accent,
                          onTap: () => setState(() {
                            _isRegister = false;
                            _error = null;
                          }),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _TabBtn(
                          label: 'Daftar',
                          active: _isRegister,
                          accent: accent,
                          onTap: () => setState(() {
                            _isRegister = true;
                            _error = null;
                          }),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _userCtrl,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Username',
                      hintText: 'contoh: neyhra_reader',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _passCtrl,
                    obscureText: _obscure,
                    onSubmitted: (_) => _submit(),
                    decoration: InputDecoration(
                      labelText: 'Password',
                      suffixIcon: IconButton(
                        icon: Icon(_obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: NeyhraColors.danger.withOpacity(0.14),
                        borderRadius: BorderRadius.circular(NeyhraColors.rSm),
                        border: Border.all(color: NeyhraColors.danger.withOpacity(0.5)),
                      ),
                      child: Text(_error!, style: const TextStyle(color: NeyhraColors.danger, fontSize: 12.5)),
                    ),
                  ],
                  const SizedBox(height: 18),
                  ElevatedButton(
                    onPressed: _submitting ? null : _submit,
                    child: _submitting
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(_isRegister ? 'Daftar & Lanjut Onboarding' : 'Masuk Sekarang'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TabBtn extends StatelessWidget {
  final String label;
  final bool active;
  final Color accent;
  final VoidCallback onTap;

  const _TabBtn({required this.label, required this.active, required this.accent, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(NeyhraColors.rSm),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? accent.withOpacity(0.16) : NeyhraColors.surface2,
          borderRadius: BorderRadius.circular(NeyhraColors.rSm),
          border: Border.all(color: active ? accent : NeyhraColors.line),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: active ? accent : NeyhraColors.muted,
          ),
        ),
      ),
    );
  }
}
