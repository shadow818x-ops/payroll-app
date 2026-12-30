import 'dart:io';
import 'dart:convert';
import 'package:excel/excel.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../data/models.dart';
import '../data/store.dart';

class ExportService {
  static Future<void> exportCsv(List<PayrollRecord> records) async {
    if (records.isEmpty) return;
    final buffer = StringBuffer()..write('\uFEFF');
    buffer.writeln('اسم الموظف,RIG,عدد الفترات,الفترات,إجمالي الأيام,الراتب الأساسي,البونص اليومي,الأساسي المستحق,إجمالي البونص,المجموع النهائي');
    for (final r in records) {
      final periodsStr = r.periods.map((p) => '${p.startDate}→${p.endDate} (${p.days}ي)').join('; ');
      final row = [
        _esc(r.employeeName),
        _esc(r.rigName),
        r.periods.length.toString(),
        _esc(periodsStr),
        r.workDays.toString(),
        r.monthlySalary.toString(),
        r.dailyBonus.toString(),
        r.earnedBase.toString(),
        r.earnedBonus.toString(),
        r.finalTotal.toString(),
      ].join(',');
      buffer.writeln(row);
    }
    final file = await _writeText('تقرير_رواتب.csv', buffer.toString());
    await Share.shareXFiles([XFile(file.path)], subject: 'تقرير الرواتب');
  }

  static Future<void> exportXlsx(List<PayrollRecord> records) async {
    if (records.isEmpty) return;
    final excel = Excel.createExcel();
    final sheet = excel['التفاصيل'];
    sheet.appendRow([
      TextCellValue('اسم الموظف'),
      TextCellValue('RIG'),
      TextCellValue('عدد الفترات'),
      TextCellValue('الفترات'),
      TextCellValue('إجمالي الأيام'),
      TextCellValue('الراتب الأساسي'),
      TextCellValue('البونص اليومي'),
      TextCellValue('الأساسي المستحق'),
      TextCellValue('إجمالي البونص'),
      TextCellValue('المجموع النهائي'),
    ]);
    double total = 0;
    for (final r in records) {
      final periodsStr = r.periods.map((p) => '${p.startDate}→${p.endDate} (${p.days}ي)').join('; ');
      sheet.appendRow([
        TextCellValue(r.employeeName),
        TextCellValue(r.rigName),
        IntCellValue(r.periods.length),
        TextCellValue(periodsStr),
        IntCellValue(r.workDays),
        DoubleCellValue(r.monthlySalary),
        DoubleCellValue(r.dailyBonus),
        DoubleCellValue(r.earnedBase),
        DoubleCellValue(r.earnedBonus),
        DoubleCellValue(r.finalTotal),
      ]);
      total += r.finalTotal;
    }
    sheet.appendRow([
      TextCellValue('الإجمالي'),
      TextCellValue(''), TextCellValue(''), TextCellValue(''), TextCellValue(''),
      TextCellValue(''), TextCellValue(''), TextCellValue(''), TextCellValue(''),
      DoubleCellValue(total),
    ]);

    // ملخص الموظفين
    final empSheet = excel['ملخص الموظفين'];
    empSheet.appendRow([
      TextCellValue('اسم الموظف'),
      TextCellValue('عدد السجلات'),
      TextCellValue('إجمالي الأيام'),
      TextCellValue('إجمالي المبالغ'),
    ]);
    final perEmp = <String, Map<String, dynamic>>{};
    for (final r in records) {
      final k = r.employeeName.isEmpty ? 'غير معروف' : r.employeeName;
      perEmp[k] ??= {'count': 0, 'days': 0, 'total': 0.0};
      perEmp[k]!['count'] = (perEmp[k]!['count'] as int) + 1;
      perEmp[k]!['days'] = (perEmp[k]!['days'] as int) + r.workDays;
      perEmp[k]!['total'] = (perEmp[k]!['total'] as double) + r.finalTotal;
    }
    final sortedKeys = perEmp.keys.toList()..sort();
    for (final k in sortedKeys) {
      empSheet.appendRow([
        TextCellValue(k),
        IntCellValue(perEmp[k]!['count'] as int),
        IntCellValue(perEmp[k]!['days'] as int),
        DoubleCellValue(perEmp[k]!['total'] as double),
      ]);
    }

    final bytes = excel.encode();
    if (bytes == null) return;
    final file = await _writeBytes('تقرير_رواتب.xlsx', bytes);
    await Share.shareXFiles([XFile(file.path)], subject: 'تقرير الرواتب');
  }

  static Future<void> exportBackup() async {
    final store = PayrollStore.instance;
    final data = {
      'app': 'payroll-app',
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'employees': store.employees.map((k, v) => MapEntry(k, v.toJson())),
      'records': store.records.map((r) => r.toJson()).toList(),
    };
    final file = await _writeText(
      'نسخة_احتياطية_${DateTime.now().toIso8601String().split('T').first}.json',
      json.encode(data),
    );
    await Share.shareXFiles([XFile(file.path)], subject: 'نسخة احتياطية');
  }

  static Future<File> _writeText(String name, String content) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$name');
    await file.writeAsString(content);
    return file;
  }

  static Future<File> _writeBytes(String name, List<int> bytes) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$name');
    await file.writeAsBytes(bytes);
    return file;
  }

  static String _esc(String s) {
    if (s.contains('"') || s.contains(',') || s.contains('\n')) {
      return '"${s.replaceAll('"', '""')}"';
    }
    return s;
  }
}