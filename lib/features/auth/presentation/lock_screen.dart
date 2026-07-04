import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pocketvault/features/auth/data/auth_repository.dart';

class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key});

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen>
    with SingleTickerProviderStateMixin {
  final List<String> _entered = [];
  bool _error = false;
  bool _loading = false;
  late AnimationController _shakeController;
  late Animation<double> _shakeAnimation;

  static const _pinLength = 6;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _shakeAnimation = TweenSequence([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: -8.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -8.0, end: 8.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 8.0, end: -4.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: -4.0, end: 4.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 4.0, end: 0.0), weight: 1),
    ]).animate(_shakeController);

    WidgetsBinding.instance.addPostFrameCallback((_) => _tryBiometric());
  }

  @override
  void dispose() {
    _shakeController.dispose();
    super.dispose();
  }

  Future<void> _tryBiometric() async {
    final type = await ref.read(authRepositoryProvider).getAuthType();
    if (type == AuthType.biometric || type == AuthType.pinAndBiometric) {
      await _biometricAuth();
    }
  }

  Future<void> _biometricAuth() async {
    setState(() => _loading = true);
    final success =
        await ref.read(authRepositoryProvider).authenticateWithBiometrics();
    setState(() => _loading = false);
    if (success) _unlock();
  }

  void _onKey(String digit) {
    if (_entered.length >= _pinLength || _loading) return;
    HapticFeedback.selectionClick();
    setState(() {
      _entered.add(digit);
      _error = false;
    });
    if (_entered.length == _pinLength) {
      _verifyPin();
    }
  }

  void _onDelete() {
    if (_entered.isEmpty || _loading) return;
    HapticFeedback.selectionClick();
    setState(() {
      _entered.removeLast();
      _error = false;
    });
  }

  Future<void> _verifyPin() async {
    setState(() => _loading = true);
    final pin = _entered.join();
    final ok = await ref.read(authRepositoryProvider).verifyPin(pin);
    setState(() => _loading = false);
    if (ok) {
      _unlock();
    } else {
      HapticFeedback.vibrate();
      await _shakeController.forward(from: 0);
      setState(() {
        _entered.clear();
        _error = true;
      });
    }
  }

  void _unlock() {
    ref.read(appLockedProvider.notifier).state = false;
    context.go('/dashboard');
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F1117) : const Color(0xFFF5F7FB),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 60),
            // Logo / App name
            Column(
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(
                    Icons.lock_outline_rounded,
                    color: Colors.white,
                    size: 36,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'PaperNest',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Enter your PIN to unlock',
                  style: TextStyle(
                    fontSize: 15,
                    color: scheme.onSurface.withOpacity(0.5),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 48),

            // PIN dots
            AnimatedBuilder(
              animation: _shakeAnimation,
              builder: (ctx, child) {
                return Transform.translate(
                  offset: Offset(_shakeAnimation.value, 0),
                  child: child,
                );
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_pinLength, (i) {
                  final filled = i < _entered.length;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _error
                          ? scheme.error
                          : filled
                              ? scheme.primary
                              : scheme.onSurface.withOpacity(0.15),
                      border: Border.all(
                        color: _error
                            ? scheme.error
                            : filled
                                ? scheme.primary
                                : scheme.onSurface.withOpacity(0.3),
                        width: 1.5,
                      ),
                    ),
                  );
                }),
              ),
            ),

            if (_error) ...[
              const SizedBox(height: 12),
              Text(
                'Incorrect PIN. Try again.',
                style: TextStyle(
                  color: scheme.error,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],

            const Spacer(),

            // Keypad
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 48),
              child: Column(
                children: [
                  for (final row in [
                    ['1', '2', '3'],
                    ['4', '5', '6'],
                    ['7', '8', '9'],
                    ['bio', '0', 'del'],
                  ])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: row.map((key) {
                          if (key == 'bio') {
                            return _KeypadButton(
                              child: Icon(
                                Icons.fingerprint,
                                color: scheme.primary,
                                size: 26,
                              ),
                              onTap: _biometricAuth,
                            );
                          }
                          if (key == 'del') {
                            return _KeypadButton(
                              child: Icon(
                                Icons.backspace_outlined,
                                color: scheme.onSurface.withOpacity(0.7),
                                size: 22,
                              ),
                              onTap: _onDelete,
                              onLongPress: () =>
                                  setState(() => _entered.clear()),
                            );
                          }
                          return _KeypadButton(
                            child: Text(
                              key,
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w400,
                                color: scheme.onSurface,
                              ),
                            ),
                            onTap: () => _onKey(key),
                          );
                        }).toList(),
                      ),
                    ),
                ],
              ),
            ),

            if (_loading) ...[
              const SizedBox(height: 16),
              SizedBox(
                height: 24,
                width: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: scheme.primary,
                ),
              ),
            ],

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

class _KeypadButton extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const _KeypadButton({
    required this.child,
    this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        width: 76,
        height: 76,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isDark ? const Color(0xFF1E2130) : Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Center(child: child),
      ),
    );
  }
}
