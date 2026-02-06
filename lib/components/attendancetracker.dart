import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';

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
}

class AttendanceTracker extends StatefulWidget {
  final List<String>? subjectNames;
  const AttendanceTracker({super.key, this.subjectNames});

  @override
  State<AttendanceTracker> createState() => _AttendanceTrackerState();
}

class _AttendanceTrackerState extends State<AttendanceTracker> {
  int _currentIndex = 0;
  late Map<String, List<String>> _sections;
  final List<AttendanceRecord> _attendanceData = [];
  String _selectedShift = 'Morning';

  @override
  void initState() {
    super.initState();
    _sections = {
      'Morning': widget.subjectNames ?? ['Mathematics', 'Physics', 'Chemistry'],
      'Evening': ['Computer Science', 'English'],
    };
  }

  // --- LOGIC: SUBJECT MANAGEMENT ---

  void _showSubjectDialog({String? oldName, bool isEdit = false}) {
    final TextEditingController controller = TextEditingController(text: oldName);
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(isEdit ? "Edit Subject" : "Add New Subject"),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: "Enter name",
            border: OutlineInputBorder(),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(shape: const StadiumBorder()),
            onPressed: () {
              final newName = controller.text.trim();
              if (newName.isNotEmpty) {
                setState(() {
                  if (isEdit && oldName != null) {
                    int index = _sections[_selectedShift]!.indexOf(oldName);
                    _sections[_selectedShift]![index] = newName;
                    for (var record in _attendanceData) {
                      if (record.subject == oldName && record.shift == _selectedShift) {
                        record.subject = newName;
                      }
                    }
                  } else {
                    _sections[_selectedShift]!.add(newName);
                  }
                });
                Navigator.pop(context);
              }
            },
            child: Text(isEdit ? "Update" : "Add"),
          ),
        ],
      ),
    );
  }

  Future<bool?> _confirmDelete(String subject) async {
    return await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Delete Subject?"),
        content: Text("Are you sure you want to remove '$subject'? This will clear today's status."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red[50],
              foregroundColor: Colors.red,
              elevation: 0,
              shape: const StadiumBorder(),
            ),
            onPressed: () => Navigator.pop(context, true), 
            child: const Text("Delete", style: TextStyle(fontWeight: FontWeight.bold))
          ),
        ],
      ),
    );
  }

  // --- ATTENDANCE LOGIC ---

  double get _overallAttendance {
    if (_attendanceData.isEmpty) return 0.0;
    final present = _attendanceData.where((r) => r.status == AttendanceStatus.present).length;
    return (present / _attendanceData.length) * 100;
  }

  void _markAttendance(String subject, AttendanceStatus status) {
    final today = DateTime.now();
    setState(() {
      _attendanceData.removeWhere((r) => 
        r.subject == subject && r.shift == _selectedShift && DateUtils.isSameDay(r.date, today));
      _attendanceData.add(AttendanceRecord(
        subject: subject, date: today, shift: _selectedShift, status: status
      ));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: _currentIndex == 0 ? _buildTrackerPage() : _buildHistoryPage(),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        selectedItemColor: Colors.blue[800],
        onTap: (index) => setState(() => _currentIndex = index),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.calendar_today), label: 'Track'),
          BottomNavigationBarItem(icon: Icon(Icons.history), label: 'History'),
        ],
      ),
    );
  }

  Widget _buildTrackerPage() {
    return SafeArea(
      child: Column(
        children: [
          _buildOverallStatsCard(),
          _buildShiftToggle(),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _sections[_selectedShift]!.length,
              itemBuilder: (context, index) {
                final subject = _sections[_selectedShift]![index];
                return Dismissible(
                  key: Key(subject + _selectedShift),
                  direction: DismissDirection.endToStart,
                  confirmDismiss: (dir) => _confirmDelete(subject),
                  onDismissed: (dir) => setState(() => _sections[_selectedShift]!.remove(subject)),
                  background: Container(
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(15)),
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20),
                    child: const Icon(Icons.delete_sweep, color: Colors.white, size: 28),
                  ),
                  child: _buildSubjectCard(subject),
                );
              },
            ),
          ),
          _addSubjectFooter(),
        ],
      ),
    );
  }

  Widget _buildSubjectCard(String subject) {
    final today = DateTime.now();
    AttendanceStatus currentStatus = AttendanceStatus.none;
    try {
      currentStatus = _attendanceData.firstWhere((r) => 
        r.subject == subject && r.shift == _selectedShift && DateUtils.isSameDay(r.date, today)).status;
    } catch (_) {}

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15), side: BorderSide(color: Colors.grey[300]!)),
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(subject, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          // EDIT BUTTON
                          GestureDetector(
                            onTap: () => _showSubjectDialog(oldName: subject, isEdit: true),
                            child: Row(
                              children: [
                                Icon(Icons.edit, size: 14, color: Colors.blue[700]),
                                const SizedBox(width: 4),
                                Text("Edit", style: TextStyle(color: Colors.blue[700], fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          // --- NEW IMPRESSIVE DELETE BUTTON ---
                          GestureDetector(
                            onTap: () async {
                              final deleteConfirmed = await _confirmDelete(subject);
                              if (deleteConfirmed == true) {
                                setState(() => _sections[_selectedShift]!.remove(subject));
                              }
                            },
                            child: Row(
                              children: [
                                const Icon(Icons.delete_outline, size: 14, color: Colors.redAccent),
                                const SizedBox(width: 4),
                                Text("Delete", style: TextStyle(color: Colors.redAccent[700], fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // ATTENDANCE BUTTONS
                Wrap(
                  spacing: 12,
                  children: [
                    _circularStatusBtn(Icons.check, Colors.green, currentStatus == AttendanceStatus.present, 
                      () => _markAttendance(subject, AttendanceStatus.present)),
                    _circularStatusBtn(Icons.close, Colors.red, currentStatus == AttendanceStatus.absent, 
                      () => _markAttendance(subject, AttendanceStatus.absent)),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _circularStatusBtn(IconData icon, Color color, bool isActive, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 45, width: 45,
        decoration: BoxDecoration(
          color: isActive ? color : Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: isActive ? color : Colors.grey[300]!),
          boxShadow: isActive ? [BoxShadow(color: color.withOpacity(0.4), blurRadius: 8, offset: const Offset(0, 4))] : [],
        ),
        child: Icon(icon, color: isActive ? Colors.white : Colors.grey[400], size: 24),
      ),
    );
  }

  Widget _buildOverallStatsCard() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [Colors.blue[900]!, Colors.blue[600]!]),
        borderRadius: BorderRadius.circular(25),
        boxShadow: [BoxShadow(color: Colors.blue.withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 8))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("TOTAL PROGRESS", style: TextStyle(color: Colors.white70, letterSpacing: 1.2, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text("${_overallAttendance.toStringAsFixed(1)}%", 
                style: const TextStyle(color: Colors.white, fontSize: 48, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: _overallAttendance / 100,
              backgroundColor: Colors.white24,
              color: Colors.white,
              minHeight: 10,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShiftToggle() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: ['Morning', 'Evening'].map((shift) {
          bool isSelected = _selectedShift == shift;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _selectedShift = shift),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: isSelected ? Colors.blue[800] : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: isSelected ? Colors.blue[800]! : Colors.grey[300]!),
                ),
                child: Center(
                  child: Text(shift, style: TextStyle(color: isSelected ? Colors.white : Colors.black54, fontWeight: FontWeight.bold)),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _addSubjectFooter() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: ElevatedButton.icon(
        onPressed: () => _showSubjectDialog(), 
        icon: const Icon(Icons.add_task),
        label: const Text("New Semester Subject"),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 55),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        ),
      ),
    );
  }

  Widget _buildHistoryPage() {
    final Map<DateTime, List<AttendanceRecord>> absentEvents = {};
    for (var record in _attendanceData.where((r) => r.status == AttendanceStatus.absent)) {
      final date = DateTime(record.date.year, record.date.month, record.date.day);
      if (absentEvents[date] == null) absentEvents[date] = [];
      absentEvents[date]!.add(record);
    }

    return SafeArea(
      child: Column(
        children: [
          TableCalendar(
            firstDay: DateTime.utc(2025, 1, 1),
            lastDay: DateTime.utc(2030, 12, 31),
            focusedDay: DateTime.now(),
            calendarStyle: CalendarStyle(
              markerDecoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
              todayDecoration: BoxDecoration(color: Colors.blue[300], shape: BoxShape.circle),
              selectedDecoration: const BoxDecoration(color: Colors.blue, shape: BoxShape.circle),
            ),
            headerStyle: const HeaderStyle(formatButtonVisible: false, titleCentered: true),
            eventLoader: (day) => absentEvents[day] ?? [],
          ),
          const Divider(height: 1),
          Expanded(
            child: absentEvents.isEmpty 
              ? const Center(child: Text("Perfect attendance so far!"))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: absentEvents.entries.map((entry) => Card(
                    child: ListTile(
                      leading: const Icon(Icons.error_outline, color: Colors.red),
                      title: Text(DateFormat('EEEE, MMM d').format(entry.key)),
                      subtitle: Text("Missed: ${entry.value.map((e) => e.subject).join(', ')}"),
                    ),
                  )).toList(),
                ),
          ),
        ],
      ),
    );
  }
}