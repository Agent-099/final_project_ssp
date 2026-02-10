import 'dart:ui';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; 
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:studyplannerapp/components/studyplanner.dart';

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  String get uid => FirebaseAuth.instance.currentUser?.uid ?? '';

  final _formKey = GlobalKey<FormState>();
  final titleCtrl = TextEditingController();
  final subjectCtrl = TextEditingController();
  DateTime? selectedDate;
  String selectedPriority = 'medium';

  String _getGreeting() {
    var hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  void _clearInputs() {
    titleCtrl.clear();
    subjectCtrl.clear();
    selectedDate = null;
    selectedPriority = 'medium';
  }

  Future<double> _calculateLiveAttendance() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      String userKey = "attendance_${uid.isNotEmpty ? uid : 'guest'}";
      final String? data = prefs.getString(userKey);
      if (data == null) return 0.0;
      final List<dynamic> decoded = jsonDecode(data);
      if (decoded.isEmpty) return 0.0;
      int presentCount = decoded.where((item) => item['status'] == 'present').length;
      return (presentCount / decoded.length) * 100;
    } catch (e) {
      return 0.0;
    }
  }

  dynamic _getNextSession() {
    try {
      return StudyPlanner.sessions.firstWhere(
        (s) => s.status == SessionStatus.pending,
      );
    } catch (e) {
      return null;
    }
  }

  void _addAssignmentToFirestore() {
    if (!_formKey.currentState!.validate() || selectedDate == null) return;

    FirebaseFirestore.instance.collection('users').doc(uid).collection('tasks').add({
      'title': titleCtrl.text,
      'subject': subjectCtrl.text,
      'dueDate': Timestamp.fromDate(selectedDate!),
      'status': 'pending',
      'priority': selectedPriority,
      'isCompleted': false,
      'createdAt': FieldValue.serverTimestamp(),
    });

    Navigator.pop(context);
    _clearInputs();
    HapticFeedback.mediumImpact();
  }

  @override
  Widget build(BuildContext context) {
    final String currentDate = DateFormat('EEEE, MMM d').format(DateTime.now());
    final nextSession = _getNextSession();

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('users').doc(uid).snapshots(),
      builder: (context, userSnapshot) {
        if (!userSnapshot.hasData) return const Scaffold(body: Center(child: CircularProgressIndicator()));

        var userData = userSnapshot.data!.data() as Map<String, dynamic>?;
        String nickname = userData?['nickname'] ?? 'Student';
        double studyHours = (userData?['totalStudyHours'] ?? 0).toDouble();

        return FutureBuilder<double>(
          future: _calculateLiveAttendance(),
          builder: (context, attendanceSnapshot) {
            double liveAttendance = attendanceSnapshot.data ?? 0.0;

            return StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('users').doc(uid).collection('tasks').snapshots(),
              builder: (context, taskSnapshot) {
                int pendingTasks = 0;
                if (taskSnapshot.hasData) {
                  pendingTasks = taskSnapshot.data!.docs.where((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    return (data['isCompleted'] ?? false) == false;
                  }).length;
                }

                return Scaffold(
                  backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                  body: Stack(
                    children: [
                      _buildBackgroundDecor(),
                      SafeArea(
                        child: SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _PremiumHeader(nickname: nickname, greeting: _getGreeting(), currentDate: currentDate),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 20),
                                child: Column(
                                  children: [
                                    _EnhancedBentoGrid(
                                      studyHours: studyHours.toInt(), 
                                      attendanceRate: liveAttendance, 
                                      pendingTasks: pendingTasks
                                    ),
                                    const SizedBox(height: 32),
                                    _buildSectionHeader(context, "Quick Actions"),
                                    const SizedBox(height: 16),
                                    _buildQuickActionRow(context),
                                    const SizedBox(height: 32),
                                    _buildSectionHeader(context, "Next Study Session"),
                                    const SizedBox(height: 16),
                                    nextSession != null 
                                    ? _GlassScheduleCard(
                                        time: nextSession.time,
                                        subject: nextSession.subject,
                                        topic: 'Duration: ${nextSession.duration}',
                                        color: nextSession.color,
                                        icon: Icons.timer_outlined,
                                      )
                                    : const _GlassScheduleCard(
                                        time: 'DONE',
                                        subject: 'All Caught Up!',
                                        topic: 'No sessions left in planner',
                                        color: Color(0xFF10B981),
                                        icon: Icons.check_circle_outline,
                                      ),
                                    const SizedBox(height: 32),
                                    _buildSectionHeader(context, "Performance Tracker"),
                                    const SizedBox(height: 16),
                                    _DarkProgressCard(studyHours: studyHours.toInt(), attendanceRate: liveAttendance),
                                    const SizedBox(height: 100),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildBackgroundDecor() {
    return Positioned(
      top: -50, left: -50,
      child: CircleAvatar(radius: 120, backgroundColor: const Color(0xFF6366F1).withOpacity(0.1)),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Row(
      children: [
        Container(width: 4, height: 24, decoration: BoxDecoration(color: const Color(0xFF6366F1), borderRadius: BorderRadius.circular(10))),
        const SizedBox(width: 12),
        Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
      ],
    );
  }

  Widget _buildQuickActionRow(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        _QuickActionIcon(
          icon: Icons.add_task_rounded, label: "Add Task", color: const Color(0xFF6366F1),
          onTap: () => _showAddTaskSheet(context),
        ),
        const SizedBox(width: 20),
        _QuickActionIcon(
          icon: Icons.sync_rounded, label: "Sync", color: Colors.teal,
          onTap: () {},
        ),
        const SizedBox(width: 20),
        _QuickActionIcon(
          icon: Icons.logout_rounded, label: "Logout", color: Colors.redAccent,
          onTap: () => FirebaseAuth.instance.signOut(),
        ),
      ],
    );
  }

  void _showAddTaskSheet(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    String localPriority = 'medium';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          ),
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom + 20, left: 25, right: 25, top: 12),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10)))),
                const SizedBox(height: 25),
                Text("Create Task", style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                const SizedBox(height: 20),
                _buildSheetTextField(titleCtrl, "Title", Icons.edit, isDark),
                const SizedBox(height: 12),
                _buildSheetTextField(subjectCtrl, "Subject", Icons.book, isDark),
                const SizedBox(height: 20),
                const Text("Priority", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                const SizedBox(height: 10),
                Row(
                  children: ['low', 'medium', 'high'].map((p) {
                    bool isSelected = localPriority == p;
                    Color pColor = p == 'high' ? Colors.red : (p == 'medium' ? Colors.orange : Colors.green);
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => setSheetState(() => localPriority = p),
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: isSelected ? pColor : pColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Center(child: Text(p.toUpperCase(), style: TextStyle(color: isSelected ? Colors.white : pColor, fontWeight: FontWeight.bold, fontSize: 12))),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),
                ListTile(
                  onTap: () async {
                    final date = await showDatePicker(context: context, firstDate: DateTime.now(), lastDate: DateTime(2030), initialDate: DateTime.now());
                    if (date != null) setSheetState(() => selectedDate = date);
                  },
                  tileColor: isDark ? Colors.white.withOpacity(0.05) : Colors.grey[100],
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                  leading: const Icon(Icons.calendar_today, size: 20, color: Color(0xFF6366F1)),
                  title: Text(selectedDate == null ? "Select Date" : DateFormat.yMMMd().format(selectedDate!)),
                ),
                const SizedBox(height: 25),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6366F1), padding: const EdgeInsets.all(16), shape: const StadiumBorder()),
                    onPressed: () {
                      selectedPriority = localPriority;
                      _addAssignmentToFirestore();
                    },
                    child: const Text("Save Task", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSheetTextField(TextEditingController ctrl, String hint, IconData icon, bool isDark) {
    return TextFormField(
      controller: ctrl,
      style: TextStyle(color: isDark ? Colors.white : Colors.black),
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: Icon(icon, color: const Color(0xFF6366F1)),
        filled: true,
        fillColor: isDark ? Colors.white.withOpacity(0.05) : Colors.grey[100],
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
      ),
    );
  }
}

// --- REMAINING UI COMPONENTS (SAME AS ORIGINAL) ---

class _PremiumHeader extends StatelessWidget {
  final String nickname, greeting, currentDate;
  const _PremiumHeader({required this.nickname, required this.greeting, required this.currentDate});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24.0),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(currentDate, style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
      Text("$greeting, $nickname!", style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
    ]),
  );
}

class _EnhancedBentoGrid extends StatelessWidget {
  final int studyHours, pendingTasks; final double attendanceRate;
  const _EnhancedBentoGrid({required this.studyHours, required this.attendanceRate, required this.pendingTasks});
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 200,
    child: Row(children: [
      Expanded(child: _MainBentoCard(title: "Tasks", value: "$pendingTasks", icon: Icons.bolt, color: const Color(0xFF6366F1))),
      const SizedBox(width: 16),
      Expanded(child: Column(children: [
        _SmallBentoCard(label: "Attendance", value: "${attendanceRate.toInt()}%", icon: Icons.school, color: Colors.teal),
      ])),
    ]),
  );
}

class _MainBentoCard extends StatelessWidget {
  final String title, value; final IconData icon; final Color color;
  const _MainBentoCard({required this.title, required this.value, required this.icon, required this.color});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(24)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: Colors.white),
      const Spacer(),
      Text(value, style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold)),
      Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
    ]),
  );
}

