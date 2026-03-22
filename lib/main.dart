import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart'; // Tento import je nutný pro inicializaci

void main() async {
  // 1. Inicializace Flutteru a Firebase
  WidgetsFlutterBinding.ensureInitialized();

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

// 2. Model Employee rozšířený o STAV
class Employee {
  String? id; 
  String jmeno;
  String prijmeni;
  String pohlavi;
  DateTime datumNarozeni;
  String email;
  bool jeVedouci;
  String stav; // Nové pole pro stav

  Employee({
    this.id,
    required this.jmeno,
    required this.prijmeni,
    required this.pohlavi,
    required this.datumNarozeni,
    required this.email,
    required this.jeVedouci,
    required this.stav,
  });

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
      stav: data['stav'] ?? 'V práci', // Načtení stavu z DB
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'jmeno': jmeno,
      'prijmeni': prijmeni,
      'pohlavi': pohlavi,
      'datumNarozeni': datumNarozeni,
      'email': email,
      'jeVedouci': jeVedouci,
      'stav': stav, // Uložení stavu do DB
    };
  }
}

class EmployeeListScreen extends StatefulWidget {
  const EmployeeListScreen({super.key});

  @override
  State<EmployeeListScreen> createState() => _EmployeeListScreenState();
}

class _EmployeeListScreenState extends State<EmployeeListScreen> {
  final CollectionReference _employeesDb = FirebaseFirestore.instance
      .collection('employees');
  final TextEditingController _searchCtrl = TextEditingController();

  String? _activePohlavi;
  String? _activeStav;
  String _activePozice = 'Vše';

  final List<String> _pohlaviFiltry = ['Muž', 'Žena', 'Jiné'];
  final List<String> _stavFiltry = ['V práci', 'Pauza', 'Nemocný', 'Dovolená'];
  final List<String> _poziceFiltry = ['Vše', 'Vedoucí', 'Nevedoucí'];

