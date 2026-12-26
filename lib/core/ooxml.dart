// OOXML = ZIP of XML. Reads and writes real .docx, .xlsx, and .pptx files
// completely offline with no server or LibreOffice required.
import 'dart:convert';
import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

String esc(String s) => s
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&apos;');

List<int> zipOf(Map<String, String> parts) {
  final a = Archive();
  parts.forEach((k, v) {
    final b = utf8.encode(v);
    a.addFile(ArchiveFile(k, b.length, b));
  });
  return ZipEncoder().encode(a);
}

String? _readPart(Archive archive, String name) {
  final normalized = name.toLowerCase();
  for (final f in archive.files) {
    if (f.isFile && f.name.toLowerCase() == normalized) {
      final data = f.content as List<int>;
      return utf8.decode(data, allowMalformed: true);
    }
  }
  return null;
}

// ---------------------------------------------------------------------------
// DOCX (Word)
// ---------------------------------------------------------------------------

List<int> makeDocx(List<String> paragraphs, {bool rtl = true}) => zipOf({
      '[Content_Types].xml':
          '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
          '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
          '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
          '<Default Extension="xml" ContentType="application/xml"/>'
          '<Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>'
          '</Types>',
      '_rels/.rels':
          '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
          '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
          '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>'
          '</Relationships>',
      'word/document.xml':
          '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
          '<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">'
          '<w:body>'
          '${paragraphs.map((p) => '<w:p><w:pPr><w:bidi w:val="${rtl ? 1 : 0}"/></w:pPr><w:r><w:t xml:space="preserve">${esc(p)}</w:t></w:r></w:p>').join()}'
          '<w:sectPr/></w:body></w:document>',
    });

List<String> readDocx(List<int> bytes) {
  final archive = ZipDecoder().decodeBytes(bytes);
  final xmlText = _readPart(archive, 'word/document.xml');
  if (xmlText == null) {
    throw const FormatException('Invalid DOCX: missing word/document.xml');
  }
  final doc = XmlDocument.parse(xmlText);
  final paragraphs = <String>[];
  for (final p in doc.descendants.whereType<XmlElement>()) {
    if (p.name.local == 'p') {
      final buf = StringBuffer();
      for (final node in p.descendants.whereType<XmlElement>()) {
        if (node.name.local == 't') {
          buf.write(node.innerText);
        } else if (node.name.local == 'tab') {
          buf.write('\t');
        } else if (node.name.local == 'br') {
          buf.write('\n');
        }
      }
      paragraphs.add(buf.toString());
    }
  }
  return paragraphs;
}

// ---------------------------------------------------------------------------
// XLSX (Excel)
// ---------------------------------------------------------------------------

int _colIndex(String ref) => ref
    .toUpperCase()
    .replaceAll(RegExp(r'[0-9]'), '')
    .codeUnits
    .fold(0, (acc, c) => acc * 26 + c - 64);