class _SmallBentoCard extends StatelessWidget {
  final String label, value; final IconData icon; final Color color;
  const _SmallBentoCard({required this.label, required this.value, required this.icon, required this.color});
  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(color: Theme.of(context).brightness == Brightness.dark ? Colors.white10 : Colors.white, borderRadius: BorderRadius.circular(20)),
      child: Row(children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 8),
        Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
          Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
        ]),
      ]),
    ),
  );
}

class _GlassScheduleCard extends StatelessWidget {
  final String time, subject, topic; final Color color; final IconData icon;
  const _GlassScheduleCard({required this.time, required this.subject, required this.topic, required this.color, required this.icon});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(color: Theme.of(context).brightness == Brightness.dark ? Colors.white10 : Colors.white, borderRadius: BorderRadius.circular(24)),
    child: Row(children: [
      CircleAvatar(backgroundColor: color, child: Icon(icon, color: Colors.white)),
      const SizedBox(width: 16),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(subject, style: const TextStyle(fontWeight: FontWeight.bold)),
        Text(topic, style: const TextStyle(color: Colors.grey, fontSize: 12)),
      ])),
      Text(time, style: const TextStyle(color: Color(0xFF6366F1), fontWeight: FontWeight.bold)),
    ]),
  );
}

class _DarkProgressCard extends StatelessWidget {
  final int studyHours; final double attendanceRate;
  const _DarkProgressCard({required this.studyHours, required this.attendanceRate});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(color: const Color(0xFF0F172A), borderRadius: BorderRadius.circular(24)),
    child: Column(children: [
      _ProgressRow(label: "Attendance", current: attendanceRate.toInt(), total: 100),
      const SizedBox(height: 15),

    ]),
  );
}

class _ProgressRow extends StatelessWidget {
  final String label; final int current, total;
  const _ProgressRow({required this.label, required this.current, required this.total});
  @override
  Widget build(BuildContext context) => Column(children: [
    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
      Text("$current/$total", style: const TextStyle(color: Colors.white, fontSize: 12)),
    ]),
    const SizedBox(height: 8),
    LinearProgressIndicator(value: (current / total).clamp(0.0, 1.0), backgroundColor: Colors.white10, color: const Color(0xFF6366F1)),
  ]);
}

class _QuickActionIcon extends StatelessWidget {
  final IconData icon; final String label; final Color color; final VoidCallback? onTap;
  const _QuickActionIcon({required this.icon, required this.label, required this.color, this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Column(children: [
      Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(15)), child: Icon(icon, color: color)),
      const SizedBox(height: 4),
      Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
    ]),
  );
}