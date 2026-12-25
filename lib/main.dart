
import 'package:flutter/material.dart';
void main()=>runApp(const SmartOfficePro());
class SmartOfficePro extends StatelessWidget{const SmartOfficePro({super.key});
@override Widget build(BuildContext c)=>MaterialApp(title:'SMART OFFICE PRO',
theme:ThemeData(useMaterial3:true,colorSchemeSeed:Colors.indigo),
darkTheme:ThemeData.dark(useMaterial3:true),
home:Directionality(textDirection:TextDirection.rtl,child:Scaffold(
appBar:AppBar(title:const Text('SMART OFFICE PRO')),
body:GridView.count(crossAxisCount:2,padding:const EdgeInsets.all(16),children:[
for(final m in [('Smart Writer','مستند DOCX',Icons.description),('Smart Sheets','جدول XLSX',Icons.table_chart),('Smart Slides','عرض PPTX',Icons.slideshow),('Smart PDF','أدوات PDF',Icons.picture_as_pdf)])
Card(child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[Icon(m.$3,size:56),Text(m.$1,style:const TextStyle(fontSize:20,fontWeight:FontWeight.bold)),Text(m.$2)]))
]))));}
