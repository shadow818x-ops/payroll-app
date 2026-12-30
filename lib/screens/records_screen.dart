import 'package:flutter/material.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../services/export_service.dart';

class RecordsScreen extends StatefulWidget {
  final Function(PayrollRecord) onEdit;
  const RecordsScreen({super.key, required this.onEdit});

  @override
  State<RecordsScreen> createState() => _RecordsScreenState();
}

class _RecordsScreenState extends State<RecordsScreen> {
  String _filterEmp = '';
  String _filterRig = '';
  String _filterMonth = '';

  List<PayrollRecord> _getFiltered() {
    return PayrollStore.instance.records.where((r) {
      if (_filterEmp.isNotEmpty && r.employeeName != _filterEmp) return false;
      if (_filterRig.isNotEmpty && r.rigName != _filterRig) return false;
      if (_filterMonth.isNotEmpty) {
        final match = r.periods.any((p) => p.startDate.startsWith(_filterMonth));
        if (!match) return false;
      }
      return true;
    }).toList();
  }

  Future<void> _pickMonth() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      helpText: 'اختر أي يوم من الشهر المطلوب',
    );
    if (picked == null) return;
    setState(() {
      _filterMonth = '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}';
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: PayrollStore.instance,
      builder: (context, _) {
        final filtered = _getFiltered();
        final total = filtered.fold<double>(0, (s, r) => s + r.finalTotal);
        final emps = PayrollStore.instance.getAllEmployeeNames();
        final rigs = PayrollStore.instance.getAllRigs();
        return ListView(
          padding: const EdgeInsets.all(12),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('تصفية وتصدير', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    Row(children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _filterEmp.isEmpty ? null : _filterEmp,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'الموظف', isDense: true),
                          items: [
                            const DropdownMenuItem(value: '', child: Text('الكل')),
                            ...emps.map((n) => DropdownMenuItem(value: n, child: Text(n))),
                          ],
                          onChanged: (v) => setState(() => _filterEmp = v ?? ''),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _filterRig.isEmpty ? null : _filterRig,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'RIG', isDense: true),
                          items: [
                            const DropdownMenuItem(value: '', child: Text('الكل')),
                            ...rigs.map((n) => DropdownMenuItem(value: n, child: Text(n))),
                          ],
                          onChanged: (v) => setState(() => _filterRig = v ?? ''),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 8),
                    Row(children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.calendar_month),
                          label: Text(_filterMonth.isEmpty ? 'تصفية بالشهر' : 'الشهر: $_filterMonth'),
                          onPressed: _pickMonth,
                        ),
                      ),
                      const SizedBox(width: 6),
                      TextButton(
                        onPressed: () => setState(() {
                          _filterEmp = '';
                          _filterRig = '';
                          _filterMonth = '';
                        }),
                        child: const Text('مسح'),
                      ),
                    ]),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'إجمالي (${filtered.length} سجل): ${total.toStringAsFixed(2)}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: filtered.isEmpty ? null : () => ExportService.exportCsv(filtered),
                          icon: const Icon(Icons.description, size: 18),
                          label: const Text('CSV'),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: filtered.isEmpty ? null : () => ExportService.exportXlsx(filtered),
                          icon: const Icon(Icons.table_chart, size: 18),
                          label: const Text('Excel'),
                        ),
                      ),
                    ]),
                  ],
                ),
              ),
            ),
            if (filtered.isEmpty)
              const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: Text('لا توجد سجلات')),
              )
            else
              ...filtered.map((r) => _recordCard(r)),
          ],
        );
      },
    );
  }

  Widget _recordCard(PayrollRecord r) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(r.employeeName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF1557b0))),
                      if (r.rigName.isNotEmpty)
                        Container(
                          margin: const EdgeInsets.only(top: 2),
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(color: Colors.blue.withOpacity(0.1), borderRadius: BorderRadius.circular(4)),
                          child: Text('RIG: ${r.rigName}', style: const TextStyle(fontSize: 11)),
                        ),
                    ],
                  ),
                ),
                Text(r.finalTotal.toStringAsFixed(2), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.green)),
              ],
            ),
            const SizedBox(height: 8),
            ...r.periods.asMap().entries.map((e) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${e.key + 1}. ${e.value.startDate} → ${e.value.endDate}', style: const TextStyle(fontSize: 12)),
                  Text('${e.value.days} يوم', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                ],
              ),
            )),
            const SizedBox(height: 6),
            Text('الأساسي: ${r.earnedBase.toStringAsFixed(2)} | البونص: ${r.earnedBonus.toStringAsFixed(2)}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: FilledButton.icon(
                onPressed: () => widget.onEdit(r),
                icon: const Icon(Icons.edit, size: 16),
                label: const Text('تعديل'),
              )),
              const SizedBox(width: 6),
              Expanded(child: OutlinedButton.icon(
                onPressed: () => _confirmDelete(r),
                icon: const Icon(Icons.delete, size: 16, color: Colors.red),
                label: const Text('حذف', style: TextStyle(color: Colors.red)),
              )),
            ]),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(PayrollRecord r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: const Text('حذف هذا السجل نهائياً؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حذف')),
        ],
      ),
    );
    if (ok == true) await PayrollStore.instance.deleteRecord(r.id);
  }
}