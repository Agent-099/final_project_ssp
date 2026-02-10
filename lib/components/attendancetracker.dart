import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

enum AttendanceStatus { present, absent, none }

class AttendanceRecord {
  String subject;
  final DateTime date;
  final String shift;
  AttendanceStatus status;

  AttendanceRecord({
    required this.subject,
    required this.date,
    required this.shift,
    required this.status,
  });

  Map<String, dynamic> toMap() => {
    'subject': subject,
    'date': date.toIso8601String(),
    'shift': shift,
    'status': status.name,
  };

  factory AttendanceRecord.fromMap(Map<String, dynamic> map) => AttendanceRecord(
    subject: map['subject'],
    date: DateTime.parse(map['date']),
    shift: map['shift'],
    status: AttendanceStatus.values.byName(map['status']),
  );
}

class AttendanceTracker extends StatefulWidget {
  final List<String>? subjectNames;
  final bool isDarkMode;

  const AttendanceTracker({super.key, this.subjectNames, required this.isDarkMode});

  @override
  State<AttendanceTracker> createState() => _AttendanceTrackerState();
}

class _AttendanceTrackerState extends State<AttendanceTracker> {
  int _currentIndex = 0;
  Map<String, List<String>> _sections = {'Morning': [], 'Evening': []};
  List<AttendanceRecord> _attendanceData = [];
  String _selectedShift = 'Morning';
  String _historyFilter = 'All'; 
  
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay = DateTime.now();

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  // --- PERSISTENCE ---
  String get _userKey => "attendance_${FirebaseAuth.instance.currentUser?.uid ?? 'guest'}";
  String get _subjectsKey => "subjects_${FirebaseAuth.instance.currentUser?.uid ?? 'guest'}";

  Future<void> _loadAllData() async {
    final prefs = await SharedPreferences.getInstance();

    final String? subjectsJson = prefs.getString(_subjectsKey);
    if (subjectsJson != null) {
      Map<String, dynamic> decoded = jsonDecode(subjectsJson);
      setState(() {
        _sections = {
          'Morning': List<String>.from(decoded['Morning']),
          'Evening': List<String>.from(decoded['Evening']),
        };
      });
    }

    final String? attendanceJson = prefs.getString(_userKey);
    if (attendanceJson != null) {
      final List<dynamic> decoded = jsonDecode(attendanceJson);
      setState(() {
        _attendanceData = decoded.map((m) => AttendanceRecord.fromMap(m)).toList();
      });
    }
  }

