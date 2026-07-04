import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pocketvault/features/auth/data/auth_repository.dart';

class PinSetupScreen extends ConsumerStatefulWidget {
  const PinSetupScreen({super.key});

  @override
  ConsumerState<PinSetupScreen> createState() => _PinSetupScreenState();
}

class _PinSetupScreenState extends ConsumerState<PinSetupScreen> {
  final List<String> _pin = [];
  final List<String> _confirmPin = [];
  bool _confirming = false;
  bool _error = false;
  bool _saving = false;

  static const _pinLength = 6;

  void _onKey(String digit) {
    if (_saving) return;
    final current = _confirming ? _confirmPin : _pin;
    if (current.length >= _pinLength) return;

    HapticFeedback.selectionClick();
    setState(() {
      current.add(digit);
      _error = false;
    });

    if (current.length == _pinLength) {
      if (!_confirming) {
        setState(() => _confirming = true);
      } else {
        _finalize();
      }
    }
  }

  void _onDelete() {
    if (_saving) return;
    final current = _confirming ? _confirmPin : _pin;
    if (current.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() {
      current.removeLast();
      _error = false;
    });
  }

  Future<void> _finalize() async {
    if (_pin.join() != _confirmPin.join()) {
      HapticFeedback.vibrate();
      setState(() {
        _error = true;
        _confirmPin.clear();
      });
      return;
    }
    setState(() => _saving = true);
    final repo = ref.read(authRepositoryProvider);
    await repo.setPin(_pin.join());
    await repo.setAuthType(AuthType.pin);
    setState(() => _saving = false);
    if (mounted) {
      ref.read(appLockedProvider.notifier).state = false;
      context.go('/dashboard');
    }
  }

  void _skip() {
    ref.read(appLockedProvider.notifier).state = false;
    context.go('/dashboard');
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final current = _confirming ? _confirmPin : _pin;

    return Scaffold(
      backgroundColor:
          isDark ? const Color(0xFF0F1117) : const Color(0xFFF5F7FB),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: _confirming
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => setState(() {
                  _confirming = false;
                  _confirmPin.clear();
                  _error = false;
                }),
              )
            : null,
        actions: [
          TextButton(
            onPressed: _skip,
            child: Text(
              'Skip',
              style: TextStyle(color: scheme.onSurface.withOpacity(0.5)),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 32),
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: scheme.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(
                _confirming ? Icons.lock_outline : Icons.lock_open_outlined,
                color: scheme.primary,
                size: 36,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              _confirming ? 'Confirm PIN' : 'Create PIN',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _confirming
                  ? 'Re-enter your 6-digit PIN'
                  : 'Set a 6-digit PIN to protect your vault',
              style: TextStyle(
                fontSize: 14,
                color: scheme.onSurface.withOpacity(0.5),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 48),

            // PIN dots
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_pinLength, (i) {
                final filled = i < current.length;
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

            if (_error) ...[
              const SizedBox(height: 14),
              Text(
                'PINs do not match. Try again.',
                style: TextStyle(
                  color: scheme.error,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],

            const Spacer(),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 48),
              child: Column(
                children: [
                  for (final row in [
                    ['1', '2', '3'],
                    ['4', '5', '6'],
                    ['7', '8', '9'],
                    ['', '0', 'del'],
                  ])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: row.map((key) {
                          if (key == '') {
                            return const SizedBox(width: 76, height: 76);
                          }
                          if (key == 'del') {
                            return _Key(
                              child: Icon(
                                Icons.backspace_outlined,
                                size: 22,
                                color: scheme.onSurface.withOpacity(0.7),
                              ),
                              onTap: _onDelete,
                              onLongPress: () {
                                setState(() {
                                  if (_confirming) {
                                    _confirmPin.clear();
                                  } else {
                                    _pin.clear();
                                  }
                                });
                              },
                            );
                          }
                          return _Key(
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

            if (_saving) ...[
              const SizedBox(height: 16),
              CircularProgressIndicator(color: scheme.primary),
            ],
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

class _Key extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const _Key({required this.child, this.onTap, this.onLongPress});

  @override
  Widget build(BuildContext context) {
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
