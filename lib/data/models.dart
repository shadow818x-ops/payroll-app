class Employee {
  String name;
  double baseSalary;
  double defaultBonus;

  Employee({
    required this.name,
    this.baseSalary = 0,
    this.defaultBonus = 187.5,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'baseSalary': baseSalary,
        'defaultBonus': defaultBonus,
      };

  factory Employee.fromJson(Map<String, dynamic> j) => Employee(
        name: (j['name'] ?? '').toString(),
        baseSalary: (j['baseSalary'] ?? 0).toDouble(),
        defaultBonus: (j['defaultBonus'] ?? 187.5).toDouble(),
      );
}

class WorkPeriod {
  String startDate;
  String endDate;
  int days;

  WorkPeriod({
    required this.startDate,
    required this.endDate,
    required this.days,
  });

  Map<String, dynamic> toJson() => {
        'startDate': startDate,
        'endDate': endDate,
        'days': days,
      };

  factory WorkPeriod.fromJson(Map<String, dynamic> j) => WorkPeriod(
        startDate: (j['startDate'] ?? '').toString(),
        endDate: (j['endDate'] ?? '').toString(),
        days: (j['days'] ?? 0) as int,
      );
}

class PayrollRecord {
  String id;
  String employeeName;
  String rigName;
  double monthlySalary;
  double dailyBonus;
  List<WorkPeriod> periods;
  int workDays;
  double earnedBase;
  double earnedBonus;
  double finalTotal;
  int createdAt;

  PayrollRecord({
    required this.id,
    required this.employeeName,
    required this.rigName,
    required this.monthlySalary,
    required this.dailyBonus,
    required this.periods,
    required this.workDays,
    required this.earnedBase,
    required this.earnedBonus,
    required this.finalTotal,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'employeeName': employeeName,
        'rigName': rigName,
        'monthlySalary': monthlySalary,
        'dailyBonus': dailyBonus,
        'periods': periods.map((p) => p.toJson()).toList(),
        'workDays': workDays,
        'earnedBase': earnedBase,
        'earnedBonus': earnedBonus,
        'finalTotal': finalTotal,
        'createdAt': createdAt,
      };

  factory PayrollRecord.fromJson(Map<String, dynamic> j) => PayrollRecord(
        id: (j['id'] ?? '').toString(),
        employeeName: (j['employeeName'] ?? '').toString(),
        rigName: (j['rigName'] ?? '').toString(),
        monthlySalary: (j['monthlySalary'] ?? 0).toDouble(),
        dailyBonus: (j['dailyBonus'] ?? 0).toDouble(),
        periods: ((j['periods'] ?? []) as List)
            .map((p) => WorkPeriod.fromJson(p as Map<String, dynamic>))
            .toList(),
        workDays: (j['workDays'] ?? 0) as int,
        earnedBase: (j['earnedBase'] ?? 0).toDouble(),
        earnedBonus: (j['earnedBonus'] ?? 0).toDouble(),
        finalTotal: (j['finalTotal'] ?? 0).toDouble(),
        createdAt: (j['createdAt'] ?? 0) as int,
      );
}