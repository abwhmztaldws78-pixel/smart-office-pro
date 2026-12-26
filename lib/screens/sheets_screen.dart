import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../core/formula_engine.dart';
import '../core/ooxml.dart';

class SheetsScreen extends StatefulWidget {
  const SheetsScreen({super.key});

  @override
  State<SheetsScreen> createState() => _SheetsScreenState();
}

class _SheetsScreenState extends State<SheetsScreen> {
  static const List<String> _cols = ['A', 'B', 'C', 'D', 'E', 'F'];
  static const int _rowCount = 12;

  final Map<String, String> _raw = {
    'A1': '10',
    'A2': '20',
    'A3': '30',
    'A4': '=SUM(A1:A3)',
    'A5': '=AVERAGE(A1:A3)',
    'A6': '=IF(A4>50,1,0)',
    'B1': '15',
    'B2': '25',
    'B3': '=B1+B2',
  };

  String _selected = 'A4';
  late final TextEditingController _formulaCtrl;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _formulaCtrl = TextEditingController(text: _raw[_selected] ?? '');
  }

  @override
  void dispose() {
    _formulaCtrl.dispose();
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

  String _displayValue(String ref) {
    final val = _raw[ref] ?? '';
    if (val.isEmpty) return '';
    if (!val.trim().startsWith('=')) return val;
    try {
      final engine = FormulaEngine(
        _raw.map((k, v) => MapEntry(k, double.tryParse(v) ?? v)),
      );
      final res = engine.eval(val);
      if (res == res.roundToDouble() && res.isFinite) {
        return res.toInt().toString();
      }
      return res.toStringAsFixed(2);
    } catch (_) {
      return '#ERR';
    }
  }

  void _selectCell(String ref) {
    setState(() {
      _selected = ref;
      _formulaCtrl.text = _raw[ref] ?? '';
    });
  }

  void _applyFormula([String? override]) {
    final value = (override ?? _formulaCtrl.text).trim();
    setState(() {
      if (value.isEmpty) {
        _raw.remove(_selected);
      } else {
        _raw[_selected] = value;
      }
      _formulaCtrl.text = value;
    });
  }

  void _insertSnippet(String snippet) {
    _formulaCtrl.text = snippet;
    _formulaCtrl.selection = TextSelection.collapsed(offset: snippet.length);
  }

  Future<void> _openXlsx() async {
    setState(() => _busy = true);
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['xlsx'],
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final loaded = readXlsx(bytes);
      setState(() {
        _raw
          ..clear()
          ..addAll(loaded);
        _formulaCtrl.text = _raw[_selected] ?? '';
      });
      _msg('تم فتح الجدول: ${file.name} (${loaded.length} خلية)');
    } catch (e) {
      _msg('تعذر فتح الجدول: $e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveXlsx() async {
    setState(() => _busy = true);
    try {
      final bytes = Uint8List.fromList(makeXlsx(_raw));
      final saved = await FilePicker.saveFile(
        fileName: 'spreadsheet.xlsx',
        bytes: bytes,
        mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      );
      if (saved != null) {
        _msg('تم حفظ الجدول: spreadsheet.xlsx');
      }
    } catch (e) {
      _msg('تعذر حفظ الجدول: $e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Smart Sheets'),
          actions: [
            IconButton(
              tooltip: 'فتح XLSX',
              icon: const Icon(Icons.folder_open),
              onPressed: _busy ? null : _openXlsx,
            ),
            IconButton(
              tooltip: 'حفظ XLSX',
              icon: const Icon(Icons.save),
              onPressed: _busy ? null : _saveXlsx,
            ),
          ],
        ),
        body: Column(
          children: [
            if (_busy) const LinearProgressIndicator(),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: cs.primaryContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _selected,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: cs.onPrimaryContainer,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _formulaCtrl,
                        onSubmitted: (_) => _applyFormula(),
                        decoration: const InputDecoration(
                          prefixText: 'fx  ',
                          hintText: 'قيمة أو صيغة مثل =SUM(A1:A3)',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    FilledButton(
                      onPressed: () => _applyFormula(),
                      child: const Icon(Icons.check),
                    ),
                  ],
                ),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Row(
                children: [
                  for (final f in [
                    '=SUM(A1:A3)',
                    '=AVERAGE(A1:A3)',
                    '=MIN(A1:A3)',
                    '=MAX(A1:A3)',
                    '=IF(A1>5,1,0)',
                  ])
                    Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: ActionChip(
                        label: Text(f, textDirection: TextDirection.ltr),
                        onPressed: () => _insertSnippet(f),
                      ),
                    ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: SingleChildScrollView(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Table(
                      defaultColumnWidth: const FixedColumnWidth(92),
                      border: TableBorder.all(color: cs.outlineVariant),
                      children: [
                        TableRow(
                          decoration: BoxDecoration(color: cs.surfaceContainerHighest),
                          children: [
                            const SizedBox(width: 44, height: 36),
                            for (final col in _cols)
                              Container(
                                height: 36,
                                alignment: Alignment.center,
                                child: Text(
                                  col,
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                          ],
                        ),
                        for (var r = 1; r <= _rowCount; r++)
                          TableRow(
                            children: [
                              Container(
                                height: 42,
                                alignment: Alignment.center,
                                color: cs.surfaceContainerHighest,
                                child: Text(
                                  '$r',
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                              for (final col in _cols)
                                _buildCell('$col$r', cs),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              color: cs.surfaceContainerHighest,
              child: Text(
                'الخلية: $_selected  •  القيمة الخام: ${_raw[_selected] ?? "(فارغة)"}  •  الناتج: ${_displayValue(_selected)}',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCell(String ref, ColorScheme cs) {
    final isSelected = ref == _selected;
    final raw = _raw[ref] ?? '';
    final isFormula = raw.trim().startsWith('=');
    return InkWell(
      onTap: () => _selectCell(ref),
      child: Container(
        height: 42,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        alignment: Alignment.centerLeft,
        decoration: BoxDecoration(
          color: isSelected ? cs.primaryContainer.withAlpha(140) : null,
          border: isSelected ? Border.all(color: cs.primary, width: 2) : null,
        ),
        child: Text(
          _displayValue(ref),
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontWeight: isFormula ? FontWeight.bold : FontWeight.normal,
            color: isFormula ? cs.primary : null,
          ),
        ),
      ),
    );
  }
}
