import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pocketvault/features/auth/data/auth_repository.dart';

class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authTypeAsync = ref.watch(authTypeProvider);

    return authTypeAsync.when(
      data: (authType) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (authType == AuthType.none) {
            ref.read(appLockedProvider.notifier).state = false;
            context.go('/dashboard');
          } else {
            context.go('/lock');
          }
        });
        return const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        );
      },
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (_, __) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          ref.read(appLockedProvider.notifier).state = false;
          context.go('/dashboard');
        });
        return const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        );
      },
    );
  }
}