int _rowIndex(String ref) =>
    int.tryParse(ref.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

List<int> makeXlsx(Map<String, String> cells) {
  final rows = <int, List<MapEntry<String, String>>>{};
  for (final entry in cells.entries) {
    final val = entry.value.trim();
    if (val.isEmpty) continue;
    final ref = entry.key.toUpperCase();
    final r = _rowIndex(ref);
    if (r <= 0) continue;
    rows.putIfAbsent(r, () => []).add(MapEntry(ref, val));
  }
  final sortedRowKeys = rows.keys.toList()..sort();
  final sheetData = StringBuffer();
  for (final r in sortedRowKeys) {
    final entries = rows[r]!
      ..sort((a, b) => _colIndex(a.key).compareTo(_colIndex(b.key)));
    sheetData.write('<row r="$r">');
    for (final e in entries) {
      final ref = e.key;
      final v = e.value;
      if (v.startsWith('=')) {
        sheetData.write('<c r="$ref"><f>${esc(v.substring(1))}</f><v></v></c>');
      } else if (double.tryParse(v) != null) {
        sheetData.write('<c r="$ref" t="n"><v>${esc(v)}</v></c>');
      } else {
        sheetData.write(
          '<c r="$ref" t="inlineStr"><is><t xml:space="preserve">${esc(v)}</t></is></c>',
        );
      }
    }
    sheetData.write('</row>');
  }

  return zipOf({
    '[Content_Types].xml':
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="xml" ContentType="application/xml"/>'
        '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
        '<Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'
        '</Types>',
    '_rels/.rels':
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>'
        '</Relationships>',
    'xl/workbook.xml':
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" '
        'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">'
        '<sheets><sheet name="Sheet1" sheetId="1" r:id="rId1"/></sheets>'
        '</workbook>',
    'xl/_rels/workbook.xml.rels':
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>'
        '</Relationships>',
    'xl/worksheets/sheet1.xml':
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
        '<sheetData>${sheetData.toString()}</sheetData>'
        '</worksheet>',
  });
}

Map<String, String> readXlsx(List<int> bytes) {
  final archive = ZipDecoder().decodeBytes(bytes);

  final sharedStrings = <String>[];
  final ssXml = _readPart(archive, 'xl/sharedStrings.xml');
  if (ssXml != null) {
    final ssDoc = XmlDocument.parse(ssXml);
    for (final si in ssDoc.descendants.whereType<XmlElement>()) {
      if (si.name.local == 'si') {
        final buf = StringBuffer();
        for (final t in si.descendants.whereType<XmlElement>()) {
          if (t.name.local == 't') buf.write(t.innerText);
        }
        sharedStrings.add(buf.toString());
      }
    }
  }

  final sheetXml = _readPart(archive, 'xl/worksheets/sheet1.xml');
  if (sheetXml == null) {
    throw const FormatException('Invalid XLSX: missing xl/worksheets/sheet1.xml');
  }
  final doc = XmlDocument.parse(sheetXml);
  final result = <String, String>{};
  for (final c in doc.descendants.whereType<XmlElement>()) {
    if (c.name.local != 'c') continue;
    final ref = c.getAttribute('r')?.toUpperCase();
    if (ref == null) continue;
    final type = c.getAttribute('t');
    XmlElement? fEl;
    XmlElement? vEl;
    XmlElement? isEl;
    for (final child in c.children.whereType<XmlElement>()) {
      if (child.name.local == 'f') fEl = child;
      if (child.name.local == 'v') vEl = child;
      if (child.name.local == 'is') isEl = child;
    }
    if (fEl != null && fEl.innerText.trim().isNotEmpty) {
      result[ref] = '=${fEl.innerText.trim()}';
    } else if (type == 's' && vEl != null) {
      final idx = int.tryParse(vEl.innerText.trim());
      if (idx != null && idx >= 0 && idx < sharedStrings.length) {
        result[ref] = sharedStrings[idx];
      }
    } else if (type == 'inlineStr' && isEl != null) {
      final buf = StringBuffer();
      for (final t in isEl.descendants.whereType<XmlElement>()) {
        if (t.name.local == 't') buf.write(t.innerText);
      }
      result[ref] = buf.toString();
    } else if (vEl != null) {
      result[ref] = vEl.innerText;
    }
  }
  return result;
}

// ---------------------------------------------------------------------------
// PPTX (PowerPoint)
// ---------------------------------------------------------------------------

class SlideItem {
  String title;
  String body;
  SlideItem({required this.title, this.body = ''});
}

List<int> makePptx(List<SlideItem> slides) {
  final list = slides.isEmpty ? [SlideItem(title: 'SMART OFFICE PRO')] : slides;
  final parts = <String, String>{};

  final contentTypesOverrides = StringBuffer()
    ..write(
      '<Override PartName="/ppt/presentation.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.presentation.main+xml"/>',
    );
  final presRels = StringBuffer();
  final sldIds = StringBuffer();

  for (var i = 0; i < list.length; i++) {
    final idx = i + 1;
    final rId = 'rId$idx';
    final sldId = 256 + i;
    contentTypesOverrides.write(
      '<Override PartName="/ppt/slides/slide$idx.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.slide+xml"/>',
    );
    presRels.write(
      '<Relationship Id="$rId" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slide" Target="slides/slide$idx.xml"/>',
    );
    sldIds.write('<p:sldId id="$sldId" r:id="$rId"/>');

    final bodyParagraphs = list[i].body
        .split('\n')
        .map(
          (line) =>
              '<a:p><a:r><a:rPr lang="ar-SA" sz="2000"/><a:t>${esc(line)}</a:t></a:r></a:p>',
        )
        .join();

    parts['ppt/slides/slide$idx.xml'] =
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<p:sld xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" '
        'xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main" '
        'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">'
        '<p:cSld><p:spTree>'
        '<p:nvGrpSpPr><p:cNvPr id="1" name=""/><p:cNvGrpSpPr/><p:nvPr/></p:nvGrpSpPr>'
        '<p:grpSpPr/>'
        '<p:sp><p:nvSpPr><p:cNvPr id="2" name="Title"/><p:cNvSpPr/><p:nvPr><p:ph type="title"/></p:nvPr></p:nvSpPr>'
        '<p:spPr/><p:txBody><a:bodyPr/><a:lstStyle/>'
        '<a:p><a:r><a:rPr lang="ar-SA" sz="3600" b="1"/><a:t>${esc(list[i].title)}</a:t></a:r></a:p>'
        '</p:txBody></p:sp>'
        '<p:sp><p:nvSpPr><p:cNvPr id="3" name="Content"/><p:cNvSpPr/><p:nvPr><p:ph idx="1"/></p:nvPr></p:nvSpPr>'
        '<p:spPr/><p:txBody><a:bodyPr/><a:lstStyle/>$bodyParagraphs</p:txBody></p:sp>'
        '</p:spTree></p:cSld><p:clrMapOvr><a:masterClrMapping/></p:clrMapOvr></p:sld>';
  }

  parts['[Content_Types].xml'] =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
      '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
      '<Default Extension="xml" ContentType="application/xml"/>'
      '$contentTypesOverrides'
      '</Types>';
  parts['_rels/.rels'] =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="ppt/presentation.xml"/>'
      '</Relationships>';
  parts['ppt/presentation.xml'] =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<p:presentation xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" '
      'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" '
      'xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main">'
      '<p:sldIdLst>$sldIds</p:sldIdLst>'
      '<p:sldSz cx="12192000" cy="6858000"/>'
      '<p:notesSz cx="6858000" cy="9144000"/>'
      '</p:presentation>';
  parts['ppt/_rels/presentation.xml.rels'] =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      '$presRels'
      '</Relationships>';

  return zipOf(parts);
}

List<SlideItem> readPptx(List<int> bytes) {
  final archive = ZipDecoder().decodeBytes(bytes);
  final slidePattern = RegExp(r'^ppt/slides/slide(\d+)\.xml$', caseSensitive: false);
  final slideEntries = <({int index, ArchiveFile file})>[];
  for (final f in archive.files) {
    if (!f.isFile) continue;
    final m = slidePattern.firstMatch(f.name);
    if (m != null) {
      slideEntries.add((index: int.parse(m.group(1)!), file: f));
    }
  }
  slideEntries.sort((a, b) => a.index.compareTo(b.index));

  final slides = <SlideItem>[];
  for (final entry in slideEntries) {
    final xmlText = utf8.decode(entry.file.content as List<int>, allowMalformed: true);
    final doc = XmlDocument.parse(xmlText);
    final texts = <String>[];
    for (final sp in doc.descendants.whereType<XmlElement>()) {
      if (sp.name.local != 'sp') continue;
      final pLines = <String>[];
      for (final p in sp.descendants.whereType<XmlElement>()) {
        if (p.name.local != 'p') continue;
        final buf = StringBuffer();
        for (final t in p.descendants.whereType<XmlElement>()) {
          if (t.name.local == 't') buf.write(t.innerText);
        }
        final line = buf.toString().trim();
        if (line.isNotEmpty) pLines.add(line);
      }
      if (pLines.isNotEmpty) texts.add(pLines.join('\n'));
    }
    if (texts.isEmpty) {
      slides.add(SlideItem(title: 'شريحة ${entry.index}', body: ''));
    } else if (texts.length == 1) {
      slides.add(SlideItem(title: texts.first, body: ''));
    } else {
      slides.add(SlideItem(title: texts.first, body: texts.sublist(1).join('\n\n')));
    }
  }
  return slides;
}
