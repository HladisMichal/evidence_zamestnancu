import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';

void main() async {
  // 1. Inicializace Flutteru a Firebase
  WidgetsFlutterBinding.ensureInitialized();

  // SEM VLOŽ ÚDAJE, KTERÉ NAJDEŠ VE FIREBASE KONZOLI (Project Settings -> Web App)
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: "AIzaSyA-Kc7HWHR-If_IH3KMPY5tM0QZwBWJ4T8",
      appId: "1:503026908710:web:573c8480c801a9361270e7",
      messagingSenderId: "503026908710",
      projectId: "evidence-zamestnancu-afb41",
      authDomain: "evidence-zamestnancu-afb41.firebaseapp.com",
      storageBucket: "evidence-zamestnancu-afb41.firebasestorage.app",
    ),
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Správa zaměstnanců',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const EmployeeListScreen(),
    );
  }
}

// 2. Úprava modelu Employee pro potřeby databáze
class Employee {
  String? id; // Firebase ID pro mazání a editaci
  String jmeno;
  String prijmeni;
  String pohlavi;
  DateTime datumNarozeni;
  String email;
  bool jeVedouci;

  Employee({
    this.id,
    required this.jmeno,
    required this.prijmeni,
    required this.pohlavi,
    required this.datumNarozeni,
    required this.email,
    required this.jeVedouci,
  });

  // Převod z Mapy (z Firebase)
  factory Employee.fromMap(Map<String, dynamic> data, String id) {
    return Employee(
      id: id,
      jmeno: data['jmeno'] ?? '',
      prijmeni: data['prijmeni'] ?? '',
      pohlavi: data['pohlavi'] ?? 'Muž',
      datumNarozeni: data['datumNarozeni'] is Timestamp
          ? (data['datumNarozeni'] as Timestamp).toDate()
          : DateTime.now(),
      email: data['email'] ?? '',
      jeVedouci: data['jeVedouci'] ?? false,
    );
  }

  // Převod do Mapy (do Firebase)
  Map<String, dynamic> toMap() {
    return {
      'jmeno': jmeno,
      'prijmeni': prijmeni,
      'pohlavi': pohlavi,
      'datumNarozeni': datumNarozeni,
      'email': email,
      'jeVedouci': jeVedouci,
    };
  }
}

class EmployeeListScreen extends StatefulWidget {
  const EmployeeListScreen({super.key});

  @override
  State<EmployeeListScreen> createState() => _EmployeeListScreenState();
}

class _EmployeeListScreenState extends State<EmployeeListScreen> {
  // Reference na kolekci v databázi
  final CollectionReference _employeesDb = FirebaseFirestore.instance
      .collection('employees');

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year.toString();
    return '$day.$month.$year';
  }

  int _calculateAge(DateTime birthDate) {
    final now = DateTime.now();
    int age = now.year - birthDate.year;
    final hadBirthdayThisYear =
        now.month > birthDate.month ||
        (now.month == birthDate.month && now.day >= birthDate.day);

    if (!hadBirthdayThisYear) {
      age--;
    }

    return age;
  }

  void _openEmployeeForm({Employee? employee}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => EmployeeForm(
        employee: employee,
        onSubmit: (newEmp) async {
          // 3. Ukládání a aktualizace v databázi
          if (employee == null) {
            await _employeesDb.add(newEmp.toMap());
          } else {
            await _employeesDb.doc(employee.id).update(newEmp.toMap());
          }
        },
      ),
    );
  }

  void _deleteEmployee(String id) async {
    // 4. Mazání z databáze
    await _employeesDb.doc(id).delete();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Seznam zaměstnanců')),
      // 5. StreamBuilder pro automatické načítání změn z Firebase
      body: StreamBuilder<QuerySnapshot>(
        stream: _employeesDb.snapshots(),
        builder: (ctx, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('Žádní zaměstnanci'));
          }

          final docs = snapshot.data!.docs;

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (ctx, index) {
              final emp = Employee.fromMap(
                docs[index].data() as Map<String, dynamic>,
                docs[index].id,
              );
              return ListTile(
                leading: Icon(
                  emp.jeVedouci ? Icons.star : Icons.person,
                  color: emp.jeVedouci ? Colors.orange : null,
                ),
                title: Text('${emp.jmeno} ${emp.prijmeni}'),
                subtitle: Text(
                  '${emp.email} • nar.: ${_formatDate(emp.datumNarozeni)} • věk: ${_calculateAge(emp.datumNarozeni)} let',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit, color: Colors.blue),
                      onPressed: () => _openEmployeeForm(employee: emp),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () => _deleteEmployee(emp.id!),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openEmployeeForm(),
        child: const Icon(Icons.add),
      ),
    );
  }
}

// Třída EmployeeForm zůstává téměř stejná, jen přidáváme id do submitu
class EmployeeForm extends StatefulWidget {
  final Employee? employee;
  final Function(Employee) onSubmit;

  const EmployeeForm({super.key, this.employee, required this.onSubmit});

  @override
  State<EmployeeForm> createState() => _EmployeeFormState();
}

class _EmployeeFormState extends State<EmployeeForm> {
  late TextEditingController _jmenoCtrl;
  late TextEditingController _prijmeniCtrl;
  late TextEditingController _emailCtrl;

