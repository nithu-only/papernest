import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdfx/pdfx.dart';
import 'package:share_plus/share_plus.dart';
import 'package:pocketvault/features/document/data/document.dart';
import 'package:pocketvault/features/document/providers/document_providers.dart';

class DocumentViewerScreen extends ConsumerWidget {
  final int documentId;
  final Document? document;
  const DocumentViewerScreen(
      {super.key, required this.documentId, this.document});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final docAsync = ref.watch(documentByIdProvider(documentId));
    final doc = document ?? docAsync.valueOrNull;

    if (doc == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return doc.fileType == DocFileType.pdf
        ? _PdfViewer(doc: doc)
        : _ImageViewer(doc: doc);
  }
}

class _PdfViewer extends StatefulWidget {
  final Document doc;
  const _PdfViewer({required this.doc});

  @override
  State<_PdfViewer> createState() => _PdfViewerState();
}

class _PdfViewerState extends State<_PdfViewer> {
  late PdfControllerPinch _controller;
  int _currentPage = 1;
  int _totalPages = 1;

  @override
  void initState() {
    super.initState();
    _controller = PdfControllerPinch(
      document: PdfDocument.openFile(widget.doc.filePath),
      initialPage: 1,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black87,
        foregroundColor: Colors.white,
        title: Text(widget.doc.title,
            style: const TextStyle(color: Colors.white, fontSize: 16)),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined, color: Colors.white),
            onPressed: () => Share.shareXFiles(
                [XFile(widget.doc.filePath)],
                text: widget.doc.title),
          ),
        ],
      ),
      body: Stack(
        children: [
          PdfViewPinch(
            controller: _controller,
            onPageChanged: (page) =>
                setState(() => _currentPage = page),
            onDocumentLoaded: (doc) =>
                setState(() => _totalPages = doc.pagesCount),
          ),
          Positioned(
            bottom: 24,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$_currentPage / $_totalPages',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ImageViewer extends StatelessWidget {
  final Document doc;
  const _ImageViewer({required this.doc});

  @override
  Widget build(BuildContext context) {
    final file = File(doc.filePath);

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black87,
        foregroundColor: Colors.white,
        title: Text(doc.title,
            style: const TextStyle(color: Colors.white, fontSize: 16)),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined, color: Colors.white),
            onPressed: () =>
                Share.shareXFiles([XFile(doc.filePath)], text: doc.title),
          ),
        ],
      ),
      body: Center(
        child: InteractiveViewer(
          minScale: 0.5,
          maxScale: 5.0,
          child: file.existsSync()
              ? Image.file(file, fit: BoxFit.contain)
              : const Icon(Icons.broken_image, color: Colors.white54, size: 80),
        ),
      ),
    );
  }
}
