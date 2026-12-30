import 'package:flutter/material.dart';
import '../data/models.dart';
import '../data/store.dart';

class EmployeesScreen extends StatelessWidget {
  const EmployeesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: PayrollStore.instance,
      builder: (context, _) {
        final emps = PayrollStore.instance.employees.values.toList()
          ..sort((a, b) => a.name.compareTo(b.name));
        if (emps.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(40),
              child: Text('لا يوجد موظفون محفوظون\nأضف موظفاً من تبويب الإدخال', textAlign: TextAlign.center),
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: emps.length,
          itemBuilder: (context, i) {
            final e = emps[i];
            final recCount = PayrollStore.instance.records.where((r) => r.employeeName == e.name).length;
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(e.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF1557b0))),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(color: Colors.grey.withOpacity(0.2), borderRadius: BorderRadius.circular(6)),
                          child: Text('$recCount سجل', style: const TextStyle(fontSize: 11)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text('الراتب: ${e.baseSalary.toStringAsFixed(2)} | البونص: ${e.defaultBonus.toStringAsFixed(2)}',
                        style: const TextStyle(fontSize: 13, color: Colors.grey)),
                    const SizedBox(height: 8),
                    Row(children: [
                      Expanded(child: FilledButton.icon(
                        onPressed: () => _edit(context, e),
                        icon: const Icon(Icons.edit, size: 16),
                        label: const Text('تعديل'),
                      )),
                      const SizedBox(width: 6),
                      Expanded(child: OutlinedButton.icon(
                        onPressed: () => _delete(context, e, recCount),
                        icon: const Icon(Icons.delete, size: 16, color: Colors.red),
                        label: const Text('حذف', style: TextStyle(color: Colors.red)),
                      )),
                    ]),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _edit(BuildContext context, Employee emp) async {
    final nameCtrl = TextEditingController(text: emp.name);
    final salaryCtrl = TextEditingController(text: emp.baseSalary.toString());
    final bonusCtrl = TextEditingController(text: emp.defaultBonus.toString());
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تعديل الموظف'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'الاسم')),
            const SizedBox(height: 8),
            TextField(controller: salaryCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'الراتب الأساسي')),
            const SizedBox(height: 8),
            TextField(controller: bonusCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'البونص اليومي')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ')),
        ],
      ),
    );
    if (ok != true) return;
    final newName = nameCtrl.text.trim();
    if (newName.length < 2) return;
    final newSalary = double.tryParse(salaryCtrl.text) ?? emp.baseSalary;
    final newBonus = double.tryParse(bonusCtrl.text) ?? emp.defaultBonus;
    await PayrollStore.instance.updateEmployee(emp.name, Employee(name: newName, baseSalary: newSalary, defaultBonus: newBonus));
  }

  Future<void> _delete(BuildContext context, Employee emp, int recCount) async {
    final msg = recCount > 0
        ? 'حذف "${emp.name}" من القائمة؟\n\nتنبيه: يوجد $recCount سجل محفوظ بهذا الاسم.\nالسجلات لن تُحذف — فقط بيانات الموظف الافتراضية.'
        : 'حذف "${emp.name}" من القائمة؟';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(msg),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حذف')),
        ],
      ),
    );
    if (ok == true) await PayrollStore.instance.deleteEmployee(emp.name);
  }
}