  Future<void> _saveAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_subjectsKey, jsonEncode(_sections));
    await prefs.setString(_userKey, jsonEncode(_attendanceData.map((r) => r.toMap()).toList()));
  }

  // --- TOTAL WIPE RESET LOGIC ---
  void _resetSemester() {
    setState(() {
      _sections = {'Morning': [], 'Evening': []};
      _attendanceData = []; 
    });
    _saveAll();
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text("Everything wiped for the new semester! 🧹"),
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.redAccent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _markAttendance(String subject, AttendanceStatus status) {
    final today = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    setState(() {
      _attendanceData.removeWhere((r) => r.subject == subject && r.shift == _selectedShift && isSameDay(r.date, today));
      _attendanceData.add(AttendanceRecord(
        subject: subject, 
        date: today, 
        shift: _selectedShift, 
        status: status,
      ));
    });
    _saveAll();
  }

  double _calculateProgress() {
    if (_attendanceData.isEmpty) return 0.0;
    int present = _attendanceData.where((r) => r.status == AttendanceStatus.present).length;
    return present / _attendanceData.length;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDarkMode;
    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
      body: _currentIndex == 0 ? _buildTrackerPage() : _buildHistoryPage(),
      bottomNavigationBar: _buildBottomNav(),
      floatingActionButton: _currentIndex == 0 ? FloatingActionButton.extended(
        backgroundColor: const Color(0xFF6366F1),
        onPressed: () => _showProfessionalAddSheet(null),
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text("Add Subject", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ) : null,
    );
  }

  // --- TRACKER PAGE UI ---
  Widget _buildTrackerPage() {
    final subjects = _sections[_selectedShift]!;
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(child: _buildDynamicHeader()),
        SliverToBoxAdapter(child: _buildShiftToggle()),
        if (subjects.isEmpty)
          SliverFillRemaining(hasScrollBody: false, child: _buildNoSubjectsState())
        else
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) => _buildModernSubjectCard(subjects[index]),
                childCount: subjects.length,
              ),
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 120)),
      ],
    );
  }

  Widget _buildDynamicHeader() {
    double percent = _calculateProgress();
    return Container(
      padding: const EdgeInsets.fromLTRB(25, 60, 25, 30),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF4F46E5), Color(0xFF6366F1)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(40)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("DASHBOARD", style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
              GestureDetector(
                onTap: _showResetConfirmation,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white30),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.delete_sweep_rounded, color: Colors.white, size: 16),
                      SizedBox(width: 6),
                      Text("RESET ALL", style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 25),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("TERM PROGRESS", style: TextStyle(color: Colors.white60, fontSize: 12, fontWeight: FontWeight.bold)),
                  Text("Attendance", style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900)),
                ],
              ),
              Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(width: 70, height: 70, child: CircularProgressIndicator(value: percent, strokeWidth: 8, backgroundColor: Colors.white12, color: Colors.white)),
                  Text("${(percent * 100).toInt()}%", style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildModernSubjectCard(String subject) {
    final isDark = widget.isDarkMode;
    AttendanceStatus status = AttendanceStatus.none;
    try {
      status = _attendanceData.firstWhere((r) => r.subject == subject && r.shift == _selectedShift && isSameDay(r.date, DateTime.now())).status;
    } catch (_) {}

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10)],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
        title: Text(subject, style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
        subtitle: Text(_selectedShift, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _statusBtn(Icons.check, Colors.green, status == AttendanceStatus.present, () => _markAttendance(subject, AttendanceStatus.present)),
            const SizedBox(width: 8),
            _statusBtn(Icons.close, Colors.red, status == AttendanceStatus.absent, () => _markAttendance(subject, AttendanceStatus.absent)),
            IconButton(onPressed: () => _showOptionsBottomSheet(subject), icon: const Icon(Icons.more_vert, size: 18, color: Colors.grey)),
          ],
        ),
      ),
    );
  }

  Widget _statusBtn(IconData icon, Color color, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: active ? color : color.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, color: active ? Colors.white : color, size: 20),
      ),
    );
  }

  // --- HISTORY UI ---
  Widget _buildHistoryPage() {
    final isDark = widget.isDarkMode;
    List<AttendanceRecord> filtered = _attendanceData;
    if (_historyFilter != 'All') {
      filtered = _attendanceData.where((r) => DateFormat('MMM').format(r.date) == _historyFilter).toList();
    }
    final dailyRecords = filtered.where((r) => isSameDay(r.date, _selectedDay)).toList();
    final int presentCount = dailyRecords.where((r) => r.status == AttendanceStatus.present).length;
    final int absentCount = dailyRecords.where((r) => r.status == AttendanceStatus.absent).length;

    return SafeArea(
      child: Column(
        children: [
          _buildHistoryCalendar(isDark),
          _buildFilterBar(),
          const SizedBox(height: 15),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                _buildStatChip("Present", presentCount, Colors.green, isDark),
                const SizedBox(width: 10),
                _buildStatChip("Absent", absentCount, Colors.red, isDark),
              ],
            ),
          ),
          const SizedBox(height: 15),
          Expanded(
            child: dailyRecords.isEmpty 
              ? _buildEmptyHistory() 
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  physics: const BouncingScrollPhysics(),
                  itemCount: dailyRecords.length,
                  itemBuilder: (context, index) => _buildHistoryTimelineCard(dailyRecords[index], isDark),
                ),
          ),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildStatChip(String label, int count, Color color, bool isDark) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withOpacity(isDark ? 0.1 : 0.05),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Text(count.toString(), style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.bold)),
            Text(label, style: TextStyle(color: color.withOpacity(0.7), fontSize: 11, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryTimelineCard(AttendanceRecord record, bool isDark) {
    Color statusColor = record.status == AttendanceStatus.present ? Colors.green : Colors.red;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Container(width: 5, decoration: BoxDecoration(color: statusColor, borderRadius: const BorderRadius.horizontal(left: Radius.circular(18)))),
            Expanded(
              child: ListTile(
                leading: CircleAvatar(backgroundColor: statusColor.withOpacity(0.1), child: Icon(record.status == AttendanceStatus.present ? Icons.check : Icons.close, color: statusColor, size: 20)),
                title: Text(record.subject, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text("Shift: ${record.shift}", style: const TextStyle(fontSize: 12)),
                trailing: Text(record.status.name.toUpperCase(), style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterBar() {
    List<String> months = ['All', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return SizedBox(
      height: 45,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: months.length,
        itemBuilder: (context, index) {
          bool isSelected = _historyFilter == months[index];
          return GestureDetector(
            onTap: () => setState(() => _historyFilter = months[index]),
            child: Container(
              margin: const EdgeInsets.only(right: 10),
              padding: const EdgeInsets.symmetric(horizontal: 18),
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFF6366F1) : (widget.isDarkMode ? Colors.white10 : Colors.white),
                borderRadius: BorderRadius.circular(15),
              ),
              alignment: Alignment.center,
              child: Text(months[index], style: TextStyle(color: isSelected ? Colors.white : Colors.grey, fontSize: 13, fontWeight: FontWeight.bold)),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHistoryCalendar(bool isDark) => Container(
    margin: const EdgeInsets.all(15),
    decoration: BoxDecoration(color: isDark ? const Color(0xFF1E293B) : Colors.white, borderRadius: BorderRadius.circular(25)),
    child: TableCalendar(
      firstDay: DateTime.utc(2020), lastDay: DateTime.utc(2030), focusedDay: _focusedDay,
      calendarFormat: CalendarFormat.twoWeeks,
      selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
      onDaySelected: (sel, foc) => setState(() { _selectedDay = sel; _focusedDay = foc; }),
      calendarStyle: const CalendarStyle(selectedDecoration: BoxDecoration(color: Color(0xFF6366F1), shape: BoxShape.circle)),
      headerStyle: const HeaderStyle(formatButtonVisible: false, titleCentered: true),
    ),
  );

  // --- PROFESSIONAL ADD SHEET ---
  void _showProfessionalAddSheet(String? oldName) {
    final controller = TextEditingController(text: oldName);
    final isDark = widget.isDarkMode;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        ),
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom + 30, left: 25, right: 25, top: 15),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.withOpacity(0.3), borderRadius: BorderRadius.circular(10)))),
            const SizedBox(height: 25),
            Row(
              children: [
                CircleAvatar(backgroundColor: const Color(0xFF6366F1).withOpacity(0.1), child: Icon(oldName == null ? Icons.add : Icons.edit, color: const Color(0xFF6366F1))),
                const SizedBox(width: 15),
                Text(oldName == null ? "New Subject" : "Rename Subject", style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 10),
            Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: Colors.orange.withOpacity(0.1), borderRadius: BorderRadius.circular(8)), child: Text("Adding to $_selectedShift Shift", style: const TextStyle(color: Colors.orange, fontSize: 12, fontWeight: FontWeight.bold))),
            const SizedBox(height: 25),
            TextField(
              controller: controller,
              autofocus: true,
              decoration: InputDecoration(
                hintText: "e.g. Mathematics",
                filled: true,
                fillColor: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.withOpacity(0.05),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: Color(0xFF6366F1), width: 2)),
              ),
            ),
            const SizedBox(height: 25),
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6366F1), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
                onPressed: () {
                  if (controller.text.trim().isNotEmpty) {
                    setState(() {
                      if (oldName == null) {
                        _sections[_selectedShift]!.add(controller.text.trim());
                      } else {
                        int i = _sections[_selectedShift]!.indexOf(oldName);
                        _sections[_selectedShift]![i] = controller.text.trim();
                      }
                    });
                    _saveAll();
                    Navigator.pop(context);
                  }
                },
                child: const Text("CONFIRM", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- HELPERS & OTHER UI ---
  void _showResetConfirmation() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Wipe All Data?"),
        content: const Text("This will delete your subject list AND your attendance history forever."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: Colors.red), onPressed: () { Navigator.pop(context); _resetSemester(); }, child: const Text("Delete", style: TextStyle(color: Colors.white))),
        ],
      ),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      height: 70,
      margin: const EdgeInsets.fromLTRB(24, 0, 24, 20),
      decoration: BoxDecoration(color: const Color(0xFF1E293B), borderRadius: BorderRadius.circular(25)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _navItem(Icons.grid_view_rounded, "Track", 0),
          _navItem(Icons.history_rounded, "History", 1),
        ],
      ),
    );
  }

  Widget _navItem(IconData icon, String label, int index) {
    bool active = _currentIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _currentIndex = index),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(icon, color: active ? Colors.white : Colors.white38),
        Text(label, style: TextStyle(color: active ? Colors.white : Colors.white38, fontSize: 10)),
      ]),
    );
  }

  Widget _buildShiftToggle() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: SegmentedButton<String>(
        segments: const [
          ButtonSegment(value: 'Morning', label: Text('Morning'), icon: Icon(Icons.wb_sunny_outlined)),
          ButtonSegment(value: 'Evening', label: Text('Evening'), icon: Icon(Icons.nightlight_outlined)),
        ],
        selected: {_selectedShift},
        onSelectionChanged: (val) => setState(() => _selectedShift = val.first),
      ),
    );
  }

  void _showOptionsBottomSheet(String subject) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(leading: const Icon(Icons.edit), title: const Text("Edit"), onTap: () { Navigator.pop(context); _showProfessionalAddSheet(subject); }),
          ListTile(leading: const Icon(Icons.delete, color: Colors.red), title: const Text("Delete"), onTap: () { setState(() => _sections[_selectedShift]!.remove(subject)); _saveAll(); Navigator.pop(context); }),
        ],
      ),
    );
  }

  Widget _buildNoSubjectsState() => const Center(child: Text("Click '+' to add subjects", style: TextStyle(color: Colors.grey)));
  Widget _buildEmptyHistory() => const Center(child: Text("No records for this day", style: TextStyle(color: Colors.grey)));
}