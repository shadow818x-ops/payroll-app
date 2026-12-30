import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import '../data/store.dart';
import 'entry_screen.dart';
import 'records_screen.dart';
import 'dashboard_screen.dart';
import 'employees_screen.dart';
import '../services/export_service.dart';
import 'package:file_picker/file_picker.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('نظام رواتب الموظفين'),
        actions: [
          IconButton(
            icon: Icon(AppSettings.darkMode ? Icons.light_mode : Icons.dark_mode),
            tooltip: 'الوضع الليلي',
            onPressed: () => AppSettings.toggleCallback?.call(),
          ),
          IconButton(
            icon: const Icon(Icons.backup),
            tooltip: 'نسخة احتياطية',
            onPressed: () => _showBackupMenu(context),
          ),
        ],
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: [
          EntryScreen(onSaved: () => setState(() => _currentIndex = 1)),
          RecordsScreen(onEdit: (record) {
            PayrollStore.instance.startEdit(record);
            setState(() => _currentIndex = 0);
          }),
          const DashboardScreen(),
          const EmployeesScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (i) => setState(() => _currentIndex = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.edit_note), label: 'الإدخال'),
          NavigationDestination(icon: Icon(Icons.list_alt), label: 'السجلات'),
          NavigationDestination(icon: Icon(Icons.dashboard), label: 'اللوحة'),
          NavigationDestination(icon: Icon(Icons.people), label: 'الموظفون'),
        ],
      ),
    );
  }

  void _showBackupMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('💾 النسخة الاحتياطية', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.upload, color: Colors.green),
                title: const Text('تصدير نسخة احتياطية (JSON)'),
                onTap: () async {
                  Navigator.pop(ctx);
                  await ExportService.exportBackup();
                },
              ),
              ListTile(
                leading: const Icon(Icons.download, color: Colors.blue),
                title: const Text('استيراد من ملف JSON'),
                onTap: () async {
                  Navigator.pop(ctx);
                  await _importBackup(context);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _importBackup(BuildContext context) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (result == null || result.files.single.path == null) return;
      final file = await File(result.files.single.path!).readAsString();
      final data = json.decode(file) as Map<String, dynamic>;
      if (!mounted) return;
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('استيراد نسخة احتياطية'),
          content: Text('السجلات الجديدة: ${(data['records'] as List?)?.length ?? 0}\n\nسيتم إضافة السجلات الجديدة فقط (المكررة ستُتجاهل).'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('متابعة')),
          ],
        ),
      );
      if (confirm != true) return;
      final added = await PayrollStore.instance.importBackup(data);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تم استيراد $added سجل جديد')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('فشل الاستيراد: $e'), backgroundColor: Colors.red),
      );
    }
  }
}
