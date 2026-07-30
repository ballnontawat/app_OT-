import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const SalaryOtApp());
}

class SalaryOtApp extends StatefulWidget {
  const SalaryOtApp({Key? key}) : super(key: key);

  @override
  State<SalaryOtApp> createState() => _SalaryOtAppState();
}

class _SalaryOtAppState extends State<SalaryOtApp> {
  String _activeUser = 'user1'; 
  
  Map<String, Map<String, dynamic>> _allUserData = {
    'user1': {'name': 'ปลา', 'salary': 15000.0, 'cycle': '1-31', 'logs': <String, dynamic>{}},
    'user2': {'name': 'สำรอง 1', 'salary': 15000.0, 'cycle': '1-31', 'logs': <String, dynamic>{}},
    'user3': {'name': 'สำรอง 2', 'salary': 15000.0, 'cycle': '1-31', 'logs': <String, dynamic>{}},
  };

  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAllDataFromDevice();
  }

  Future<void> _loadAllDataFromDevice() async {
    final prefs = await SharedPreferences.getInstance();
    
    String? savedActiveUser = prefs.getString('active_user');
    if (savedActiveUser != null) {
      _activeUser = savedActiveUser;
    }

    Map<String, Map<String, dynamic>> updatedData = Map.from(_allUserData);
    
    for (String userKey in updatedData.keys) {
      double? savedSalary = prefs.getDouble('${userKey}_salary');
      String? savedCycle = prefs.getString('${userKey}_cycle');
      String? savedName = prefs.getString('${userKey}_name');
      String? savedLogsStr = prefs.getString('${userKey}_logs');

      if (savedSalary != null) updatedData[userKey]!['salary'] = savedSalary;
      if (savedCycle != null) updatedData[userKey]!['cycle'] = savedCycle;
      if (savedName != null) updatedData[userKey]!['name'] = savedName;

      if (savedLogsStr != null) {
        Map<String, dynamic> decoded = jsonDecode(savedLogsStr);
        Map<String, dynamic> parsedLogs = {};
        decoded.forEach((k, v) {
          parsedLogs[k] = Map<String, dynamic>.from(v);
        });
        updatedData[userKey]!['logs'] = parsedLogs;
      }
    }

    setState(() {
      _allUserData = updatedData;
      _isLoading = false;
    });
  }

  Future<void> _saveUserData(String userKey) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('${userKey}_salary', _allUserData[userKey]!['salary']);
    await prefs.setString('${userKey}_cycle', _allUserData[userKey]!['cycle']);
    await prefs.setString('${userKey}_name', _allUserData[userKey]!['name']);
    await prefs.setString('${userKey}_logs', jsonEncode(_allUserData[userKey]!['logs']));
  }

  Future<void> _switchUser(String userKey) async {
    setState(() {
      _activeUser = userKey;
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('active_user', userKey);
  }

  Future<void> _updateWorkLog(String dateKey, Map<String, dynamic> data) async {
    setState(() {
      if (data.isEmpty) {
        _allUserData[_activeUser]!['logs'].remove(dateKey);
      } else {
        _allUserData[_activeUser]!['logs'][dateKey] = data;
      }
    });
    await _saveUserData(_activeUser);
  }

  Future<void> _updateSettings(double newSalary, String newCycle, String newName) async {
    setState(() {
      _allUserData[_activeUser]!['salary'] = newSalary;
      _allUserData[_activeUser]!['cycle'] = newCycle;
      _allUserData[_activeUser]!['name'] = newName;
    });
    await _saveUserData(_activeUser);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: Center(child: CircularProgressIndicator(color: Colors.pinkAccent)),
        ),
      );
    }

    var currentUserData = _allUserData[_activeUser]!;

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Salary & OT App',
      theme: ThemeData(
        primarySwatch: Colors.pink,
        scaffoldBackgroundColor: const Color(0xFFF8F9FA),
      ),
      home: MainNavigationScreen(
        activeUser: _activeUser,
        allUserData: _allUserData,
        workLogs: Map<String, Map<String, dynamic>>.from(currentUserData['logs']),
        baseSalary: currentUserData['salary'],
        payrollCycle: currentUserData['cycle'],
        userName: currentUserData['name'],
        onSwitchUser: _switchUser,
        onSaveLog: _updateWorkLog,
        onSettingsChanged: _updateSettings,
      ),
    );
  }
}

