import 'dart:io';
import 'package:flutter/material.dart';
import 'package:pocketvault/core/utils/format_utils.dart';
import 'package:pocketvault/features/document/data/document.dart';

class DocumentCard extends StatelessWidget {
  final Document document;
  final VoidCallback? onTap;
  final VoidCallback? onFavorite;
  final VoidCallback? onPin;
  final VoidCallback? onDelete;
  final bool compact;

  const DocumentCard({
    super.key,
    required this.document,
    this.onTap,
    this.onFavorite,
    this.onPin,
    this.onDelete,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cat = document.category;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // File type icon
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: _fileColor(document.fileType).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: _buildThumbnailOrIcon(document),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      document.title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurface,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: cat.color.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            cat.displayName,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: cat.color,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          FormatUtils.formatFileSize(document.fileSize),
                          style: TextStyle(
                            fontSize: 11,
                            color: scheme.onSurface.withOpacity(0.4),
                          ),
                        ),
                      ],
                    ),
                    if (!compact) ...[
                      const SizedBox(height: 2),
                      Text(
                        FormatUtils.formatRelativeDate(document.dateAdded),
                        style: TextStyle(
                          fontSize: 11,
                          color: scheme.onSurface.withOpacity(0.35),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Column(
                children: [
                  if (onFavorite != null)
                    GestureDetector(
                      onTap: onFavorite,
                      child: Icon(
                        document.isFavorite
                            ? Icons.favorite
                            : Icons.favorite_border,
                        color: document.isFavorite
                            ? Colors.red
                            : scheme.onSurface.withOpacity(0.3),
                        size: 18,
                      ),
                    ),
                  if (document.isPinned)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Icon(
                        Icons.push_pin,
                        color: scheme.primary,
                        size: 14,
                      ),
                    ),
                  if (document.isExpiringSoon) ...[
                    const SizedBox(height: 4),
                    Icon(
                      Icons.warning_amber_rounded,
                      color: Colors.orange,
                      size: 16,
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildThumbnailOrIcon(Document document) {
    if (document.fileType == DocFileType.image) {
      final file = File(document.filePath);
      if (file.existsSync()) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.file(
            file,
            width: 48,
            height: 48,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _fileIcon(document.fileType),
          ),
        );
      }
    }
    return _fileIcon(document.fileType);
  }

  Widget _fileIcon(DocFileType type) {
    return Icon(
      type == DocFileType.pdf
          ? Icons.picture_as_pdf
          : type == DocFileType.image
              ? Icons.image_outlined
              : Icons.insert_drive_file_outlined,
      color: _fileColor(type),
      size: 26,
    );
  }

  Color _fileColor(DocFileType type) {
    switch (type) {
      case DocFileType.pdf:
        return const Color(0xFFE53935);
      case DocFileType.image:
        return const Color(0xFF1E88E5);
      default:
        return const Color(0xFF546E7A);
    }
  }
}