  String _pohlavi = 'Muž';
  DateTime _vybraneDatum = DateTime.now();
  int _selectedDay = DateTime.now().day;
  int _selectedMonth = DateTime.now().month;
  int _selectedYear = DateTime.now().year;
  bool _jeVedouci = false;

  @override
  void initState() {
    super.initState();
    _jmenoCtrl = TextEditingController(text: widget.employee?.jmeno ?? '');
    _prijmeniCtrl = TextEditingController(
      text: widget.employee?.prijmeni ?? '',
    );
    _emailCtrl = TextEditingController(text: widget.employee?.email ?? '');

    final now = DateTime.now();
    DateTime initialDate = widget.employee?.datumNarozeni ?? now;
    if (initialDate.isAfter(now)) {
      initialDate = now;
    }
    final normalizedYear = initialDate.year.clamp(1900, now.year);
    final normalizedMonth = initialDate.month.clamp(1, 12);
    final normalizedDay = initialDate.day.clamp(
      1,
      _daysInMonth(normalizedYear, normalizedMonth),
    );

    _pohlavi = widget.employee?.pohlavi ?? 'Muž';
    _selectedYear = normalizedYear;
    _selectedMonth = normalizedMonth;
    _selectedDay = normalizedDay;
    _vybraneDatum = DateTime(_selectedYear, _selectedMonth, _selectedDay);
    _jeVedouci = widget.employee?.jeVedouci ?? false;
  }

  @override
  void dispose() {
    _jmenoCtrl.dispose();
    _prijmeniCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year.toString();
    return '$day.$month.$year';
  }

  int _calculateAge(DateTime birthDate) {
    final now = DateTime.now();
    int age = now.year - birthDate.year;
    final hadBirthdayThisYear =
        now.month > birthDate.month ||
        (now.month == birthDate.month && now.day >= birthDate.day);

    if (!hadBirthdayThisYear) {
      age--;
    }

    return age;
  }

  int _daysInMonth(int year, int month) {
    return DateTime(year, month + 1, 0).day;
  }

  void _updateSelectedDate({int? day, int? month, int? year}) {
    final newYear = year ?? _selectedYear;
    final newMonth = month ?? _selectedMonth;
    final maxDay = _daysInMonth(newYear, newMonth);
    final requestedDay = day ?? _selectedDay;
    final newDay = requestedDay > maxDay ? maxDay : requestedDay;

    setState(() {
      _selectedYear = newYear;
      _selectedMonth = newMonth;
      _selectedDay = newDay;
      _vybraneDatum = DateTime(_selectedYear, _selectedMonth, _selectedDay);
    });
  }

  void _submitData() {
    if (_jmenoCtrl.text.isEmpty || _prijmeniCtrl.text.isEmpty) return;

    final emp = Employee(
      id: widget.employee?.id, // Předáme původní ID pokud existuje
      jmeno: _jmenoCtrl.text,
      prijmeni: _prijmeniCtrl.text,
      pohlavi: _pohlavi,
      datumNarozeni: _vybraneDatum,
      email: _emailCtrl.text,
      jeVedouci: _jeVedouci,
    );

    widget.onSubmit(emp);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        top: 20,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.employee == null
                  ? 'Nový zaměstnanec'
                  : 'Upravit zaměstnance',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            TextField(
              controller: _jmenoCtrl,
              decoration: const InputDecoration(labelText: 'Jméno'),
            ),
            TextField(
              controller: _prijmeniCtrl,
              decoration: const InputDecoration(labelText: 'Příjmení'),
            ),
            TextField(
              controller: _emailCtrl,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Datum narození (věk: ${_calculateAge(_vybraneDatum)} let)',
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    value: _selectedDay,
                    decoration: const InputDecoration(labelText: 'Den'),
                    items:
                        List.generate(
                              _daysInMonth(_selectedYear, _selectedMonth),
                              (i) => i + 1,
                            )
                            .map(
                              (d) => DropdownMenuItem<int>(
                                value: d,
                                child: Text(d.toString()),
                              ),
                            )
                            .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        _updateSelectedDate(day: val);
                      }
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    value: _selectedMonth,
                    decoration: const InputDecoration(labelText: 'Měsíc'),
                    items: List.generate(12, (i) => i + 1)
                        .map(
                          (m) => DropdownMenuItem<int>(
                            value: m,
                            child: Text(m.toString()),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        _updateSelectedDate(month: val);
                      }
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    value: _selectedYear,
                    decoration: const InputDecoration(labelText: 'Rok'),
                    items:
                        List.generate(
                              DateTime.now().year - 1900 + 1,
                              (i) => DateTime.now().year - i,
                            )
                            .map(
                              (y) => DropdownMenuItem<int>(
                                value: y,
                                child: Text(y.toString()),
                              ),
                            )
                            .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        _updateSelectedDate(year: val);
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: Text('Vybrané datum: ${_formatDate(_vybraneDatum)}'),
            ),
            DropdownButton<String>(
              value: _pohlavi,
              isExpanded: true,
              items: [
                'Muž',
                'Žena',
                'Jiné',
              ].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
              onChanged: (val) => setState(() => _pohlavi = val!),
            ),
            CheckboxListTile(
              title: const Text('Vedoucí pozice'),
              value: _jeVedouci,
              onChanged: (val) => setState(() => _jeVedouci = val!),
            ),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: _submitData,
              child: Text(widget.employee == null ? 'Přidat' : 'Uložit změny'),
            ),
          ],
        ),
      ),
    );
  }
}