// ระบบนำทางหลัก (Tabs)
class MainNavigationScreen extends StatefulWidget {
  final String activeUser;
  final Map<String, Map<String, dynamic>> allUserData;
  final Map<String, Map<String, dynamic>> workLogs;
  final double baseSalary;
  final String payrollCycle;
  final String userName;
  final Function(String) onSwitchUser;
  final Function(String, Map<String, dynamic>) onSaveLog;
  final Function(double, String, String) onSettingsChanged;

  const MainNavigationScreen({
    Key? key,
    required this.activeUser,
    required this.allUserData,
    required this.workLogs,
    required this.baseSalary,
    required this.payrollCycle,
    required this.userName,
    required this.onSwitchUser,
    required this.onSaveLog,
    required this.onSettingsChanged,
  }) : super(key: key);

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final List<Widget> screens = [
      CalendarScreen(workLogs: widget.workLogs, onSaveLog: widget.onSaveLog),
      SummaryScreen(
        workLogs: widget.workLogs,
        baseSalary: widget.baseSalary,
        payrollCycle: widget.payrollCycle,
        userName: widget.userName,
      ),
      SettingsScreen(
        activeUser: widget.activeUser,
        allUserData: widget.allUserData,
        onSwitchUser: widget.onSwitchUser,
        onSettingsChanged: widget.onSettingsChanged,
      ),
    ];

    return Scaffold(
      body: screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        selectedItemColor: Colors.pinkAccent,
        unselectedItemColor: Colors.grey,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.calendar_today), label: 'ปฏิทินเข้างาน'),
          BottomNavigationBarItem(icon: Icon(Icons.calculate), label: 'คำนวณเงิน & OT'),
          BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'ตั้งค่า & สลับผู้ใช้'),
        ],
      ),
    );
  }
}

// ================= 1. หน้าปฏิทิน & บันทึกเวลา =================
class CalendarScreen extends StatefulWidget {
  final Map<String, Map<String, dynamic>> workLogs;
  final Function(String, Map<String, dynamic>) onSaveLog;

  const CalendarScreen({Key? key, required this.workLogs, required this.onSaveLog}) : super(key: key);

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _displayMonth = DateTime.now();

