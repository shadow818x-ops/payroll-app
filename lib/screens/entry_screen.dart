import 'package:flutter/material.dart';
import '../data/models.dart';
import '../data/store.dart';

class EntryScreen extends StatefulWidget {
  final VoidCallback? onSaved;
  const EntryScreen({super.key, this.onSaved});
  @override
  State<EntryScreen> createState() => _EntryScreenState();
}

class _EntryScreenState extends State<EntryScreen> {
  final _nameCtrl = TextEditingController();
  final _rigCtrl = TextEditingController();
  final _salaryCtrl = TextEditingController();
  final _bonusCtrl = TextEditingController(text: '187.5');

  String? _editingId;
  List<WorkPeriod> _periods = [];
  String? _loadedName;
  String? _statusMsg;
  bool _statusIsError = false;

  @override
  void initState() {
    super.initState();
    _resetPeriods();
    PayrollStore.instance.addListener(_onStoreChange);
  }

  @override
  void dispose() {
    PayrollStore.instance.removeListener(_onStoreChange);
    _nameCtrl.dispose();
    _rigCtrl.dispose();
    _salaryCtrl.dispose();
    _bonusCtrl.dispose();
    super.dispose();
  }

  void _onStoreChange() {
    final pending = PayrollStore.instance.editingRecord;
    if (pending != null && _editingId != pending.id) {
      _loadRecord(pending);
      PayrollStore.instance.cancelEdit();
    }
  }

  void _loadRecord(PayrollRecord r) {
    setState(() {
      _editingId = r.id;
      _nameCtrl.text = r.employeeName;
      _rigCtrl.text = r.rigName;
      _salaryCtrl.text = r.monthlySalary.toString();
      _bonusCtrl.text = r.dailyBonus.toString();
      _periods = r.periods.map((p) => WorkPeriod(startDate: p.startDate, endDate: p.endDate, days: p.days)).toList();
      _statusMsg = 'وضع التعديل — عدّل ثم اضغط حفظ';
      _statusIsError = false;
    });
  }

  void _resetPeriods() {
    final today = _todayIso();
    _periods = [WorkPeriod(startDate: today, endDate: today, days: 1)];
  }

  String _todayIso() {
    final d = DateTime.now();
    return '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  int _calcDays(String start, String end) {
    final s = DateTime.tryParse(start);
    final e = DateTime.tryParse(end);
    if (s == null || e == null) return 0;
    if (e.isBefore(s)) return 0;
    return e.difference(s).inDays + 1;
  }

  void _onNameChanged(String value) {
    final store = PayrollStore.instance;
    final name = value.trim();
    setState(() {
      if (_editingId == null && name.isNotEmpty && store.employees.containsKey(name)) {
        final emp = store.employees[name]!;
        _salaryCtrl.text = _fmtNum(emp.baseSalary);
        _bonusCtrl.text = _fmtNum(emp.defaultBonus);
        _loadedName = name;
        _statusMsg = 'تم تحميل بيانات $name';
        _statusIsError = false;
      } else if (name.isNotEmpty && !store.employees.containsKey(name) && _loadedName != null && _loadedName != name) {
        _salaryCtrl.clear();
        _bonusCtrl.text = '187.5';
        _loadedName = null;
        _statusMsg = null;
      } else if (name.length >= 2 && !store.employees.containsKey(name)) {
        _statusMsg = 'موظف جديد — سيُحفظ تلقائياً';
        _statusIsError = false;
      }
    });
  }

  void _saveDefaults() {
    if (_editingId != null) return;
    final name = _nameCtrl.text.trim();
    if (name.length < 2) return;
    final salary = double.tryParse(_salaryCtrl.text) ?? 0;
    final bonus = double.tryParse(_bonusCtrl.text) ?? 187.5;
    final store = PayrollStore.instance;
    final existing = store.employees[name];
    if (existing != null && existing.baseSalary == salary && existing.defaultBonus == bonus) return;
    store.saveEmployee(Employee(name: name, baseSalary: salary, defaultBonus: bonus));
    setState(() {
      _statusMsg = 'تم حفظ بيانات الموظف ✓';
      _statusIsError = false;
    });
  }

  String _fmtNum(double v) {
    if (v == v.roundToDouble()) return v.toInt().toString();
    return v.toString();
  }

