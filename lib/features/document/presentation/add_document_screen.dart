import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pocketvault/core/constants/app_constants.dart';
import 'package:pocketvault/features/document/data/document.dart';
import 'package:pocketvault/features/document/providers/document_providers.dart';

class AddDocumentScreen extends ConsumerStatefulWidget {
  final String? initialFilePath;
  final DocumentCategory? initialCategory;
  const AddDocumentScreen(
      {super.key, this.initialFilePath, this.initialCategory});

  @override
  ConsumerState<AddDocumentScreen> createState() => _AddDocumentScreenState();
}

class _AddDocumentScreenState extends ConsumerState<AddDocumentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _tagCtrl = TextEditingController();

  String? _filePath;
  DocumentCategory _category = DocumentCategory.others;
  final List<String> _tags = [];
  DateTime? _expiryDate;
  int? _reminderDays;
  bool _saving = false;

  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _filePath = widget.initialFilePath;
    if (widget.initialCategory != null) {
      _category = widget.initialCategory!;
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _notesCtrl.dispose();
    _tagCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final img = await _picker.pickImage(source: source, imageQuality: 85);
    if (img != null) setState(() => _filePath = img.path);
  }

  Future<void> _pickPdf() async {
    // Use image picker for gallery files
    final file = await _picker.pickImage(source: ImageSource.gallery);
    if (file != null) setState(() => _filePath = file.path);
  }

  void _addTag() {
    final tag = _tagCtrl.text.trim();
    if (tag.isNotEmpty && !_tags.contains(tag)) {
      setState(() {
        _tags.add(tag);
        _tagCtrl.clear();
      });
    }
  }

  Future<void> _pickExpiry() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _expiryDate ?? DateTime.now().add(const Duration(days: 365)),
      firstDate: DateTime.now(),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _expiryDate = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_filePath == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a file first')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      await ref.read(documentRepositoryProvider).addDocument(
            title: _titleCtrl.text.trim(),
            sourcePath: _filePath!,
            category: _category,
            tags: _tags,
            description: _descCtrl.text.trim().isEmpty
                ? null
                : _descCtrl.text.trim(),
            notes: _notesCtrl.text.trim().isEmpty
                ? null
                : _notesCtrl.text.trim(),
            expiryDate: _expiryDate,
            reminderDays: _reminderDays,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Document saved successfully'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving document: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Document'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: scheme.primary),
                  )
                : const Text('Save'),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // ── File Picker ───────────────────────────────────────────────
            _filePath == null ? _FilePicker(onPick: _pickImage, onPickPdf: _pickPdf) : _FilePreview(
              path: _filePath!,
              onRemove: () => setState(() => _filePath = null),
            ),

            const SizedBox(height: 20),

            // ── Title ─────────────────────────────────────────────────────
            TextFormField(
              controller: _titleCtrl,
              decoration: const InputDecoration(
                labelText: 'Document Title *',
                hintText: 'e.g. Passport, Degree Certificate',
                prefixIcon: Icon(Icons.title),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Title is required' : null,
            ),

            const SizedBox(height: 16),

            // ── Category ──────────────────────────────────────────────────
            DropdownButtonFormField<DocumentCategory>(
              value: _category,
              decoration: const InputDecoration(
                labelText: 'Category',
                prefixIcon: Icon(Icons.category_outlined),
              ),
              items: DocumentCategory.values.map((cat) {
                return DropdownMenuItem(
                  value: cat,
                  child: Row(
                    children: [
                      Icon(cat.icon, color: cat.color, size: 18),
                      const SizedBox(width: 10),
                      Text(cat.displayName),
                    ],
                  ),
                );
              }).toList(),
              onChanged: (v) => setState(() => _category = v!),
            ),

            const SizedBox(height: 16),

            // ── Tags ──────────────────────────────────────────────────────
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _tagCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Add Tags',
                      hintText: 'e.g. important, 2024',
                      prefixIcon: Icon(Icons.tag),
                    ),
                    onSubmitted: (_) => _addTag(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _addTag,
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            if (_tags.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _tags
                    .map((t) => Chip(
                          label: Text(t),
                          onDeleted: () => setState(() => _tags.remove(t)),
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                        ))
                    .toList(),
              ),
            ],

            const SizedBox(height: 16),

            // ── Description ───────────────────────────────────────────────
            TextFormField(
              controller: _descCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Description (optional)',
                prefixIcon: Icon(Icons.description_outlined),
                alignLabelWithHint: true,
              ),
            ),

            const SizedBox(height: 16),

            // ── Notes ─────────────────────────────────────────────────────
            TextFormField(
              controller: _notesCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Notes (optional)',
                prefixIcon: Icon(Icons.note_outlined),
                alignLabelWithHint: true,
              ),
            ),

            const SizedBox(height: 20),

            // ── Expiry ────────────────────────────────────────────────────
            _SectionLabel('Expiry & Reminders'),
            const SizedBox(height: 10),
            GestureDetector(
              onTap: _pickExpiry,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF1E2130)
                      : const Color(0xFFEEF1F8),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Icon(Icons.event_outlined,
                        color: scheme.onSurface.withOpacity(0.5)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _expiryDate == null
                            ? 'Set expiry date (optional)'
                            : 'Expires: ${_expiryDate!.day}/${_expiryDate!.month}/${_expiryDate!.year}',
                        style: TextStyle(
                          color: _expiryDate == null
                              ? scheme.onSurface.withOpacity(0.4)
                              : scheme.onSurface,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    if (_expiryDate != null)
                      GestureDetector(
                        onTap: () =>
                            setState(() => _expiryDate = null),
                        child: Icon(Icons.close,
                            color: scheme.onSurface.withOpacity(0.4),
                            size: 18),
                      ),
                  ],
                ),
              ),
            ),

            if (_expiryDate != null) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<int?>(
                value: _reminderDays,
                decoration: const InputDecoration(
                  labelText: 'Remind before expiry',
                  prefixIcon: Icon(Icons.notifications_outlined),
                ),
                items: const [
                  DropdownMenuItem(value: null, child: Text('No reminder')),
                  DropdownMenuItem(value: 7, child: Text('7 days before')),
                  DropdownMenuItem(value: 14, child: Text('14 days before')),
                  DropdownMenuItem(value: 30, child: Text('30 days before')),
                  DropdownMenuItem(value: 60, child: Text('60 days before')),
                ],
                onChanged: (v) => setState(() => _reminderDays = v),
              ),
            ],

            const SizedBox(height: 32),

            // ── Save ──────────────────────────────────────────────────────
            SizedBox(
              height: 52,
              child: FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child:
                            CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : const Text('Save Document',
                        style: TextStyle(fontSize: 16)),
              ),
            ),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