  void _showCheckInDialog(BuildContext context, DateTime selectedDate) {
    String dateStr = "${selectedDate.year}-${selectedDate.month}-${selectedDate.day}";
    
    var existingData = widget.workLogs[dateStr];
    bool isCheckedIn = existingData != null ? (existingData['status'] == 'work') : false;
    bool isLeave = existingData != null ? (existingData['status'] == 'leave') : false;
    
    String leaveType = existingData != null ? (existingData['leaveType'] ?? 'ลาป่วย') : 'ลาป่วย';
    bool isPaidLeave = existingData != null ? (existingData['isPaidLeave'] ?? true) : true;

    bool hasOt = existingData != null ? (existingData['hasOt'] ?? false) : false;
    bool hasMealAllowance = existingData != null ? (existingData['hasMealAllowance'] ?? false) : false;

    Map<String, dynamic> otHoursMap = existingData != null && existingData['otHoursMap'] != null
        ? Map<String, dynamic>.from(existingData['otHoursMap'])
        : {'1.0': 0.0, '1.5': 0.0, '2.0': 0.0, '3.0': 0.0};

    double mealAmount = existingData != null ? (existingData['mealAmount'] ?? 0.0) : 0.0;

    final TextEditingController c1 = TextEditingController(text: (otHoursMap['1.0'] ?? 0.0) > 0 ? otHoursMap['1.0'].toString() : '');
    final TextEditingController c15 = TextEditingController(text: (otHoursMap['1.5'] ?? 0.0) > 0 ? otHoursMap['1.5'].toString() : '');
    final TextEditingController c2 = TextEditingController(text: (otHoursMap['2.0'] ?? 0.0) > 0 ? otHoursMap['2.0'].toString() : '');
    final TextEditingController c3 = TextEditingController(text: (otHoursMap['3.0'] ?? 0.0) > 0 ? otHoursMap['3.0'].toString() : '');
    final TextEditingController mealController = TextEditingController(text: mealAmount > 0 ? mealAmount.toString() : '');

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: Text('วันที่ ${selectedDate.day}/${selectedDate.month}/${selectedDate.year}'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SwitchListTile(
                      title: const Text('มาทำงานวันนี้ (สีเขียว)', style: TextStyle(fontWeight: FontWeight.bold)),
                      value: isCheckedIn,
                      activeColor: Colors.green,
                      onChanged: (val) {
                        setStateDialog(() {
                          isCheckedIn = val;
                          if (val) isLeave = false;
                          if (!val) {
                            hasOt = false;
                            hasMealAllowance = false;
                          }
                        });
                      },
                    ),
                    SwitchListTile(
                      title: const Text('ลาหยุด (สีส้ม)', style: TextStyle(fontWeight: FontWeight.bold)),
                      value: isLeave,
                      activeColor: Colors.orange,
                      onChanged: (val) {
                        setStateDialog(() {
                          isLeave = val;
                          if (val) {
                            isCheckedIn = false;
                            hasOt = false;
                            hasMealAllowance = false;
                          }
                        });
                      },
                    ),
                    const Divider(),
                    if (isLeave) ...[
                      const Text('ประเภทการลา:'),
                      DropdownButtonFormField<String>(
                        value: leaveType,
                        items: const [
                          DropdownMenuItem(value: 'ลาป่วย', child: Text('ลาป่วย')),
                          DropdownMenuItem(value: 'ลากิจ', child: Text('ลากิจ')),
                          DropdownMenuItem(value: 'ลาพักร้อน', child: Text('ลาพักร้อน')),
                          DropdownMenuItem(value: 'อื่นๆ', child: Text('อื่นๆ')),
                        ],
                        onChanged: (val) {
                          if (val != null) setStateDialog(() => leaveType = val);
                        },
                      ),
                      const SizedBox(height: 8),
                      SwitchListTile(
                        title: const Text('ได้รับค่าจ้างในการลา'),
                        value: isPaidLeave,
                        onChanged: (val) => setStateDialog(() => isPaidLeave = val),
                      ),
                    ],
                    if (isCheckedIn) ...[
                      const Text('มีทำ OT หรือไม่?'),
                      SwitchListTile(
                        title: const Text('ทำ OT (กรอกได้หลายเรท)'),
                        value: hasOt,
                        onChanged: (val) => setStateDialog(() => hasOt = val),
                      ),
                      if (hasOt) ...[
                        const SizedBox(height: 8),
                        TextField(controller: c1, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'OT เรท 1 เท่า (ชม.)', border: OutlineInputBorder())),
                        const SizedBox(height: 8),
                        TextField(controller: c15, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'OT เรท 1.5 เท่า (ชม.)', border: OutlineInputBorder())),
                        const SizedBox(height: 8),
                        TextField(controller: c2, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'OT เรท 2 เท่า (ชม.)', border: OutlineInputBorder())),
                        const SizedBox(height: 8),
                        TextField(controller: c3, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'OT เรท 3 เท่า (ชม.)', border: OutlineInputBorder())),
                      ],
                      const Divider(),
                      SwitchListTile(
                        title: const Text('มีค่าข้าว OT วันนี้'),
                        value: hasMealAllowance,
                        onChanged: (val) => setStateDialog(() => hasMealAllowance = val),
                      ),
                      if (hasMealAllowance) ...[
                        const SizedBox(height: 8),
                        TextField(controller: mealController, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'จำนวนเงินค่าข้าว (บาท)', border: OutlineInputBorder())),
                      ]
                    ]
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('ยกเลิก'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.pinkAccent),
                  onPressed: () {
                    if (!isCheckedIn && !isLeave) {
                      widget.onSaveLog(dateStr, {}); 
                    } else if (isLeave) {
                      widget.onSaveLog(dateStr, {
                        'status': 'leave',
                        'leaveType': leaveType,
                        'isPaidLeave': isPaidLeave,
                      });
                    } else {
                      Map<String, double> finalOtMap = {
                        '1.0': double.tryParse(c1.text) ?? 0.0,
                        '1.5': double.tryParse(c15.text) ?? 0.0,
                        '2.0': double.tryParse(c2.text) ?? 0.0,
                        '3.0': double.tryParse(c3.text) ?? 0.0,
                      };
                      double finalMeal = hasMealAllowance ? (double.tryParse(mealController.text) ?? 0.0) : 0.0;

                      widget.onSaveLog(dateStr, {
                        'status': 'work',
                        'hasOt': hasOt,
                        'otHoursMap': finalOtMap,
                        'hasMealAllowance': hasMealAllowance,
                        'mealAmount': finalMeal,
                      });
                    }
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('บันทึกข้อมูลลงเครื่องสำเร็จ!')),
                    );
                  },
                  child: const Text('บันทึก', style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    int year = _displayMonth.year;
    int month = _displayMonth.month;
    
    int daysInMonth = DateTime(year, month + 1, 0).day;
    int firstDayOfWeek = DateTime(year, month, 1).weekday - 1; 

    List<String> monthNames = [
      '', 'มกราคม', 'กุมภาพันธ์', 'มีนาคม', 'เมษายน', 'พฤษภาคม', 'มิถุนายน',
      'กรกฎาคม', 'สิงหาคม', 'กันยายน', 'ตุลาคม', 'พฤศจิกายน', 'ธันวาคม'
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text('ปฏิทินทำงาน: ${monthNames[month]} $year'),
        actions: [
          IconButton(
            icon: const Icon(Icons.chevron_left),
            onPressed: () => setState(() => _displayMonth = DateTime(year, month - 1, 1)),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            onPressed: () => setState(() => _displayMonth = DateTime(year, month + 1, 1)),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          children: [
            const Text('💡 แตะวันที่เพื่อลงชื่อเข้างาน หรือบันทึกการลา', style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: const [
                Text('จ', style: TextStyle(fontWeight: FontWeight.bold)),
                Text('อ', style: TextStyle(fontWeight: FontWeight.bold)),
                Text('พ', style: TextStyle(fontWeight: FontWeight.bold)),
                Text('พฤ', style: TextStyle(fontWeight: FontWeight.bold)),
                Text('ศ', style: TextStyle(fontWeight: FontWeight.bold)),
                Text('ส', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
                Text('อา', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
              ],
            ),
            const Divider(),
            Expanded(
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  crossAxisSpacing: 6,
                  mainAxisSpacing: 6,
                ),
                itemCount: daysInMonth + firstDayOfWeek,
                itemBuilder: (context, index) {
                  if (index < firstDayOfWeek) return Container();
                  int day = index - firstDayOfWeek + 1;
                  String dateKey = "$year-$month-$day";
                  var logData = widget.workLogs[dateKey];
                  
                  bool isWorking = logData != null && logData['status'] == 'work';
                  bool isLeave = logData != null && logData['status'] == 'leave';
                  bool hasOt = isWorking && (logData['hasOt'] ?? false);
                  String leaveText = isLeave ? (logData['leaveType'] ?? 'ลา') : '';

                  Color bgColor = Colors.white;
                  Color borderColor = Colors.grey.shade300;
                  if (isWorking) {
                    bgColor = Colors.green.shade100;
                    borderColor = Colors.green;
                  } else if (isLeave) {
                    bgColor = Colors.orange.shade100;
                    borderColor = Colors.orange;
                  }

                  return GestureDetector(
                    onTap: () => _showCheckInDialog(context, DateTime(year, month, day)),
                    child: Container(
                      decoration: BoxDecoration(
                        color: bgColor,
                        border: Border.all(color: borderColor, width: isWorking || isLeave ? 1.5 : 1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('$day', style: TextStyle(fontWeight: FontWeight.bold, color: isWorking ? Colors.green[900] : (isLeave ? Colors.orange[900] : Colors.black))),
                          if (hasOt)
                            const Text('มี OT', style: TextStyle(fontSize: 8, color: Colors.pink, fontWeight: FontWeight.bold))
                          else if (isLeave)
                            Text(leaveText, style: const TextStyle(fontSize: 8, color: Colors.orange, fontWeight: FontWeight.bold))
                          else if (isWorking)
                            const Text('ทำงาน', style: TextStyle(fontSize: 9, color: Colors.green)),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ================= 2. หน้าสรุปเงินเดือน & รอบตัดบัญชี =================
class SummaryScreen extends StatefulWidget {
  final Map<String, Map<String, dynamic>> workLogs;
  final double baseSalary;
  final String payrollCycle;
  final String userName;

  const SummaryScreen({Key? key, required this.workLogs, required this.baseSalary, required this.payrollCycle, required this.userName}) : super(key: key);

  @override
  State<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends State<SummaryScreen> {
  DateTime _targetMonth = DateTime.now();

  bool _isDateInCycle(int year, int month, int day, String cycle) {
    DateTime target = DateTime(year, month, day);
    DateTime startDate;
    DateTime endDate;

    if (cycle == '20-20') {
      int prevMonth = month == 1 ? 12 : month - 1;
      int prevYear = month == 1 ? year - 1 : year;
      startDate = DateTime(prevYear, prevMonth, 21);
      endDate = DateTime(year, month, 20);
    } else if (cycle == '25-25') {
      int prevMonth = month == 1 ? 12 : month - 1;
      int prevYear = month == 1 ? year - 1 : year;
      startDate = DateTime(prevYear, prevMonth, 26);
      endDate = DateTime(year, month, 25);
    } else {
      startDate = DateTime(year, month, 1);
      endDate = DateTime(year, month, DateTime(year, month + 1, 0).day);
    }

    return !target.isBefore(startDate) && !target.isAfter(endDate);
  }

  @override
  Widget build(BuildContext context) {
    int year = _targetMonth.year;
    int month = _targetMonth.month;

    List<String> monthNames = [
      '', 'มกราคม', 'กุมภาพันธ์', 'มีนาคม', 'เมษายน', 'พฤษภาคม', 'มิถุนายน',
      'กรกฎาคม', 'สิงหาคม', 'กันยายน', 'ตุลาคม', 'พฤศจิกายน', 'ธันวาคม'
    ];

    double dailyRate = widget.baseSalary / 30; // เรทหักต่อวัน (คิดจากฐาน 30 วัน)
    double hourlyRate = widget.baseSalary / 30 / 8;
    double totalOtPay = 0;
    double totalMealPay = 0;
    Map<double, double> otHoursByRate = {1.0: 0, 1.5: 0, 2.0: 0, 3.0: 0};
    int workDaysCount = 0;
    int paidLeaveCount = 0;
    int unpaidLeaveCount = 0;

    widget.workLogs.forEach((key, value) {
      List<String> parts = key.split('-');
      if (parts.length == 3) {
        int logYear = int.parse(parts[0]);
        int logMonth = int.parse(parts[1]);
        int logDay = int.parse(parts[2]);

        if (_isDateInCycle(logYear, logMonth, logDay, widget.payrollCycle)) {
          if (value['status'] == 'work') {
            workDaysCount++;
            if (value['hasOt'] == true && value['otHoursMap'] != null) {
              Map<String, dynamic> map = value['otHoursMap'];
              map.forEach((rateStr, hrs) {
                double rate = double.tryParse(rateStr) ?? 1.0;
                double hours = (hrs is int) ? hrs.toDouble() : (hrs ?? 0.0);
                if (hours > 0) {
                  otHoursByRate[rate] = (otHoursByRate[rate] ?? 0) + hours;
                  totalOtPay += (hours * hourlyRate * rate);
                }
              });
            }
            if (value['hasMealAllowance'] == true) {
              totalMealPay += (value['mealAmount'] ?? 0.0);
            }
          } else if (value['status'] == 'leave') {
            bool isPaid = value['isPaidLeave'] ?? true;
            if (isPaid) {
              paidLeaveCount++;
            } else {
              unpaidLeaveCount++;
            }
          }
        }
      }
    });

    // คำนวณหักเงินจากวันลาที่ไม่ได้รับค่าจ้าง
    double unpaidDeduction = unpaidLeaveCount * dailyRate;
    double netBaseSalary = widget.baseSalary - unpaidDeduction;
    if (netBaseSalary < 0) netBaseSalary = 0;

    double grandTotal = netBaseSalary + totalOtPay + totalMealPay;

    return Scaffold(
      appBar: AppBar(
        title: Text('สรุปเงิน: ${widget.userName} (${monthNames[month]})'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ListView(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () => setState(() => _targetMonth = DateTime(year, month - 1, 1)),
                ),
                Text('${monthNames[month]} $year', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: () => setState(() => _targetMonth = DateTime(year, month + 1, 1)),
                ),
              ],
            ),
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  children: [
                    Text('รายรับรวมของ [${widget.userName}] (${widget.payrollCycle})', style: const TextStyle(fontSize: 14, color: Colors.grey)),
                    const SizedBox(height: 8),
                    Text('฿${grandTotal.toStringAsFixed(2)}', style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.pinkAccent)),
                    const SizedBox(height: 8),
                    Text('มาทำงาน $workDaysCount วัน | ลาได้ค่าจ้าง $paidLeaveCount วัน', style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text('รายละเอียดการคำนวณ', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const Divider(),
            ListTile(
              title: const Text('ฐานเงินเดือน (ตั้งต้น)'),
              trailing: Text('฿${widget.baseSalary.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
            if (unpaidLeaveCount > 0)
              ListTile(
                title: Text('หักลาไม่ได้รับค่าจ้าง ($unpaidLeaveCount วัน)'),
                trailing: Text('-฿${unpaidDeduction.toStringAsFixed(2)}', style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
              ),
            ListTile(
              title: const Text('ค่า OT เรท 1.0 เท่า'),
              subtitle: Text('${otHoursByRate[1.0]} ชั่วโมง'),
              trailing: Text('฿${(otHoursByRate[1.0]! * hourlyRate * 1.0).toStringAsFixed(2)}'),
            ),
            ListTile(
              title: const Text('ค่า OT เรท 1.5 เท่า'),
              subtitle: Text('${otHoursByRate[1.5]} ชั่วโมง'),
              trailing: Text('฿${(otHoursByRate[1.5]! * hourlyRate * 1.5).toStringAsFixed(2)}'),
            ),
            ListTile(
              title: const Text('ค่า OT เรท 2.0 เท่า'),
              subtitle: Text('${otHoursByRate[2.0]} ชั่วโมง'),
              trailing: Text('฿${(otHoursByRate[2.0]! * hourlyRate * 2.0).toStringAsFixed(2)}'),
            ),
            ListTile(
              title: const Text('ค่า OT เรท 3.0 เท่า'),
              subtitle: Text('${otHoursByRate[3.0]} ชั่วโมง'),
              trailing: Text('฿${(otHoursByRate[3.0]! * hourlyRate * 3.0).toStringAsFixed(2)}'),
            ),
            ListTile(
              title: const Text('รวมค่าข้าว OT ทั้งหมด'),
              trailing: Text('฿${totalMealPay.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.orange)),
            ),
          ],
        ),
      ),
    );
  }
}

// ================= 3. หน้าตั้งค่า & สลับผู้ใช้ =================
class SettingsScreen extends StatefulWidget {
  final String activeUser;
  final Map<String, Map<String, dynamic>> allUserData;
  final Function(String) onSwitchUser;
  final Function(double, String, String) onSettingsChanged;

  const SettingsScreen({
    Key? key,
    required this.activeUser,
    required this.allUserData,
    required this.onSwitchUser,
    required this.onSettingsChanged,
  }) : super(key: key);

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _salaryController;
  late TextEditingController _nameController;
  late String _selectedCycle;

  @override
  void initState() {
    super.initState();
    _initUserData();
  }

  void _initUserData() {
    var current = widget.allUserData[widget.activeUser]!;
    _salaryController = TextEditingController(text: (current['salary'] as double).toStringAsFixed(0));
    _nameController = TextEditingController(text: current['name']);
    _selectedCycle = current['cycle'];
  }

  @override
  void didUpdateWidget(covariant SettingsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activeUser != widget.activeUser) {
      _initUserData();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ตั้งค่าระบบ & สลับผู้ใช้งาน')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ListView(
          children: [
            const Text('👥 เลือกสลับโปรไฟล์ผู้ใช้งาน', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.pinkAccent)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: _buildUserTab('user1', 'ปลา (หลัก)')),
                const SizedBox(width: 8),
                Expanded(child: _buildUserTab('user2', 'สำรอง 1')),
                const SizedBox(width: 8),
                Expanded(child: _buildUserTab('user3', 'สำรอง 2')),
              ],
            ),
            const Divider(height: 32),
            Text('⚙️ ตั้งค่าข้อมูลของ: [ ${widget.allUserData[widget.activeUser]!['name']} ]', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'ชื่อผู้ใช้งาน',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.person, color: Colors.pinkAccent),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _salaryController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'ฐานเงินเดือน (บาท)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.money, color: Colors.pinkAccent),
              ),
            ),
            const SizedBox(height: 12),
            const Text('เลือกรอบตัดรายเดือน:', style: TextStyle(fontWeight: FontWeight.bold)),
            DropdownButtonFormField<String>(
              value: _selectedCycle,
              items: const [
                DropdownMenuItem(value: '1-31', child: Text('1 - 31 (รอบสิ้นเดือนปกติ)')),
                DropdownMenuItem(value: '20-20', child: Text('21 เดือนก่อน - 20 เดือนนี้ (20-20)')),
                DropdownMenuItem(value: '25-25', child: Text('26 เดือนก่อน - 25 เดือนนี้ (25-25)')),
              ],
              onChanged: (val) {
                if (val != null) setState(() => _selectedCycle = val);
              },
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.pinkAccent),
              onPressed: () {
                double newSalary = double.tryParse(_salaryController.text) ?? 15000;
                String newName = _nameController.text.isEmpty ? 'ไม่มีชื่อ' : _nameController.text;
                widget.onSettingsChanged(newSalary, _selectedCycle, newName);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('บันทึกการตั้งค่าโปรไฟล์นี้เรียบร้อย!')),
                );
              },
              child: const Text('บันทึกการตั้งค่า', style: TextStyle(color: Colors.white)),
            ), 
          ],
        ),
      ),
    );
  }

  Widget _buildUserTab(String userKey, String label) {
    bool isActive = widget.activeUser == userKey;
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: isActive ? Colors.pinkAccent : Colors.grey.shade200,
        foregroundColor: isActive ? Colors.white : Colors.black,
      ),
      onPressed: () => widget.onSwitchUser(userKey),
      child: Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12)),
    );
  }
}