  // Metoda pro formátování data (přidána zpět)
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
    if (!hadBirthdayThisYear) age--;
    return age;
  }

  // Funkce pro určení barvy podle stavu
  Color _getStatusColor(String stav) {
    switch (stav) {
      case 'V práci': return Colors.green;
      case 'Pauza': return Colors.orange;
      case 'Nemocný': return Colors.red;
      case 'Dovolená': return Colors.blue;
      default: return Colors.grey;
    }
  }

  void _openEmployeeForm({Employee? employee}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => EmployeeForm(
        employee: employee,
        onSubmit: (newEmp) async {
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
    await _employeesDb.doc(id).delete();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Seznam zaměstnanců'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(64),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Hledat podle jména nebo příjmení',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
            child: Card(
              elevation: 1,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    SizedBox(
                      width: 180,
                      child: DropdownButtonFormField<String?>(
                        value: _activeStav,
                        decoration: const InputDecoration(
                          labelText: 'Stav',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('Všechny'),
                          ),
                          ..._stavFiltry.map(
                            (stav) => DropdownMenuItem<String?>(
                              value: stav,
                              child: Text(stav),
                            ),
                          ),
                        ],
                        onChanged: (val) {
                          setState(() {
                            _activeStav = val;
                          });
                        },
                      ),
                    ),
                    SizedBox(
                      width: 180,
                      child: DropdownButtonFormField<String?>(
                        value: _activePohlavi,
                        decoration: const InputDecoration(
                          labelText: 'Pohlaví',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('Všechna'),
                          ),
                          ..._pohlaviFiltry.map(
                            (pohlavi) => DropdownMenuItem<String?>(
                              value: pohlavi,
                              child: Text(pohlavi),
                            ),
                          ),
                        ],
                        onChanged: (val) {
                          setState(() {
                            _activePohlavi = val;
                          });
                        },
                      ),
                    ),
                    SizedBox(
                      width: 180,
                      child: DropdownButtonFormField<String>(
                        value: _activePozice,
                        decoration: const InputDecoration(
                          labelText: 'Pozice',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: _poziceFiltry
                            .map(
                              (pozice) => DropdownMenuItem<String>(
                                value: pozice,
                                child: Text(pozice),
                              ),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val == null) return;
                          setState(() {
                            _activePozice = val;
                          });
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _employeesDb.snapshots(),
              builder: (ctx, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text('Žádní zaměstnanci'));
                }

                final docs = snapshot.data!.docs;
                final employees = docs
                    .map(
                      (doc) => Employee.fromMap(
                        doc.data() as Map<String, dynamic>,
                        doc.id,
                      ),
                    )
                    .toList();

                final searchText = _searchCtrl.text.trim().toLowerCase();
                final filteredEmployees = employees.where((emp) {
                  final fullName = '${emp.jmeno} ${emp.prijmeni}'.toLowerCase();
                  final matchesSearch =
                      searchText.isEmpty ||
                      emp.jmeno.toLowerCase().contains(searchText) ||
                      emp.prijmeni.toLowerCase().contains(searchText) ||
                      fullName.contains(searchText);
                  final matchesPohlavi =
                      _activePohlavi == null || emp.pohlavi == _activePohlavi;
                  final matchesStav = _activeStav == null || emp.stav == _activeStav;
                    final matchesLeadership =
                      _activePozice == 'Vše' ||
                      (_activePozice == 'Vedoucí' && emp.jeVedouci) ||
                      (_activePozice == 'Nevedoucí' && !emp.jeVedouci);

                  return matchesSearch &&
                      matchesPohlavi &&
                      matchesStav &&
                      matchesLeadership;
                }).toList();

                // Třídění: Vedoucí první, pak podle jména
                filteredEmployees.sort((a, b) {
                  if (a.jeVedouci != b.jeVedouci) return a.jeVedouci ? -1 : 1;
                  return a.jmeno.toLowerCase().compareTo(b.jmeno.toLowerCase());
                });

                if (filteredEmployees.isEmpty) {
                  return const Center(
                    child: Text('Žádní zaměstnanci neodpovídají filtru'),
                  );
                }

                return ListView.builder(
                  itemCount: filteredEmployees.length,
                  itemBuilder: (ctx, index) {
                    final emp = filteredEmployees[index];
                    return ListTile(
                      leading: Stack(
                        alignment: Alignment.bottomRight,
                        children: [
                          CircleAvatar(
                            backgroundColor: Colors.blue.shade50,
                            child: Icon(
                              emp.jeVedouci ? Icons.star : Icons.person,
                              color: emp.jeVedouci ? Colors.orange : Colors.blue,
                            ),
                          ),
                          // Barevný indikátor stavu
                          Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: _getStatusColor(emp.stav),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                          ),
                        ],
                      ),
                      title: Text('${emp.jmeno} ${emp.prijmeni}'),
                      subtitle: Text(
                        'Stav: ${emp.stav} • pohlaví: ${emp.pohlavi} • věk: ${_calculateAge(emp.datumNarozeni)} let • ${emp.email}',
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
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openEmployeeForm(),
        child: const Icon(Icons.add),
      ),
    );
  }
}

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
  String _stav = 'V práci'; // Výchozí hodnota
  DateTime _vybraneDatum = DateTime.now();
  int _selectedDay = DateTime.now().day;
  int _selectedMonth = DateTime.now().month;
  int _selectedYear = DateTime.now().year;
  bool _jeVedouci = false;

  final List<String> _seznamStavu = ['V práci', 'Pauza', 'Nemocný', 'Dovolená'];

  @override
  void initState() {
    super.initState();
    _jmenoCtrl = TextEditingController(text: widget.employee?.jmeno ?? '');
    _prijmeniCtrl = TextEditingController(text: widget.employee?.prijmeni ?? '');
    _emailCtrl = TextEditingController(text: widget.employee?.email ?? '');

    DateTime initialDate = widget.employee?.datumNarozeni ?? DateTime.now();
    _selectedYear = initialDate.year;
    _selectedMonth = initialDate.month;
    _selectedDay = initialDate.day;
    _vybraneDatum = initialDate;

    _pohlavi = widget.employee?.pohlavi ?? 'Muž';
    _stav = widget.employee?.stav ?? 'V práci'; // Načtení stavu do formuláře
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
    if (!hadBirthdayThisYear) age--;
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
      id: widget.employee?.id,
      jmeno: _jmenoCtrl.text,
      prijmeni: _prijmeniCtrl.text,
      pohlavi: _pohlavi,
      datumNarozeni: _vybraneDatum,
      email: _emailCtrl.text,
      jeVedouci: _jeVedouci,
      stav: _stav, // Odeslání stavu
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
              widget.employee == null ? 'Nový zaměstnanec' : 'Upravit zaměstnance',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            TextField(controller: _jmenoCtrl, decoration: const InputDecoration(labelText: 'Jméno')),
            TextField(controller: _prijmeniCtrl, decoration: const InputDecoration(labelText: 'Příjmení')),
            TextField(controller: _emailCtrl, decoration: const InputDecoration(labelText: 'Email')),
            
            const SizedBox(height: 15),
            // Dropdown pro výběr stavu ve formuláři
            DropdownButtonFormField<String>(
              value: _stav,
              decoration: const InputDecoration(labelText: 'Aktuální stav', border: OutlineInputBorder()),
              items: _seznamStavu.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
              onChanged: (val) => setState(() => _stav = val!),
            ),
            
            const SizedBox(height: 15),
            Align(
              alignment: Alignment.centerLeft,
              child: Text('Datum narození (věk: ${_calculateAge(_vybraneDatum)} let)'),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    value: _selectedDay,
                    decoration: const InputDecoration(labelText: 'Den'),
                    items: List.generate(_daysInMonth(_selectedYear, _selectedMonth), (i) => i + 1)
                        .map((d) => DropdownMenuItem(value: d, child: Text(d.toString()))).toList(),
                    onChanged: (val) => _updateSelectedDate(day: val),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    value: _selectedMonth,
                    decoration: const InputDecoration(labelText: 'Měsíc'),
                    items: List.generate(12, (i) => i + 1)
                        .map((m) => DropdownMenuItem(value: m, child: Text(m.toString()))).toList(),
                    onChanged: (val) => _updateSelectedDate(month: val),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    value: _selectedYear,
                    decoration: const InputDecoration(labelText: 'Rok'),
                    items: List.generate(DateTime.now().year - 1900 + 1, (i) => DateTime.now().year - i)
                        .map((y) => DropdownMenuItem(value: y, child: Text(y.toString()))).toList(),
                    onChanged: (val) => _updateSelectedDate(year: val),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            DropdownButton<String>(
              value: _pohlavi,
              isExpanded: true,
              items: ['Muž', 'Žena', 'Jiné'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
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