
// OOXML = ZIP of XML. This layer writes REAL .docx/.xlsx (open in Word/Excel)
// and reads paragraph/cell text back. No server, no LibreOffice required for basic files.
import 'dart:convert'; import 'package:archive/archive.dart';
String esc(String s)=>s.replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;');
List<int> zipOf(Map<String,String> parts){final a=Archive();parts.forEach((k,v){final b=utf8.encode(v);a.addFile(ArchiveFile(k,b.length,b));});return ZipEncoder().encode(a)!;}
List<int> makeDocx(List<String> paragraphs,{bool rtl=true})=>zipOf({
 '[Content_Types].xml':'<?xml version="1.0"?><Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/></Types>',
 '_rels/.rels':'<?xml version="1.0"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/></Relationships>',
 'word/document.xml':'<?xml version="1.0"?><w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:body>${paragraphs.map((p)=>'<w:p><w:pPr><w:bidi w:val="${rtl?1:0}"/></w:pPr><w:r><w:t xml:space="preserve">${esc(p)}</w:t></w:r></w:p>').join()}</w:body></w:document>'});
