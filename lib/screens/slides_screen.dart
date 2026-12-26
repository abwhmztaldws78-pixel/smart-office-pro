import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../core/ooxml.dart';

class SlidesScreen extends StatefulWidget {
  const SlidesScreen({super.key});

  @override
  State<SlidesScreen> createState() => _SlidesScreenState();
}

class _SlidesScreenState extends State<SlidesScreen> {
  final List<SlideItem> _slides = [
    SlideItem(
      title: 'SMART OFFICE PRO',
      body: 'حزمة مكتبية متكاملة تعمل دون إنترنت\nدعم عربي RTL كامل',
    ),
    SlideItem(
      title: 'المزايا الرئيسية',
      body: '• محرر مستندات DOCX\n• جداول بيانات وصيغ XLSX\n• عروض تقديمية PPTX\n• عارض وأدوات PDF',
    ),
  ];
  int _index = 0;
  bool _busy = false;
  late final TextEditingController _titleCtrl;
  late final TextEditingController _bodyCtrl;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: _slides[_index].title);
    _bodyCtrl = TextEditingController(text: _slides[_index].body);
  }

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

  void _syncControllers() {
    _titleCtrl.text = _slides[_index].title;
    _bodyCtrl.text = _slides[_index].body;
  }

  void _selectSlide(int idx) {
    setState(() {
      _index = idx.clamp(0, _slides.length - 1);
      _syncControllers();
    });
  }

  void _addSlide() {
    setState(() {
      _slides.add(SlideItem(title: 'شريحة ${_slides.length + 1}', body: 'أضف المحتوى هنا...'));
      _index = _slides.length - 1;
      _syncControllers();
    });
  }

  void _deleteSlide() {
    if (_slides.length <= 1) {
      _msg('لا يمكن حذف آخر شريحة');
      return;
    }
    setState(() {
      _slides.removeAt(_index);
      if (_index >= _slides.length) _index = _slides.length - 1;
      _syncControllers();
    });
  }

  Future<void> _openPptx() async {
    setState(() => _busy = true);
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['pptx'],
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final loaded = readPptx(bytes);
      if (loaded.isEmpty) {
        _msg('لم يتم العثور على شرائح داخل الملف', error: true);
        return;
      }
      setState(() {
        _slides
          ..clear()
          ..addAll(loaded);
        _index = 0;
        _syncControllers();
      });
      _msg('تم فتح العرض: ${file.name} (${loaded.length} شريحة)');
    } catch (e) {
      _msg('تعذر فتح العرض: $e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _savePptx() async {
    setState(() => _busy = true);
    try {
      final bytes = Uint8List.fromList(makePptx(_slides));
      final saved = await FilePicker.saveFile(
        fileName: 'presentation.pptx',
        bytes: bytes,
        mimeType: 'application/vnd.openxmlformats-officedocument.presentationml.presentation',
      );
      if (saved != null) {
        _msg('تم حفظ العرض: presentation.pptx');
      }
    } catch (e) {
      _msg('تعذر حفظ العرض: $e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _startPresentation() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _PresentationMode(slides: _slides, initialIndex: _index),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final current = _slides[_index];
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Smart Slides'),
          actions: [
            IconButton(
              tooltip: 'تشغيل العرض',
              icon: const Icon(Icons.play_arrow),
              onPressed: _startPresentation,
            ),
            IconButton(
              tooltip: 'فتح PPTX',
              icon: const Icon(Icons.folder_open),
              onPressed: _busy ? null : _openPptx,
            ),
            IconButton(
              tooltip: 'حفظ PPTX',
              icon: const Icon(Icons.save),
              onPressed: _busy ? null : _savePptx,
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            if (_busy) const LinearProgressIndicator(),
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.indigo.shade700, Colors.indigo.shade400],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: const [
                    BoxShadow(color: Colors.black26, blurRadius: 10, offset: Offset(0, 4)),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      current.title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: SingleChildScrollView(
                        child: Text(
                          current.body,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white70, fontSize: 15, height: 1.5),
                        ),
                      ),
                    ),
                    Text(
                      '${_index + 1} / ${_slides.length}',
                      textAlign: TextAlign.left,
                      style: const TextStyle(color: Colors.white60, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton.filledTonal(
                  tooltip: 'السابق',
                  onPressed: _index > 0 ? () => _selectSlide(_index - 1) : null,
                  icon: const Icon(Icons.chevron_right),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: _addSlide,
                  icon: const Icon(Icons.add),
                  label: const Text('شريحة'),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: _deleteSlide,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('حذف'),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: 'التالي',
                  onPressed: _index < _slides.length - 1 ? () => _selectSlide(_index + 1) : null,
                  icon: const Icon(Icons.chevron_left),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(
                labelText: 'عنوان الشريحة',
                border: OutlineInputBorder(),
              ),
              onChanged: (v) => setState(() => _slides[_index].title = v),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _bodyCtrl,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'محتوى الشريحة',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
              onChanged: (v) => setState(() => _slides[_index].body = v),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 58,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _slides.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final active = i == _index;
                  return InkWell(
                    onTap: () => _selectSlide(i),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: 110,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: active ? Colors.indigo.shade100 : Theme.of(context).colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: active ? Colors.indigo : Colors.transparent,
                          width: 2,
                        ),
                      ),
                      child: Text(
                        '${i + 1}. ${_slides[i].title}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PresentationMode extends StatefulWidget {
  final List<SlideItem> slides;
  final int initialIndex;
  const _PresentationMode({required this.slides, required this.initialIndex});

  @override
  State<_PresentationMode> createState() => _PresentationModeState();
}

class _PresentationModeState extends State<_PresentationMode> {
  late final PageController _pageCtrl;
  late int _page;

  @override
  void initState() {
    super.initState();
    _page = widget.initialIndex;
    _pageCtrl = PageController(initialPage: _page);
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.indigo.shade900,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          title: Text('عرض الشرائح (${_page + 1}/${widget.slides.length})'),
        ),
        body: PageView.builder(
          controller: _pageCtrl,
          itemCount: widget.slides.length,
          onPageChanged: (i) => setState(() => _page = i),
          itemBuilder: (_, i) {
            final s = widget.slides[i];
            return Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    s.title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    s.body,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70, fontSize: 20, height: 1.6),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
