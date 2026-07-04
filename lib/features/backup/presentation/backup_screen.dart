import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:pocketvault/core/utils/format_utils.dart';
import 'package:pocketvault/features/backup/data/backup_service.dart';

final _backupFilesProvider =
    FutureProvider.autoDispose<List<BackupInfo>>((ref) async {
  return ref.watch(backupServiceProvider).getBackupFiles();
});

class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  bool _creating = false;
  String? _lastBackupPath;

  Future<void> _createBackup() async {
    setState(() => _creating = true);
    try {
      final path = await ref.read(backupServiceProvider).createBackup();
      ref.invalidate(_backupFilesProvider);
      setState(() {
        _creating = false;
        _lastBackupPath = path;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Backup created successfully'),
            action: SnackBarAction(
              label: 'Share',
              onPressed: () => Share.shareXFiles([XFile(path)]),
            ),
          ),
        );
      }
    } catch (e) {
      setState(() => _creating = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Backup failed: $e')),
        );
      }
    }
  }

  Future<void> _restoreBackup(String path) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Restore Backup?'),
        content: const Text(
            'This will restore documents from the backup. Existing documents will not be replaced.\n\nProceed?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(_, false),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(_, true),
            child: const Text('Restore'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    try {
      await ref.read(backupServiceProvider).restoreBackup(path);
      ref.invalidate(_backupFilesProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Backup restored successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Restore failed: $e')),
        );
      }
    }
  }

  Future<void> _deleteBackup(BackupInfo info) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Backup?'),
        content: Text('Delete "${info.name}"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(_, false),
              child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(_, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await ref.read(backupServiceProvider).deleteBackup(info.path);
      ref.invalidate(_backupFilesProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backupsAsync = ref.watch(_backupFilesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Backup & Restore')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── Create Backup ─────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  scheme.primary.withOpacity(0.85),
                  scheme.primary,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.backup_outlined,
                    color: Colors.white, size: 36),
                const SizedBox(height: 12),
                const Text(
                  'Create Backup',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Export all your documents and metadata as a ZIP file that you can store safely.',
                  style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.4),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _creating ? null : _createBackup,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: scheme.primary,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: _creating
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: scheme.primary,
                                ),
                              ),
                              const SizedBox(width: 10),
                              const Text('Creating backup...'),
                            ],
                          )
                        : const Text('Create Backup',
                            style: TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w600)),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // ── Existing Backups ──────────────────────────────────────────
          Text(
            'EXISTING BACKUPS',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: scheme.primary.withOpacity(0.7),
            ),
          ),
          const SizedBox(height: 10),

          backupsAsync.when(
            data: (backups) => backups.isEmpty
                ? Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1A1D26) : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isDark
                            ? const Color(0xFF2A2D38)
                            : const Color(0xFFE8ECF4),
                      ),
                    ),
                    child: Center(
                      child: Text(
                        'No backups yet',
                        style: TextStyle(
                          color: scheme.onSurface.withOpacity(0.4),
                          fontSize: 14,
                        ),
                      ),
                    ),
                  )
                : Container(
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1A1D26) : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isDark
                            ? const Color(0xFF2A2D38)
                            : const Color(0xFFE8ECF4),
                      ),
                    ),
                    child: Column(
                      children: backups.asMap().entries.map((entry) {
                        final i = entry.key;
                        final backup = entry.value;
                        return Column(
                          children: [
                            if (i > 0)
                              Divider(
                                height: 1,
                                indent: 16,
                                color: isDark
                                    ? const Color(0xFF2A2D38)
                                    : const Color(0xFFE8ECF4),
                              ),
                            ListTile(
                              leading: Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: scheme.primary.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(Icons.folder_zip_outlined,
                                    color: scheme.primary, size: 20),
                              ),
                              title: Text(
                                backup.name,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                '${FormatUtils.formatFileSize(backup.size)} · ${FormatUtils.formatRelativeDate(backup.created)}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: scheme.onSurface.withOpacity(0.4),
                                ),
                              ),
                              trailing: PopupMenuButton(
                                itemBuilder: (_) => [
                                  PopupMenuItem(
                                    child: const Row(
                                      children: [
                                        Icon(Icons.share_outlined, size: 18),
                                        SizedBox(width: 10),
                                        Text('Share'),
                                      ],
                                    ),
                                    onTap: () => Share.shareXFiles(
                                        [XFile(backup.path)]),
                                  ),
                                  PopupMenuItem(
                                    child: const Row(
                                      children: [
                                        Icon(Icons.restore, size: 18),
                                        SizedBox(width: 10),
                                        Text('Restore'),
                                      ],
                                    ),
                                    onTap: () => _restoreBackup(backup.path),
                                  ),
                                  PopupMenuItem(
                                    child: const Row(
                                      children: [
                                        Icon(Icons.delete_outline,
                                            size: 18, color: Colors.red),
                                        SizedBox(width: 10),
                                        Text('Delete',
                                            style:
                                                TextStyle(color: Colors.red)),
                                      ],
                                    ),
                                    onTap: () => _deleteBackup(backup),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
            loading: () => const Center(
                child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator())),
            error: (e, _) => Text('Error: $e'),
          ),

          const SizedBox(height: 80),
        ],
      ),
    );
  }
}
