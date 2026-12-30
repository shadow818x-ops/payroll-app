import 'package:flutter/material.dart';
import '../data/store.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: PayrollStore.instance,
      builder: (context, _) {
        final recs = PayrollStore.instance.records;
        final total = recs.fold<double>(0, (s, r) => s + r.finalTotal);
        final now = DateTime.now();
        final monthKey = '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}';
        final monthRecs = recs.where((r) => r.periods.any((p) => p.startDate.startsWith(monthKey))).toList();
        final monthTotal = monthRecs.fold<double>(0, (s, r) => s + r.finalTotal);

        return ListView(
          padding: const EdgeInsets.all(12),
          children: [
            Row(children: [
              Expanded(child: _statCard('إجمالي السجلات', '${recs.length}', false)),
              const SizedBox(width: 8),
              Expanded(child: _statCard('إجمالي المبالغ', total.toStringAsFixed(2), true)),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: _statCard('سجلات هذا الشهر', '${monthRecs.length}', false)),
              const SizedBox(width: 8),
              Expanded(child: _statCard('مبالغ هذا الشهر', monthTotal.toStringAsFixed(2), true)),
            ]),
            const SizedBox(height: 16),
            _rigChartCard(recs),
            const SizedBox(height: 16),
            _topEmployeesCard(recs),
          ],
        );
      },
    );
  }

  Widget _statCard(String label, String value, bool success) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
            const SizedBox(height: 6),
            Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: success ? Colors.green : const Color(0xFF1557b0))),
          ],
        ),
      ),
    );
  }

  Widget _rigChartCard(List<dynamic> recs) {
    final map = <String, double>{};
    for (final r in recs) {
      final k = (r.rigName as String).trim().isEmpty ? 'بدون RIG' : r.rigName as String;
      map[k] = (map[k] ?? 0) + (r.finalTotal as double);
    }
    final sorted = map.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final top = sorted.take(8).toList();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('إجمالي المبالغ حسب RIG', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            if (top.isEmpty)
              const Text('لا توجد بيانات', style: TextStyle(color: Colors.grey))
            else
              ...top.map((e) {
                final maxVal = top.first.value;
                final ratio = maxVal == 0 ? 0.0 : e.value / maxVal;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        Text(e.key, style: const TextStyle(fontSize: 12)),
                        Text(e.value.toStringAsFixed(0), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                      ]),
                      const SizedBox(height: 2),
                      LinearProgressIndicator(value: ratio, minHeight: 6, borderRadius: BorderRadius.circular(3)),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _topEmployeesCard(List<dynamic> recs) {
    final map = <String, double>{};
    for (final r in recs) {
      final k = r.employeeName as String;
      map[k] = (map[k] ?? 0) + (r.finalTotal as double);
    }
    final sorted = map.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final top = sorted.take(5).toList();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('أعلى 5 موظفين إجمالاً', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            if (top.isEmpty)
              const Text('لا توجد بيانات', style: TextStyle(color: Colors.grey))
            else
              ...top.asMap().entries.map((entry) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(children: [
                      CircleAvatar(radius: 14, child: Text('${entry.key + 1}', style: const TextStyle(fontSize: 12))),
                      const SizedBox(width: 10),
                      Expanded(child: Text(entry.value.key, style: const TextStyle(fontWeight: FontWeight.bold))),
                      Text(entry.value.value.toStringAsFixed(2), style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                    ]),
                  )),
          ],
        ),
      ),
    );
  }
}