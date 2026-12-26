import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdfrx/pdfrx.dart';
import 'package:printing/printing.dart';

class PdfScreen extends StatefulWidget {
  const PdfScreen({super.key});

  @override
  State<PdfScreen> createState() => _PdfScreenState();
}

class _PdfScreenState extends State<PdfScreen> {
  Uint8List? _pdfBytes;
  String _fileName = 'smart_office_sample.pdf';
  int _docSeq = 0;
  bool _busy = false;

  void _msg(String text, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: error ? Colors.red.shade700 : null,
      ),
    );
  }

  Future<void> _openPdf() async {
    setState(() => _busy = true);
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      setState(() {
        _pdfBytes = bytes;
        _fileName = file.name;
        _docSeq++;
      });
      _msg('تم فتح ملف PDF: ${file.name}');
    } catch (e) {
      _msg('تعذر فتح PDF: $e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _createSamplePdf() async {
    final titleCtrl = TextEditingController(text: 'SMART OFFICE PRO');
    final bodyCtrl = TextEditingController(
      text: 'Created offline with Smart PDF Tools.\nDate: ${DateTime.now().toIso8601String().split("T").first}',
    );
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('إنشاء ملف PDF جديد'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'العنوان (إنجليزي)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: bodyCtrl,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'المحتوى (إنجليزي)'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('إنشاء')),
          ],
        ),
      ),
    );
    if (confirmed != true) {
      titleCtrl.dispose();
      bodyCtrl.dispose();
      return;
    }
    setState(() => _busy = true);
    try {
      final doc = pw.Document();
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (pw.Context context) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                titleCtrl.text.trim(),
                style: pw.TextStyle(fontSize: 26, fontWeight: pw.FontWeight.bold),
              ),
              pw.Divider(),
              pw.SizedBox(height: 16),
              pw.Text(bodyCtrl.text, style: const pw.TextStyle(fontSize: 14, lineSpacing: 6)),
            ],
          ),
        ),
      );
      final bytes = await doc.save();
      setState(() {
        _pdfBytes = bytes;
        _fileName = 'smart_office_document.pdf';
        _docSeq++;
      });
      _msg('تم إنشاء ملف PDF جاهز للعرض والمشاركة');
    } catch (e) {
      _msg('تعذر إنشاء PDF: $e', error: true);
    } finally {
      titleCtrl.dispose();
      bodyCtrl.dispose();
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _savePdf() async {
    final bytes = _pdfBytes;
    if (bytes == null) return;
    setState(() => _busy = true);
    try {
      final saved = await FilePicker.saveFile(
        fileName: _fileName,
        bytes: bytes,
        mimeType: 'application/pdf',
      );
      if (saved != null) _msg('تم حفظ الملف: $_fileName');
    } catch (e) {
      _msg('تعذر حفظ PDF: $e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _printPdf() async {
    final bytes = _pdfBytes;
    if (bytes == null) return;
    try {
      await Printing.layoutPdf(onLayout: (_) async => bytes);
    } catch (e) {
      _msg('تعذرت الطباعة: $e', error: true);
    }
  }

  Future<void> _sharePdf() async {
    final bytes = _pdfBytes;
    if (bytes == null) return;
    try {
      await Printing.sharePdf(bytes: bytes, filename: _fileName);
    } catch (e) {
      _msg('تعذرت المشاركة: $e', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _pdfBytes;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Smart PDF'),
          actions: [
            IconButton(
              tooltip: 'فتح PDF',
              icon: const Icon(Icons.folder_open),
              onPressed: _busy ? null : _openPdf,
            ),
            IconButton(
              tooltip: 'إنشاء PDF',
              icon: const Icon(Icons.note_add_outlined),
              onPressed: _busy ? null : _createSamplePdf,
            ),
            if (bytes != null) ...[
              IconButton(
                tooltip: 'طباعة',
                icon: const Icon(Icons.print),
                onPressed: _printPdf,
              ),
              IconButton(
                tooltip: 'مشاركة',
                icon: const Icon(Icons.share),
                onPressed: _sharePdf,
              ),
              IconButton(
                tooltip: 'حفظ',
                icon: const Icon(Icons.save),
                onPressed: _busy ? null : _savePdf,
              ),
            ],
          ],
        ),
        body: Column(
          children: [
            if (_busy) const LinearProgressIndicator(),
            Expanded(
              child: bytes == null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.picture_as_pdf_outlined,
                              size: 84,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'أدوات PDF المحلية',
                              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'افتح أي ملف PDF من جهازك لعرضه وطباعته ومشاركته، أو أنشئ ملف PDF جديداً دون إنترنت.',
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 24),
                            Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              alignment: WrapAlignment.center,
                              children: [
                                FilledButton.icon(
                                  onPressed: _busy ? null : _openPdf,
                                  icon: const Icon(Icons.folder_open),
                                  label: const Text('فتح ملف PDF'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: _busy ? null : _createSamplePdf,
                                  icon: const Icon(Icons.note_add_outlined),
                                  label: const Text('إنشاء PDF جديد'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    )
                  : PdfViewer.data(
                      bytes,
                      key: ValueKey('pdf-$_docSeq'),
                      sourceName: '$_fileName-$_docSeq',
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
