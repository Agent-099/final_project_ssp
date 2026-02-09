import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import 'dart:ui';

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
  final bool isDarkMode; // Added for theme support

  const AttendanceTracker({super.key, this.subjectNames, required this.isDarkMode});

  @override
  State<AttendanceTracker> createState() => _AttendanceTrackerState();
}

class _AttendanceTrackerState extends State<AttendanceTracker> {
  int _currentIndex = 0;
  late Map<String, List<String>> _sections;
  final List<AttendanceRecord> _attendanceData = [];
  String _selectedShift = 'Morning';
  
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
    _sections = {
      'Morning': widget.subjectNames ?? ['Mathematics', 'Physics', 'Chemistry'],
      'Evening': ['Computer Science', 'English'],
    };
  }

  // --- LOGIC HELPERS ---

  double get _overallAttendance {
    if (_attendanceData.isEmpty) return 0.0;
    final present = _attendanceData.where((r) => r.status == AttendanceStatus.present).length;
    return (present / _attendanceData.length);
  }

  String _getCompliment(double percent) {
    if (percent >= 0.9) return "Elite Performance! 🔥";
    if (percent >= 0.75) return "Keep it up, Champ! 🚀";
    if (percent >= 0.5) return "Steady Progress. 👍";
    return "Time to step up! 💪";
  }

  Color _getStatusColor(double percent) {
    if (percent >= 0.8) return const Color(0xFF10B981); 
    if (percent >= 0.6) return const Color(0xFFF59E0B); 
    return const Color.fromARGB(255, 7, 2, 158); 
  }

  void _markAttendance(String subject, AttendanceStatus status) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    
    setState(() {
      _attendanceData.removeWhere((r) =>
          r.subject == subject && r.shift == _selectedShift && isSameDay(r.date, today));
      _attendanceData.add(AttendanceRecord(
          subject: subject, date: today, shift: _selectedShift, status: status));
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDarkMode;
    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
      body: _currentIndex == 0 ? _buildTrackerPage() : _buildHistoryPage(),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildBottomNav() {
    final isDark = widget.isDarkMode;
    return Container(
      margin: const EdgeInsets.fromLTRB(24, 0, 24, 30),
      height: 70,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFF1E293B), // Keeping the dark bar look
        borderRadius: BorderRadius.circular(30),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 20)],
        border: isDark ? Border.all(color: Colors.white10) : null,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _navItem(Icons.dashboard_rounded, "Track", 0),
          _navItem(Icons.history_rounded, "History", 1),
        ],
      ),
    );
  }

  Widget _navItem(IconData icon, String label, int index) {
    bool isActive = _currentIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _currentIndex = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: isActive ? Colors.white.withOpacity(0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Icon(icon, color: isActive ? Colors.white : Colors.white54),
            if (isActive) const SizedBox(width: 8),
            if (isActive)
              Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _buildTrackerPage() {
    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(child: _buildDynamicHeader()),
        SliverToBoxAdapter(child: _buildShiftToggle()),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final subject = _sections[_selectedShift]![index];
                return _buildModernSubjectCard(subject);
              },
              childCount: _sections[_selectedShift]!.length,
            ),
          ),
        ),
        SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.all(20), child: _addSubjectButton())),
        const SliverToBoxAdapter(child: SizedBox(height: 100)),
      ],
    );
  }

  Widget _buildDynamicHeader() {
    double percent = _overallAttendance;
    Color themeColor = _getStatusColor(percent);
    return Container(
      padding: const EdgeInsets.fromLTRB(30, 80, 30, 40),
      decoration: BoxDecoration(color: themeColor, borderRadius: const BorderRadius.vertical(bottom: Radius.circular(50))),
      child: Row(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(width: 80, height: 80, child: CircularProgressIndicator(value: percent, strokeWidth: 8, backgroundColor: Colors.white24, valueColor: const AlwaysStoppedAnimation(Colors.white))),
              Text("${(percent * 100).toInt()}%", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18)),
            ],
          ),
          const SizedBox(width: 20),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text("ATTENDANCE", style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w800, letterSpacing: 1.5, fontSize: 11)),
            Text(_getCompliment(percent), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
          ])),
        ],
      ),
    );
  }

  Widget _buildShiftToggle() {
    final isDark = widget.isDarkMode;
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withOpacity(0.05) : Colors.white, 
          borderRadius: BorderRadius.circular(20),
          border: isDark ? Border.all(color: Colors.white10) : null,
        ),
        child: Row(
          children: ['Morning', 'Evening'].map((shift) {
            bool isSel = _selectedShift == shift;
            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _selectedShift = shift),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: isSel ? (isDark ? const Color(0xFF6366F1) : const Color(0xFF1E293B)) : Colors.transparent, 
                    borderRadius: BorderRadius.circular(15)
                  ),
                  child: Center(child: Text(shift, style: TextStyle(color: isSel ? Colors.white : (isDark ? Colors.white54 : Colors.blueGrey), fontWeight: FontWeight.bold))),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildModernSubjectCard(String subject) {
    final isDark = widget.isDarkMode;
    final today = DateTime.now();
    AttendanceStatus currentStatus = AttendanceStatus.none;
    try {
      currentStatus = _attendanceData.firstWhere((r) => r.subject == subject && r.shift == _selectedShift && isSameDay(r.date, today)).status;
    } catch (_) {}

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.05) : Colors.white, 
        borderRadius: BorderRadius.circular(25), 
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.1 : 0.02), blurRadius: 10)],
        border: isDark ? Border.all(color: Colors.white10) : null,
      ),
      child: Row(
        children: [
          Expanded(child: Text(subject, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: isDark ? Colors.white : const Color(0xFF1E293B)))),
          _statusPill(Icons.check_rounded, const Color(0xFF10B981), currentStatus == AttendanceStatus.present, () => _markAttendance(subject, AttendanceStatus.present)),
          const SizedBox(width: 10),
          _statusPill(Icons.close_rounded, const Color(0xFFEF4444), currentStatus == AttendanceStatus.absent, () => _markAttendance(subject, AttendanceStatus.absent)),
        ],
      ),
    );
  }

  Widget _statusPill(IconData icon, Color color, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: active ? color : color.withOpacity(0.08), borderRadius: BorderRadius.circular(18)),
        child: Icon(icon, color: active ? Colors.white : color, size: 22),
      ),
    );
  }

  Widget _addSubjectButton() {
    final isDark = widget.isDarkMode;
    return ElevatedButton(
      onPressed: () => _showSubjectDialog(),
      style: ElevatedButton.styleFrom(
        backgroundColor: isDark ? const Color(0xFF6366F1) : const Color(0xFF1E293B), 
        padding: const EdgeInsets.symmetric(vertical: 18), 
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))
      ),
      child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.add_circle_outline, color: Colors.white), SizedBox(width: 8), Text("NEW SUBJECT", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))]),
    );
  }

  Widget _buildHistoryPage() {
    final isDark = widget.isDarkMode;
    final DateTime displayDate = _selectedDay ?? DateTime.now();

    final dailyRecords = _attendanceData.where((r) {
      return r.date.year == displayDate.year && 
             r.date.month == displayDate.month && 
             r.date.day == displayDate.day;
    }).toList();

    final presentCount = dailyRecords.where((r) => r.status == AttendanceStatus.present).length;
    final absentCount = dailyRecords.where((r) => r.status == AttendanceStatus.absent).length;

    return SafeArea(
      child: Column(
        children: [
          TableCalendar(
            firstDay: DateTime.utc(2024, 1, 1),
            lastDay: DateTime.utc(2030, 12, 31),
            focusedDay: _focusedDay,
            selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
            calendarFormat: CalendarFormat.twoWeeks,
            onDaySelected: (selectedDay, focusedDay) {
              setState(() {
                _selectedDay = selectedDay;
                _focusedDay = focusedDay;
              });
            },
            calendarStyle: CalendarStyle(
              selectedDecoration: BoxDecoration(color: isDark ? const Color(0xFF6366F1) : const Color(0xFF1E293B), shape: BoxShape.circle),
              todayDecoration: const BoxDecoration(color: Color(0xFF6366F1), shape: BoxShape.circle),
              markerDecoration: const BoxDecoration(color: Colors.redAccent, shape: BoxShape.circle),
              defaultTextStyle: TextStyle(color: isDark ? Colors.white : Colors.black),
              weekendTextStyle: TextStyle(color: isDark ? Colors.white54 : Colors.red),
              outsideTextStyle: const TextStyle(color: Colors.grey),
            ),
            headerStyle: HeaderStyle(
              formatButtonVisible: false, 
              titleCentered: true,
              titleTextStyle: TextStyle(color: isDark ? Colors.white : Colors.black, fontWeight: FontWeight.bold),
              leftChevronIcon: Icon(Icons.chevron_left, color: isDark ? Colors.white : Colors.black),
              rightChevronIcon: Icon(Icons.chevron_right, color: isDark ? Colors.white : Colors.black),
            ),
            daysOfWeekStyle: DaysOfWeekStyle(
              weekdayStyle: TextStyle(color: isDark ? Colors.white70 : Colors.black87),
              weekendStyle: TextStyle(color: isDark ? Colors.white54 : Colors.redAccent),
            ),
          ),
          
          const SizedBox(height: 10),
          
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(DateFormat('MMMM dd, yyyy').format(displayDate), style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: isDark ? Colors.white : const Color(0xFF1E293B))),
                Text("${dailyRecords.length} Classes", style: TextStyle(color: isDark ? Colors.white38 : Colors.blueGrey, fontWeight: FontWeight.w600)),
              ],
            ),
          ),

          Expanded(
            child: dailyRecords.isEmpty 
              ? _buildEmptyHistory()
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: dailyRecords.length,
                  itemBuilder: (context, index) {
                    final record = dailyRecords[index];
                    return _buildHistoryCard(record, record.status == AttendanceStatus.present);
                  },
                ),
          ),

          if (dailyRecords.isNotEmpty) _buildDailySummary(presentCount, absentCount),
        ],
      ),
    );
  }

  Widget _buildHistoryCard(AttendanceRecord record, bool isPresent) {
    final isDark = widget.isDarkMode;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.05) : Colors.white, 
        borderRadius: BorderRadius.circular(20), 
        border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade100)
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: (isPresent ? Colors.green : Colors.red).withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
            child: Icon(isPresent ? Icons.check_circle_rounded : Icons.cancel_rounded, color: isPresent ? Colors.green : Colors.red, size: 20),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(record.subject, style: TextStyle(fontWeight: FontWeight.w800, color: isDark ? Colors.white : const Color(0xFF1E293B))),
              Text(record.shift, style: TextStyle(color: isDark ? Colors.white30 : Colors.grey.shade500, fontSize: 12, fontWeight: FontWeight.bold)),
            ]),
          ),
          Text(isPresent ? "PRESENT" : "ABSENT", style: TextStyle(color: isPresent ? Colors.green : Colors.red, fontWeight: FontWeight.w900, fontSize: 11)),
        ],
      ),
    );
  }

  Widget _buildDailySummary(int present, int absent) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 110),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: const Color(0xFF1E293B), borderRadius: BorderRadius.circular(25), border: Border.all(color: Colors.white10)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _summaryItem("Present", present.toString(), Colors.greenAccent),
          Container(width: 1, height: 30, color: Colors.white12),
          _summaryItem("Absent", absent.toString(), Colors.redAccent),
        ],
      ),
    );
  }

  Widget _summaryItem(String label, String value, Color color) {
    return Column(children: [
      Text(value, style: TextStyle(color: color, fontSize: 24, fontWeight: FontWeight.w900)),
      Text(label, style: const TextStyle(color: Colors.white54, fontSize: 12, fontWeight: FontWeight.bold)),
    ]);
  }

  Widget _buildEmptyHistory() {
    return Center(
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(Icons.event_busy_rounded, size: 60, color: Colors.grey.shade300),
        const SizedBox(height: 10),
        Text("No records for this day", style: TextStyle(color: Colors.grey.shade400, fontWeight: FontWeight.bold)),
      ]),
    );
  }

  void _showSubjectDialog({String? oldName, bool isEdit = false}) {
    final isDark = widget.isDarkMode;
    final controller = TextEditingController(text: oldName);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        title: Text(isEdit ? "Update Subject" : "New Subject", style: TextStyle(color: isDark ? Colors.white : Colors.black)),
        content: TextField(
          controller: controller,
          style: TextStyle(color: isDark ? Colors.white : Colors.black),
          decoration: InputDecoration(
            hintText: "Mathematics...", 
            hintStyle: const TextStyle(color: Colors.grey),
            filled: true, 
            fillColor: isDark ? Colors.white.withOpacity(0.05) : Colors.grey[100], 
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none)
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Close")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6366F1)),
            onPressed: () { 
              if (controller.text.isNotEmpty) { 
                setState(() { 
                  if (isEdit) { 
                    int i = _sections[_selectedShift]!.indexOf(oldName!); 
                    _sections[_selectedShift]![i] = controller.text; 
                  } else { 
                    _sections[_selectedShift]!.add(controller.text); 
                  } 
                }); 
                Navigator.pop(context); 
              } 
            }, 
            child: const Text("Save", style: TextStyle(color: Colors.white))
          ),
        ],
      ),
    );
  }
}