  Future<void> _pickDate(int idx, bool isStart) async {
    final p = _periods[idx];
    final curStr = isStart ? p.startDate : p.endDate;
    final cur = DateTime.tryParse(curStr) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: cur,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      locale: const Locale('ar'),
    );
    if (picked == null) return;
    final iso = '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
    setState(() {
      if (isStart) {
        p.startDate = iso;
        if (p.endDate.isEmpty || p.endDate.compareTo(iso) < 0) p.endDate = iso;
      } else {
        p.endDate = iso;
      }
      p.days = _calcDays(p.startDate, p.endDate);
    });
  }

  void _addPeriod() {
    setState(() {
      _periods.add(WorkPeriod(startDate: '', endDate: '', days: 0));
    });
  }

  void _removePeriod(int idx) {
    if (_periods.length <= 1) {
      _snack('يجب أن توجد فترة واحدة على الأقل');
      return;
    }
    setState(() => _periods.removeAt(idx));
  }

  double _getSalary() => double.tryParse(_salaryCtrl.text) ?? 0;
  double _getBonus() => double.tryParse(_bonusCtrl.text) ?? 0;
  int _getTotalDays() => _periods.fold(0, (s, p) => s + p.days);
  double _getBonusEarned() => _getBonus() * _getTotalDays();
  double _getFinalTotal() => _getSalary() + _getBonusEarned();

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    final rig = _rigCtrl.text.trim();
    final salary = double.tryParse(_salaryCtrl.text);
    final bonus = double.tryParse(_bonusCtrl.text);
    if (name.isEmpty) return _snack('أدخل اسم الموظف');
    if (salary == null || salary <= 0) return _snack('أدخل راتباً صحيحاً');
    if (bonus == null || bonus < 0) return _snack('أدخل بونصاً صحيحاً');
    if (_periods.isEmpty) return _snack('أضف فترة واحدة على الأقل');
    for (var i = 0; i < _periods.length; i++) {
      final p = _periods[i];
      if (p.startDate.isEmpty || p.endDate.isEmpty) return _snack('الفترة ${i + 1}: يجب إدخال التاريخين');
      if (p.days <= 0) return _snack('الفترة ${i + 1}: تاريخ النهاية قبل البداية');
    }
    final totalDays = _getTotalDays();
    final earnedBonus = (bonus * totalDays * 100).round() / 100;
    final finalTotal = ((salary + earnedBonus) * 100).round() / 100;
    final record = PayrollRecord(
      id: _editingId ?? DateTime.now().millisecondsSinceEpoch.toString(),
      employeeName: name,
      rigName: rig,
      monthlySalary: salary,
      dailyBonus: bonus,
      periods: _periods.map((p) => WorkPeriod(startDate: p.startDate, endDate: p.endDate, days: p.days)).toList(),
      workDays: totalDays,
      earnedBase: salary,
      earnedBonus: earnedBonus,
      finalTotal: finalTotal,
      createdAt: _editingId != null
          ? (PayrollStore.instance.records.firstWhere((x) => x.id == _editingId, orElse: () => PayrollRecord(
              id: _editingId!, employeeName: name, rigName: rig, monthlySalary: salary,
              dailyBonus: bonus, periods: [], workDays: 0, earnedBase: 0, earnedBonus: 0,
              finalTotal: 0, createdAt: 0,
            )).createdAt)
          : DateTime.now().millisecondsSinceEpoch,
    );
    await PayrollStore.instance.saveEmployee(Employee(name: name, baseSalary: salary, defaultBonus: bonus));
    await PayrollStore.instance.saveRecord(record);
    _snack(_editingId == null ? 'تم حفظ السجل ✓' : 'تم تحديث السجل ✓');
    _reset();
    widget.onSaved?.call();
  }

  void _reset() {
    setState(() {
      _editingId = null;
      _loadedName = null;
      _nameCtrl.clear();
      _rigCtrl.clear();
      _salaryCtrl.clear();
      _bonusCtrl.text = '187.5';
      _resetPeriods();
      _statusMsg = 'أدخل البيانات — أضف الفترات';
      _statusIsError = false;
    });
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final store = PayrollStore.instance;
    final names = store.getAllEmployeeNames();
    final rigs = store.getAllRigs();
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('البيانات الأساسية', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF1557b0))),
                const SizedBox(height: 12),
                TextField(
                  controller: _nameCtrl,
                  decoration: InputDecoration(
                    labelText: 'اسم الموظف',
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.list),
                      onPressed: () => _showEmployeePicker(names),
                    ),
                  ),
                  onChanged: _onNameChanged,
                  onTapOutside: (_) => _saveDefaults(),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _rigCtrl,
                  decoration: const InputDecoration(labelText: 'اسم RIG'),
                ),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(
                    child: TextField(
                      controller: _salaryCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'الراتب الأساسي'),
                      onChanged: (_) => setState(() {}),
                      onTapOutside: (_) => _saveDefaults(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          controller: _bonusCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(labelText: 'البونص اليومي'),
                          onChanged: (_) => setState(() {}),
                          onTapOutside: (_) => _saveDefaults(),
                        ),
                        const SizedBox(height: 6),
                        Row(children: [
                          _quickBtn('187.5'),
                          const SizedBox(width: 4),
                          _quickBtn('225'),
                          const SizedBox(width: 4),
                          _quickBtn('0'),
                        ]),
                      ],
                    ),
                  ),
                ]),
                if (_statusMsg != null) ...[
                  const SizedBox(height: 8),
                  Text(_statusMsg!, style: TextStyle(fontSize: 12, color: _statusIsError ? Colors.red : Colors.green)),
                ],
              ],
            ),
          ),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('فترات الدوام', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                    FilledButton.icon(
                      onPressed: _addPeriod,
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('إضافة فترة'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ..._periods.asMap().entries.map((entry) {
                  final i = entry.key;
                  final p = entry.value;
                  return Card(
                    color: theme.colorScheme.surfaceContainerHighest,
                    margin: const EdgeInsets.only(bottom: 8),
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('الفترة ${i + 1}', style: const TextStyle(fontWeight: FontWeight.bold)),
                              IconButton(
                                icon: const Icon(Icons.close, color: Colors.red, size: 20),
                                onPressed: () => _removePeriod(i),
                                visualDensity: VisualDensity.compact,
                              ),
                            ],
                          ),
                          Row(children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                icon: const Icon(Icons.calendar_today, size: 16),
                                label: Text(p.startDate.isEmpty ? 'من تاريخ' : p.startDate, style: const TextStyle(fontSize: 13)),
                                onPressed: () => _pickDate(i, true),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: OutlinedButton.icon(
                                icon: const Icon(Icons.calendar_today, size: 16),
                                label: Text(p.endDate.isEmpty ? 'إلى تاريخ' : p.endDate, style: const TextStyle(fontSize: 13)),
                                onPressed: () => _pickDate(i, false),
                              ),
                            ),
                          ]),
                          const SizedBox(height: 6),
                          Center(child: Text('عدد الأيام: ${p.days}', style: TextStyle(fontSize: 13, color: theme.colorScheme.primary, fontWeight: FontWeight.bold))),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ],
            ),
          ),
        ),
        Card(
          color: theme.colorScheme.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                _summaryRow('إجمالي أيام الدوام', '${_getTotalDays()} يوم'),
                _summaryRow('عدد الفترات', '${_periods.length}'),
                _summaryRow('الراتب الأساسي', _getSalary().toStringAsFixed(2)),
                _summaryRow('إجمالي البونص', _getBonusEarned().toStringAsFixed(2)),
                const Divider(),
                _summaryRow('المجموع النهائي', _getFinalTotal().toStringAsFixed(2), bold: true, big: true),
              ],
            ),
          ),
        ),
        Row(children: [
          Expanded(
            child: FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save),
              label: Text(_editingId == null ? 'حفظ السجل' : 'تحديث السجل'),
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: _reset,
            icon: const Icon(Icons.refresh),
            label: const Text('تفريغ'),
          ),
        ]),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _quickBtn(String val) {
    return Expanded(
      child: OutlinedButton(
        onPressed: () {
          _bonusCtrl.text = val;
          setState(() {});
          _saveDefaults();
        },
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 6),
          minimumSize: const Size(0, 32),
          textStyle: const TextStyle(fontSize: 12),
        ),
        child: Text(val),
      ),
    );
  }

  Widget _summaryRow(String label, String value, {bool bold = false, bool big = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: big ? 14 : 13, fontWeight: bold ? FontWeight.bold : null)),
          Text(value, style: TextStyle(
            fontSize: big ? 18 : 14,
            fontWeight: bold ? FontWeight.bold : null,
            color: big ? Colors.green.shade700 : null,
          )),
        ],
      ),
    );
  }

  void _showEmployeePicker(List<String> names) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: SizedBox(
          height: 400,
          child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text('اختر موظفاً', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: names.length,
                  itemBuilder: (_, i) => ListTile(
                    leading: const Icon(Icons.person),
                    title: Text(names[i]),
                    onTap: () {
                      Navigator.pop(ctx);
                      _nameCtrl.text = names[i];
                      _onNameChanged(names[i]);
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}