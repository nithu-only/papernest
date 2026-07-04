import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pocketvault/core/constants/app_constants.dart';
import 'package:pocketvault/core/theme/app_theme.dart';
import 'package:pocketvault/core/utils/file_utils.dart';
import 'package:pocketvault/core/utils/format_utils.dart';
import 'package:pocketvault/features/auth/data/auth_repository.dart';
import 'package:pocketvault/features/settings/data/settings_service.dart';
import 'package:pocketvault/features/document/providers/document_providers.dart';
import 'package:url_launcher/url_launcher.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final themeMode = ref.watch(themeModeProvider);
    final notifEnabled = ref.watch(notificationsEnabledProvider);
    final hidePreview = ref.watch(hideAppPreviewProvider);
    final authTypeAsync = ref.watch(authTypeProvider);
    final biometricAsync = ref.watch(biometricAvailableProvider);
    final storageAsync = ref.watch(totalStorageSizeProvider);
    final countAsync = ref.watch(totalDocumentCountProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── Appearance ────────────────────────────────────────────────
          _SectionCard(
            title: 'Appearance',
            children: [
              ListTile(
                leading: const Icon(Icons.palette_outlined),
                title: const Text('Theme'),
                subtitle: Text(themeMode.label),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _showThemePicker(context, ref, themeMode),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // ── Security ──────────────────────────────────────────────────
          _SectionCard(
            title: 'Security',
            children: [
              authTypeAsync.when(
                data: (type) => ListTile(
                  leading: const Icon(Icons.lock_outline),
                  title: const Text('App Lock'),
                  subtitle: Text(type.label),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _showLockOptions(context, ref, type, biometricAsync.valueOrNull ?? false),
                ),
                loading: () => const ListTile(
                  leading: Icon(Icons.lock_outline),
                  title: Text('App Lock'),
                  trailing: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2)),
                ),
                error: (_, __) => const SizedBox(),
              ),
              const Divider(height: 1, indent: 56),
              SwitchListTile(
                secondary: const Icon(Icons.visibility_off_outlined),
                title: const Text('Hide App Preview'),
                subtitle: const Text('Hide content in recent apps'),
                value: hidePreview,
                onChanged: (v) async {
                  ref.read(hideAppPreviewProvider.notifier).state = v;
                  await ref.read(settingsServiceProvider).setHideAppPreview(v);
                },
              ),
            ],
          ),

          const SizedBox(height: 12),

          // ── Notifications ─────────────────────────────────────────────
          _SectionCard(
            title: 'Notifications',
            children: [
              SwitchListTile(
                secondary: const Icon(Icons.notifications_outlined),
                title: const Text('Expiry Reminders'),
                subtitle: const Text('Notify before documents expire'),
                value: notifEnabled,
                onChanged: (v) async {
                  ref.read(notificationsEnabledProvider.notifier).state = v;
                  await ref
                      .read(settingsServiceProvider)
                      .setNotificationsEnabled(v);
                },
              ),
            ],
          ),

          const SizedBox(height: 12),

          // ── Storage ───────────────────────────────────────────────────
          _SectionCard(
            title: 'Storage',
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          storageAsync.when(
                            data: (s) => FormatUtils.formatFileSize(s),
                            loading: () => '...',
                            error: (_, __) => '—',
                          ),
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                        Text(
                          countAsync.when(
                            data: (c) => '$c documents',
                            loading: () => '...',
                            error: (_, __) => '—',
                          ),
                          style: TextStyle(
                            fontSize: 13,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withOpacity(0.5),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: storageAsync.when(
                          data: (s) =>
                              (s / (32 * 1024 * 1024 * 1024)).clamp(0.0, 1.0),
                          loading: () => 0.0,
                          error: (_, __) => 0.0,
                        ),
                        minHeight: 6,
                        backgroundColor: Theme.of(context)
                            .colorScheme
                            .primary
                            .withOpacity(0.1),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'of 32 GB device storage',
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withOpacity(0.4),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // ── Backup ────────────────────────────────────────────────────
          _SectionCard(
            title: 'Backup & Restore',
            children: [
              ListTile(
                leading: const Icon(Icons.backup_outlined),
                title: const Text('Backup & Restore'),
                subtitle: const Text('Export or restore your vault'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/backup'),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // ── About ─────────────────────────────────────────────────────
          _SectionCard(
            title: 'About',
            children: [
              ListTile(
                leading: const Icon(Icons.info_outline),
                title: const Text('App Version'),
                subtitle: Text(AppConstants.version),
              ),
              const Divider(height: 1, indent: 56),
              ListTile(
                leading: const Icon(Icons.privacy_tip_outlined),
                title: const Text('Privacy Policy'),
                trailing: const Icon(Icons.open_in_new, size: 16),
                onTap: () {},
              ),
              const Divider(height: 1, indent: 56),
              ListTile(
                leading: const Icon(Icons.description_outlined),
                title: const Text('Open Source Licenses'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => showLicensePage(context: context),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // ── Developer ─────────────────────────────────────────────────
          _SectionCard(
            title: 'Developer',
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Column(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Theme.of(context).colorScheme.primary,
                            Theme.of(context).colorScheme.tertiary,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Center(
                        child: Text(
                          'N',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Nithinkumar M',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Developer & Designer',
                      style: TextStyle(
                        fontSize: 13,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.5),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // GitHub
                        _SocialButton(
                          onTap: () => launchUrl(
                            Uri.parse('https://github.com/nithu-only'),
                            mode: LaunchMode.externalApplication,
                          ),
                          color: const Color(0xFF181717),
                          child: const Icon(Icons.code,
                              color: Colors.white, size: 22),
                        ),
                        const SizedBox(width: 16),
                        // Instagram
                        _SocialButton(
                          onTap: () => launchUrl(
                            Uri.parse(
                                'https://www.instagram.com/nithu-only'),
                            mode: LaunchMode.externalApplication,
                          ),
                          gradient: const LinearGradient(
                            colors: [
                              Color(0xFFf09433),
                              Color(0xFFe6683c),
                              Color(0xFFdc2743),
                              Color(0xFFcc2366),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          child: const Icon(Icons.camera_alt_outlined,
                              color: Colors.white, size: 22),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 80),
        ],
      ),
    );
  }

  void _showThemePicker(
      BuildContext context, WidgetRef ref, AppThemeMode current) {
    showModalBottomSheet(
      context: context,
      builder: (_) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.withOpacity(0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Choose Theme',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          ),
          ...AppThemeMode.values.map(
            (mode) => RadioListTile<AppThemeMode>(
              value: mode,
              groupValue: current,
              title: Text(mode.label),
              secondary: Icon(_themeIcon(mode)),
              onChanged: (v) async {
                if (v != null) {
                  ref.read(themeModeProvider.notifier).state = v;
                  await ref.read(settingsServiceProvider).setThemeMode(v);
                }
                Navigator.pop(_);
              },
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  IconData _themeIcon(AppThemeMode mode) {
    switch (mode) {
      case AppThemeMode.light:
        return Icons.light_mode_outlined;
      case AppThemeMode.dark:
        return Icons.dark_mode_outlined;
      case AppThemeMode.system:
        return Icons.brightness_auto_outlined;
    }
  }

  void _showLockOptions(BuildContext context, WidgetRef ref, AuthType current,
      bool biometricAvailable) {
    showModalBottomSheet(
      context: context,
      builder: (_) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.withOpacity(0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('App Lock',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          ),
          ListTile(
            leading: const Icon(Icons.lock_open_outlined),
            title: const Text('Disabled'),
            trailing: current == AuthType.none
                ? Icon(Icons.check,
                    color: Theme.of(context).colorScheme.primary)
                : null,
            onTap: () async {
              await ref.read(authRepositoryProvider).disableAuth();
              ref.invalidate(authTypeProvider);
              Navigator.pop(_);
            },
          ),
          ListTile(
            leading: const Icon(Icons.pin_outlined),
            title: const Text('PIN'),
            trailing: current == AuthType.pin
                ? Icon(Icons.check,
                    color: Theme.of(context).colorScheme.primary)
                : null,
            onTap: () {
              Navigator.pop(_);
              context.push('/pin-setup');
            },
          ),
          if (biometricAvailable)
            ListTile(
              leading: const Icon(Icons.fingerprint),
              title: const Text('Biometric'),
              trailing: current == AuthType.biometric
                  ? Icon(Icons.check,
                      color: Theme.of(context).colorScheme.primary)
                  : null,
              onTap: () async {
                await ref
                    .read(authRepositoryProvider)
                    .setAuthType(AuthType.biometric);
                ref.invalidate(authTypeProvider);
                Navigator.pop(_);
              },
            ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _SocialButton extends StatelessWidget {
  final VoidCallback onTap;
  final Widget child;
  final Color? color;
  final Gradient? gradient;

  const _SocialButton({
    required this.onTap,
    required this.child,
    this.color,
    this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: color,
          gradient: gradient,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Center(child: child),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _SectionCard({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 0, 8),
          child: Text(
            title.toUpperCase(),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: Theme.of(context).colorScheme.primary.withOpacity(0.7),
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1A1D26) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark
                  ? const Color(0xFF2A2D38)
                  : const Color(0xFFE8ECF4),
            ),
          ),
          child: Column(children: children),
        ),
      ],
    );
  }
}