class _FilePicker extends StatelessWidget {
  final void Function(ImageSource) onPick;
  final VoidCallback onPickPdf;

  const _FilePicker({required this.onPick, required this.onPickPdf});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      height: 160,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A1D26) : const Color(0xFFF5F7FB),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: scheme.primary.withOpacity(0.3),
          style: BorderStyle.solid,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.upload_file_outlined,
              size: 40, color: scheme.primary.withOpacity(0.5)),
          const SizedBox(height: 12),
          const Text('Select a file to add',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _PickButton(
                icon: Icons.camera_alt_outlined,
                label: 'Camera',
                onTap: () => onPick(ImageSource.camera),
              ),
              const SizedBox(width: 10),
              _PickButton(
                icon: Icons.photo_library_outlined,
                label: 'Gallery',
                onTap: () => onPick(ImageSource.gallery),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PickButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _PickButton(
      {required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 16),
      label: Text(label, style: const TextStyle(fontSize: 13)),
    );
  }
}

class _FilePreview extends StatelessWidget {
  final String path;
  final VoidCallback onRemove;

  const _FilePreview({required this.path, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ext = path.toLowerCase().split('.').last;
    final isPdf = ext == 'pdf';
    final isImage = ['jpg', 'jpeg', 'png', 'webp', 'gif'].contains(ext);

    return Container(
      height: 160,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: scheme.primary.withOpacity(0.3),
        ),
        color: isDark ? const Color(0xFF1A1D26) : const Color(0xFFF5F7FB),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: isImage
                  ? Image.file(File(path), fit: BoxFit.cover)
                  : Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            isPdf
                                ? Icons.picture_as_pdf
                                : Icons.insert_drive_file_outlined,
                            size: 48,
                            color: isPdf
                                ? const Color(0xFFE53935)
                                : scheme.primary,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            path.split('/').last,
                            style: TextStyle(
                              fontSize: 12,
                              color: scheme.onSurface.withOpacity(0.6),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
            ),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: GestureDetector(
              onTap: onRemove,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  color: Colors.black54,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close, color: Colors.white, size: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel(this.label);

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: Theme.of(context).colorScheme.onSurface,
      ),
    );
  }
}
