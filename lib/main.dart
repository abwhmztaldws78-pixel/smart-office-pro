import 'package:flutter/material.dart';
import 'screens/pdf_screen.dart';
import 'screens/sheets_screen.dart';
import 'screens/slides_screen.dart';
import 'screens/writer_screen.dart';

void main() => runApp(const SmartOfficePro());

class SmartOfficePro extends StatefulWidget {
  const SmartOfficePro({super.key});

  @override
  State<SmartOfficePro> createState() => _SmartOfficeProState();
}

class _SmartOfficeProState extends State<SmartOfficePro> {
  ThemeMode _themeMode = ThemeMode.system;

  void _toggleTheme() {
    setState(() {
      _themeMode = _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SMART OFFICE PRO',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.indigo,
        brightness: Brightness.light,
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.indigo,
        brightness: Brightness.dark,
      ),
      home: _HomeScreen(
        isDark: _themeMode == ThemeMode.dark,
        onToggleTheme: _toggleTheme,
      ),
    );
  }
}

class _ModuleItem {
  final String title;
  final String subtitle;
  final String description;
  final IconData icon;
  final Color color;
  final WidgetBuilder builder;

  const _ModuleItem({
    required this.title,
    required this.subtitle,
    required this.description,
    required this.icon,
    required this.color,
    required this.builder,
  });
}

class _HomeScreen extends StatelessWidget {
  final bool isDark;
  final VoidCallback onToggleTheme;

  const _HomeScreen({required this.isDark, required this.onToggleTheme});

  static final List<_ModuleItem> _modules = [
    _ModuleItem(
      title: 'Smart Writer',
      subtitle: 'مستند DOCX',
      description: 'إنشاء وتحرير وحفظ المستندات',
      icon: Icons.description_rounded,
      color: Colors.blue.shade700,
      builder: (_) => const WriterScreen(),
    ),
    _ModuleItem(
      title: 'Smart Sheets',
      subtitle: 'جدول XLSX',
      description: 'جداول بيانات وصيغ حسابية',
      icon: Icons.table_chart_rounded,
      color: Colors.green.shade700,
      builder: (_) => const SheetsScreen(),
    ),
    _ModuleItem(
      title: 'Smart Slides',
      subtitle: 'عرض PPTX',
      description: 'تصميم وتشغيل العروض التقديمية',
      icon: Icons.slideshow_rounded,
      color: Colors.deepOrange.shade600,
      builder: (_) => const SlidesScreen(),
    ),
    _ModuleItem(
      title: 'Smart PDF',
      subtitle: 'أدوات PDF',
      description: 'عرض وإنشاء ومشاركة PDF',
      icon: Icons.picture_as_pdf_rounded,
      color: Colors.red.shade700,
      builder: (_) => const PdfScreen(),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text(
            'SMART OFFICE PRO',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          actions: [
            IconButton(
              tooltip: isDark ? 'الوضع الفاتح' : 'الوضع الداكن',
              icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode),
              onPressed: onToggleTheme,
            ),
          ],
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cs.primaryContainer,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.work_outline_rounded, size: 36, color: cs.onPrimaryContainer),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'حزمتك المكتبية دون إنترنت',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: cs.onPrimaryContainer,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'اضغط على أي أداة للبدء فوراً',
                              style: TextStyle(
                                fontSize: 13,
                                color: cs.onPrimaryContainer.withAlpha(200),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: GridView.builder(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      mainAxisExtent: 195,
                    ),
                    itemCount: _modules.length,
                    itemBuilder: (context, i) {
                      final m = _modules[i];
                      return Card(
                        clipBehavior: Clip.antiAlias,
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: InkWell(
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(builder: m.builder),
                            );
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 64,
                                  height: 64,
                                  decoration: BoxDecoration(
                                    color: m.color.withAlpha(30),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Icon(m.icon, size: 38, color: m.color),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  m.title,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  m.subtitle,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: m.color,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  m.description,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: cs.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
