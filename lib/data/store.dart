import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'models.dart';

class PayrollStore extends ChangeNotifier {
  static final PayrollStore instance = PayrollStore._();
  PayrollStore._();

  Map<String, Employee> employees = {};
  List<PayrollRecord> records = [];
  PayrollRecord? editingRecord;

  Future<File> _getFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/payroll_data.json');
  }

  Future<void> init() async {
    try {
      final file = await _getFile();
      if (!await file.exists()) return;
      final data = json.decode(await file.readAsString()) as Map<String, dynamic>;
      final empMap = data['employees'] as Map<String, dynamic>? ?? {};
      employees = empMap.map((k, v) => MapEntry(k, Employee.fromJson(v as Map<String, dynamic>)));
      final recList = data['records'] as List? ?? [];
      records = recList.map((e) => PayrollRecord.fromJson(e as Map<String, dynamic>)).toList();
    } catch (e) {
      debugPrint('Load error: $e');
    }
    notifyListeners();
  }

  Future<void> _save() async {
    try {
      final file = await _getFile();
      final data = {
        'employees': employees.map((k, v) => MapEntry(k, v.toJson())),
        'records': records.map((r) => r.toJson()).toList(),
      };
      await file.writeAsString(json.encode(data));
    } catch (e) {
      debugPrint('Save error: $e');
    }
  }

  Future<void> saveEmployee(Employee e) async {
    employees[e.name] = e;
    await _save();
    notifyListeners();
  }

  Future<void> deleteEmployee(String name) async {
    employees.remove(name);
    await _save();
    notifyListeners();
  }

  Future<void> updateEmployee(String oldName, Employee newEmp) async {
    if (oldName != newEmp.name) {
      employees.remove(oldName);
      for (int i = 0; i < records.length; i++) {
        if (records[i].employeeName == oldName) {
          records[i].employeeName = newEmp.name;
        }
      }
    }
    employees[newEmp.name] = newEmp;
    await _save();
    notifyListeners();
  }

  Future<void> saveRecord(PayrollRecord r) async {
    final idx = records.indexWhere((x) => x.id == r.id);
    if (idx != -1) {
      records[idx] = r;
    } else {
      records.insert(0, r);
    }
    await _save();
    notifyListeners();
  }

  Future<void> deleteRecord(String id) async {
    records.removeWhere((x) => x.id == id);
    await _save();
    notifyListeners();
  }

  void startEdit(PayrollRecord r) {
    editingRecord = r;
    notifyListeners();
  }

  void cancelEdit() {
    editingRecord = null;
    notifyListeners();
  }

  List<String> getAllEmployeeNames() {
    final names = <String>{};
    names.addAll(employees.keys);
    names.addAll(records.map((r) => r.employeeName).where((n) => n.isNotEmpty));
    final list = names.toList()..sort();
    return list;
  }

  List<String> getAllRigs() {
    return records.map((r) => r.rigName.trim()).where((n) => n.isNotEmpty).toSet().toList()..sort();
  }

  Future<int> importBackup(Map<String, dynamic> data) async {
    int added = 0;
    if (data['employees'] is Map) {
      final empMap = data['employees'] as Map<String, dynamic>;
      for (final e in empMap.entries) {
        if (!employees.containsKey(e.key)) {
          employees[e.key] = Employee.fromJson(e.value as Map<String, dynamic>);
        }
      }
    }
    if (data['records'] is List) {
      final incoming = (data['records'] as List)
          .map((e) => PayrollRecord.fromJson(e as Map<String, dynamic>))
          .toList();
      final existingSigs = records.map(_signature).toSet();
      for (final rec in incoming) {
        final sig = _signature(rec);
        if (!existingSigs.contains(sig)) {
          records.add(rec);
          existingSigs.add(sig);
          added++;
        }
      }
      records.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }
    await _save();
    notifyListeners();
    return added;
  }

  String _signature(PayrollRecord r) {
    final periodStr = r.periods.map((p) => '${p.startDate}_${p.endDate}').toList()..sort();
    return '${r.employeeName}__${r.rigName}__${periodStr.join("|")}__${r.finalTotal}';
  }
}

class AppSettings {
  static bool darkMode = false;
  static Future<void> Function()? toggleCallback;
}