import 'dart:convert';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../core/ooxml.dart';

class WriterScreen extends StatefulWidget {
  const WriterScreen({super.key});

  @override
  State<WriterScreen> createState() => _WriterScreenState();
}

class _WriterScreenState extends State<WriterScreen> {
  final TextEditingController _titleCtrl = TextEditingController(text: 'مستند جديد');
  final TextEditingController _bodyCtrl = TextEditingController(
    text: 'مرحباً بك في SMART OFFICE PRO\n'
        'يمكنك كتابة وتحرير المستندات العربية والإنجليزية وحفظها بصيغة DOCX حقيقية أو فتح ملفات DOCX من جهازك.',
  );
  bool _rtl = true;
  bool _busy = false;
  String? _fileName;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _bodyCtrl.dispose();
    super.dispose();
  }

  void _msg(String text, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: error ? Colors.red.shade700 : null,
      ),
    );
  }

  Future<void> _openDocx() async {
    setState(() => _busy = true);
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['docx', 'txt'],
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final lower = file.name.toLowerCase();
      if (lower.endsWith('.txt')) {
        _bodyCtrl.text = utf8.decode(bytes, allowMalformed: true);
      } else {
        final paragraphs = readDocx(bytes);
        _bodyCtrl.text = paragraphs.join('\n');
      }
      setState(() {
        _fileName = file.name;
        _titleCtrl.text = file.name.replaceAll(RegExp(r'\.(docx|txt)$', caseSensitive: false), '');
      });
      _msg('تم فتح الملف: ${file.name}');
    } catch (e) {
      _msg('تعذر فتح الملف: $e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveDocx() async {
    setState(() => _busy = true);
    try {
      final title = _titleCtrl.text.trim().isEmpty ? 'document' : _titleCtrl.text.trim();
      final safeName = title.endsWith('.docx') ? title : '$title.docx';
      final paragraphs = _bodyCtrl.text.split('\n');
      final bytes = Uint8List.fromList(makeDocx(paragraphs, rtl: _rtl));
      final savedUri = await FilePicker.saveFile(
        fileName: safeName,
        bytes: bytes,
        mimeType: 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      );
      if (savedUri != null) {
        setState(() => _fileName = safeName);
        _msg('تم حفظ المستند: $safeName');
      }
    } catch (e) {
      _msg('تعذر حفظ الملف: $e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  int get _wordCount {
    final trimmed = _bodyCtrl.text.trim();
    if (trimmed.isEmpty) return 0;
    return trimmed.split(RegExp(r'\s+')).length;
  }

  @override
  Widget build(BuildContext context) {
    final dir = _rtl ? TextDirection.rtl : TextDirection.ltr;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Smart Writer'),
          actions: [
            IconButton(
              tooltip: _rtl ? 'تحويل إلى LTR' : 'تحويل إلى RTL',
              icon: Icon(_rtl ? Icons.format_textdirection_r_to_l : Icons.format_textdirection_l_to_r),
              onPressed: () => setState(() => _rtl = !_rtl),
            ),
            IconButton(
              tooltip: 'فتح DOCX / TXT',
              icon: const Icon(Icons.folder_open),
              onPressed: _busy ? null : _openDocx,
            ),
            IconButton(
              tooltip: 'حفظ DOCX',
              icon: const Icon(Icons.save),
              onPressed: _busy ? null : _saveDocx,
            ),
          ],
        ),
        body: Column(
          children: [
            if (_busy) const LinearProgressIndicator(),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
              child: TextField(
                controller: _titleCtrl,
                textDirection: dir,
                decoration: InputDecoration(
                  labelText: 'عنوان المستند',
                  prefixIcon: const Icon(Icons.description_outlined),
                  border: const OutlineInputBorder(),
                  isDense: true,
                  helperText: _fileName == null ? null : 'الملف الحالي: $_fileName',
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Row(
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.folder_open, size: 18),
                    label: const Text('فتح'),
                    onPressed: _busy ? null : _openDocx,
                  ),
                  const SizedBox(width: 8),
                  ActionChip(
                    avatar: const Icon(Icons.save_alt, size: 18),
                    label: const Text('حفظ DOCX'),
                    onPressed: _busy ? null : _saveDocx,
                  ),
                  const SizedBox(width: 8),
                  ActionChip(
                    avatar: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('مسح'),
                    onPressed: () {
                      _bodyCtrl.clear();
                      setState(() => _fileName = null);
                    },
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: TextField(
                  controller: _bodyCtrl,
                  textDirection: dir,
                  maxLines: null,
                  expands: true,
                  textAlignVertical: TextAlignVertical.top,
                  style: const TextStyle(fontSize: 16, height: 1.6),
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText: 'ابدأ الكتابة هنا...',
                    border: InputBorder.none,
                  ),
                ),
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('الكلمات: $_wordCount  •  الأحرف: ${_bodyCtrl.text.length}'),
                  Text(_rtl ? 'RTL' : 'LTR', style: const TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
