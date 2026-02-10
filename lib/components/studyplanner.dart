import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:ui';
import 'dart:convert';
import 'package:audioplayers/audioplayers.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

enum SessionStatus { pending, completed }

class StudySession {
  String id;
  String subject;
  String time;
  String duration;
  Color color;
  SessionStatus status;

  StudySession({
    required this.id,
    required this.subject,
    required this.time,
    required this.duration,
    required this.color,
    this.status = SessionStatus.pending,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'subject': subject,
    'time': time,
    'duration': duration,
    'color': color.value,
    'status': status == SessionStatus.completed ? 'completed' : 'pending',
  };

  factory StudySession.fromMap(Map<String, dynamic> map) => StudySession(
    id: map['id'],
    subject: map['subject'],
    time: map['time'],
    duration: map['duration'],
    color: Color(map['color']),
    status: map['status'] == 'completed' ? SessionStatus.completed : SessionStatus.pending,
  );
}

class StudyPlanner extends StatefulWidget {
  final bool isDarkMode;
  static List<StudySession> sessions = [];
  const StudyPlanner({super.key, required this.isDarkMode});

  @override
  State<StudyPlanner> createState() => _StudyPlannerState();
}

class _StudyPlannerState extends State<StudyPlanner> with TickerProviderStateMixin {
  late TabController _tabController;
  DateTime _selectedDate = DateTime.now();
  
  Timer? _timer;
  int _secondsRemaining = 0;
  int _totalSeconds = 0;
  bool _isTimerRunning = false;
  String _activeSubject = "";
  final AudioPlayer _audioPlayer = AudioPlayer();

  final subjectCtrl = TextEditingController();
  final timeCtrl = TextEditingController();
  final durationCtrl = TextEditingController();
  Color selectedColor = const Color(0xFF6366F1);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
  }

  // --- PERSISTENCE LOGIC ---
  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final String? savedData = prefs.getString('study_sessions');
    if (savedData != null) {
      final List<dynamic> decoded = jsonDecode(savedData);
      setState(() {
        StudyPlanner.sessions = decoded.map((m) => StudySession.fromMap(m)).toList();
      });
    } else {
      setState(() {
        StudyPlanner.sessions = [
          StudySession(id: '1', subject: 'Mathematics', time: '09:00 AM', duration: '2h', color: const Color(0xFF6366F1)),
          StudySession(id: '2', subject: 'Physics', time: '01:00 PM', duration: '1.5h', color: const Color(0xFFF59E0B)),
        ];
      });
      _saveData();
    }
  }

  Future<void> _saveData() async {
    final prefs = await SharedPreferences.getInstance();
    final String encoded = jsonEncode(StudyPlanner.sessions.map((s) => s.toMap()).toList());
    await prefs.setString('study_sessions', encoded);
  }

  // --- LOGIC: UPDATE FIRESTORE FOR DASHBOARD SYNC ---
  Future<void> _syncHoursToFirestore(String durationStr, bool isAdding) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    // Convert "2h" or "1.5" to double
    double hours = double.tryParse(durationStr.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0.0;
    if (!isAdding) hours = -hours; // Deduct if unchecked

    await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
      'totalStudyHours': FieldValue.increment(hours),
      'lastUpdate': DateTime.now().toIso8601String(),
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _audioPlayer.dispose();
    _tabController.dispose();
    subjectCtrl.dispose();
    timeCtrl.dispose();
    durationCtrl.dispose();
    super.dispose();
  }

  void _startTimer(String subject, int minutes) {
    _timer?.cancel();
    setState(() {
      _activeSubject = subject;
      _totalSeconds = minutes * 60;
      _secondsRemaining = _totalSeconds;
      _isTimerRunning = true;
    });
    _runTimerLoop();
  }

  void _runTimerLoop() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining > 0) {
        setState(() => _secondsRemaining--);
      } else {
        _timer?.cancel();
        _playAlarm();
        setState(() => _isTimerRunning = false);
      }
    });
  }

  void _pauseResumeTimer() {
    if (_isTimerRunning) {
      _timer?.cancel();
      setState(() => _isTimerRunning = false);
    } else {
      setState(() => _isTimerRunning = true);
      _runTimerLoop();
    }
  }

  void _stopAndReset() {
    _timer?.cancel();
    setState(() {
      _secondsRemaining = 0;
      _isTimerRunning = false;
      _activeSubject = "";
    });
  }

  void _playAlarm() async {
    await _audioPlayer.play(AssetSource('funny_alarm.mp3'));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Time's up for $_activeSubject!"), 
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(label: "Stop", textColor: Colors.white, onPressed: () => _audioPlayer.stop()),
        ),
      );
    }
  }

  double get _overallProgress {
    if (StudyPlanner.sessions.isEmpty) return 0.0;
    final completed = StudyPlanner.sessions.where((s) => s.status == SessionStatus.completed).length;
    return (completed / StudyPlanner.sessions.length);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDarkMode;
    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFF),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showSessionDialog(),
        backgroundColor: isDark ? const Color(0xFF6366F1) : const Color(0xFF1E293B),
        label: const Text("ADD TASK", style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1, color: Colors.white)),
        icon: const Icon(Icons.add, color: Colors.white),
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeaderStats(),
            _buildDateSelector(),
            TabBar(
              controller: _tabController,
              labelColor: const Color(0xFF6366F1),
              unselectedLabelColor: isDark ? Colors.white30 : Colors.grey,
              labelStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
              indicator: const UnderlineTabIndicator(
                borderSide: BorderSide(width: 4, color: Color(0xFF6366F1)),
                insets: EdgeInsets.symmetric(horizontal: 40),
              ),
              tabs: const [Tab(text: 'SESSIONS'), Tab(text: 'CALENDAR')],
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _overallProgress == 1.0 && StudyPlanner.sessions.isNotEmpty ? _buildCongratsView() : _buildDailyList(),
                  _buildCalendarGridView(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderStats() {
    final isDark = widget.isDarkMode;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 500),
      width: double.infinity,
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: _activeSubject.isEmpty 
            ? (isDark ? [const Color(0xFF334155), const Color(0xFF1E293B)] : [const Color(0xFF1E293B), const Color(0xFF0F172A)])
            : [const Color(0xFF6366F1), const Color(0xFF4338CA)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(35),
        boxShadow: [
          BoxShadow(
            color: (_activeSubject.isEmpty ? Colors.black : const Color(0xFF6366F1)).withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          )
        ],
      ),
      child: _activeSubject.isEmpty ? _buildProgressView() : _buildGoogleTimerUI(),
    );
  }

  Widget _buildProgressView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text("DAILY PROGRESS", 
              style: TextStyle(color: Colors.white60, letterSpacing: 1.5, fontWeight: FontWeight.w800, fontSize: 11)),
            Icon(Icons.auto_awesome, color: Colors.amber.withOpacity(0.8), size: 18),
          ],
        ),
        const SizedBox(height: 10),
        Text("${(_overallProgress * 100).toStringAsFixed(0)}%", 
              style: const TextStyle(color: Colors.white, fontSize: 48, fontWeight: FontWeight.w900, letterSpacing: -1)),
        const SizedBox(height: 15),
        Stack(
          children: [
            Container(
              height: 12,
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
            ),
            AnimatedContainer(
              duration: const Duration(seconds: 1),
              height: 12,
              width: (MediaQuery.of(context).size.width - 88) * _overallProgress,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF10B981), Color(0xFF34D399)]),
                borderRadius: BorderRadius.circular(10),
                boxShadow: [BoxShadow(color: const Color(0xFF10B981).withOpacity(0.4), blurRadius: 8)],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildGoogleTimerUI() {
    double progress = _totalSeconds > 0 ? _secondsRemaining / _totalSeconds : 0;
    String min = (_secondsRemaining ~/ 60).toString().padLeft(2, '0');
    String sec = (_secondsRemaining % 60).toString().padLeft(2, '0');

    return Column(
      children: [
        Text(_activeSubject.toUpperCase(), 
          style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w900, letterSpacing: 2, fontSize: 12)),
        const SizedBox(height: 20),
        Stack(
          alignment: Alignment.center,
          children: [
            SizedBox(
              width: 160,
              height: 160,
              child: CircularProgressIndicator(
                value: progress,
                strokeWidth: 8,
                strokeCap: StrokeCap.round,
                backgroundColor: Colors.white.withOpacity(0.1),
                valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            ),
            Text("$min:$sec", 
              style: const TextStyle(fontSize: 42, fontWeight: FontWeight.w200, color: Colors.white, fontFamily: 'Courier')),
          ],
        ),
        const SizedBox(height: 25),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              onPressed: _stopAndReset,
              icon: const Icon(Icons.refresh_rounded, color: Colors.white70),
            ),
            const SizedBox(width: 20),
            GestureDetector(
              onTap: _pauseResumeTimer,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(_isTimerRunning ? "PAUSE" : "RESUME", 
                  style: const TextStyle(color: Color(0xFF6366F1), fontWeight: FontWeight.w900)),
              ),
            ),
          ],
        )
      ],
    );
  }

  Widget _buildDailyList() {
    final isDark = widget.isDarkMode;
    if (StudyPlanner.sessions.isEmpty) {
      return Center(child: Text("No sessions planned", style: TextStyle(color: Colors.grey.shade400)));
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 100),
      itemCount: StudyPlanner.sessions.length,
      itemBuilder: (context, index) {
        final session = StudyPlanner.sessions[index];
        bool isDone = session.status == SessionStatus.completed;

        return AnimatedOpacity(
          duration: const Duration(milliseconds: 300),
          opacity: isDone ? 0.6 : 1.0,
          child: Container(
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: isDark ? Colors.white.withOpacity(0.05) : Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: isDark ? Border.all(color: Colors.white10) : null,
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.1 : 0.03), blurRadius: 10, offset: const Offset(0, 4))],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: IntrinsicHeight(
                child: Row(
                  children: [
                    Container(width: 6, color: isDone ? Colors.grey : session.color),
                    Expanded(
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                        leading: GestureDetector(
                          onTap: () {
                            setState(() => session.status = isDone ? SessionStatus.pending : SessionStatus.completed);
                            _saveData(); 
                            // SYNC: Update dashboard hours
                            _syncHoursToFirestore(session.duration, !isDone); 
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: isDone ? Colors.green : (isDark ? Colors.white30 : Colors.grey.shade300), width: 2),
                            ),
                            child: CircleAvatar(
                              radius: 12,
                              backgroundColor: isDone ? Colors.green : Colors.transparent,
                              child: isDone ? const Icon(Icons.check, size: 16, color: Colors.white) : null,
                            ),
                          ),
                        ),
                        title: Text(session.subject, 
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, 
                          color: isDark ? Colors.white : const Color(0xFF1E293B),
                          decoration: isDone ? TextDecoration.lineThrough : null)),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text("${session.time} • ${session.duration}", 
                            style: TextStyle(color: isDark ? Colors.white54 : Colors.grey.shade500, fontWeight: FontWeight.w600, fontSize: 13)),
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.more_vert_rounded, color: Colors.grey), 
                          onPressed: () => _showActionSheet(session)
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _showActionSheet(StudySession session) {
    final isDark = widget.isDarkMode;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
        child: Container(
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : Colors.white, 
            borderRadius: const BorderRadius.vertical(top: Radius.circular(40))
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40, height: 4, decoration: BoxDecoration(color: isDark ? Colors.white10 : Colors.grey.shade200, borderRadius: BorderRadius.circular(10))),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(child: _buildActionButton(label: "Focus", icon: Icons.timer_rounded, color: const Color(0xFF6366F1), onTap: () { Navigator.pop(context); _showTimerSetDialog(session.subject); })),
                  const SizedBox(width: 12),
                  Expanded(child: _buildActionButton(label: "Edit", icon: Icons.edit_rounded, color: Colors.blueGrey, onTap: () { Navigator.pop(context); _showSessionDialog(session: session); })),
                  const SizedBox(width: 12),
                  Expanded(child: _buildActionButton(label: "Delete", icon: Icons.delete_outline_rounded, color: Colors.redAccent, onTap: () { _deleteSession(session.id); Navigator.pop(context); })),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton({required String label, required IconData icon, required Color color, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(color: color.withOpacity(0.08), borderRadius: BorderRadius.circular(24)),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28), 
            const SizedBox(height: 8), 
            Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 12))
          ]
        ),
      ),
    );
  }

  void _showSessionDialog({StudySession? session}) {
    final isDark = widget.isDarkMode;
    if (session != null) {
      subjectCtrl.text = session.subject;
      timeCtrl.text = session.time;
      durationCtrl.text = session.duration;
      selectedColor = session.color;
    } else {
      _clearInputs();
      timeCtrl.text = DateFormat.jm().format(DateTime.now());
      selectedColor = const Color(0xFF6366F1);
    }
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, top: 20, left: 25, right: 25),
          decoration: BoxDecoration(color: isDark ? const Color(0xFF1E293B) : Colors.white, borderRadius: const BorderRadius.vertical(top: Radius.circular(40))),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: Container(width: 50, height: 5, decoration: BoxDecoration(color: Colors.grey.withOpacity(0.3), borderRadius: BorderRadius.circular(10)))),
                const SizedBox(height: 25),
                Text(session == null ? "Create Mission" : "Edit Mission", style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: isDark ? Colors.white : const Color(0xFF1E293B))),
                const SizedBox(height: 25),
                _buildModernField(controller: subjectCtrl, label: "SUBJECT NAME", icon: Icons.subject_rounded, hint: "e.g. Science", isDark: isDark),
                const SizedBox(height: 20),
                Row(children: [
                  Expanded(child: GestureDetector(onTap: () async {
                    TimeOfDay? picked = await showTimePicker(context: context, initialTime: TimeOfDay.now());
                    if (picked != null) setModalState(() => timeCtrl.text = picked.format(context));
                  }, child: AbsorbPointer(child: _buildModernField(controller: timeCtrl, label: "START TIME", icon: Icons.access_time_filled_rounded, hint: "Select", isDark: isDark)))),
                  const SizedBox(width: 15),
                  Expanded(child: _buildModernField(controller: durationCtrl, label: "DURATION", icon: Icons.hourglass_top_rounded, hint: "e.g. 2h", isDark: isDark)),
                ]),
                const SizedBox(height: 25),
                const Text("CATEGORY COLOR", style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.grey, letterSpacing: 1.2)),
                const SizedBox(height: 12),
                SizedBox(height: 45, child: ListView.separated(scrollDirection: Axis.horizontal, itemCount: 5, separatorBuilder: (_, __) => const SizedBox(width: 15), itemBuilder: (context, index) {
                  final colorVal = [0xFF6366F1, 0xFFF59E0B, 0xFFEC4899, 0xFF10B981, 0xFF8B5CF6][index];
                  bool isSelected = selectedColor.value == colorVal;
                  return GestureDetector(onTap: () => setModalState(() => selectedColor = Color(colorVal)), child: AnimatedContainer(duration: const Duration(milliseconds: 200), width: 45, height: 45, decoration: BoxDecoration(color: Color(colorVal), shape: BoxShape.circle, border: isSelected ? Border.all(color: Colors.black, width: 3) : null), child: isSelected ? const Icon(Icons.check, color: Colors.white, size: 20) : null));
                })),
                const SizedBox(height: 40),
                SizedBox(width: double.infinity, height: 60, child: ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6366F1), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))), onPressed: () => _saveSession(existingSession: session), child: const Text("LAUNCH MISSION", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900)))),
                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildModernField({required TextEditingController controller, required String label, required IconData icon, required String hint, required bool isDark}) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.grey)),
      const SizedBox(height: 8),
      TextField(controller: controller, style: TextStyle(color: isDark ? Colors.white : Colors.black), decoration: InputDecoration(prefixIcon: Icon(icon, color: const Color(0xFF6366F1)), hintText: hint, filled: true, fillColor: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade100, border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none))),
    ]);
  }

  void _saveSession({StudySession? existingSession}) {
    if (subjectCtrl.text.isEmpty) return;
    setState(() {
      if (existingSession != null) {
        existingSession.subject = subjectCtrl.text;
        existingSession.time = timeCtrl.text;
        existingSession.duration = durationCtrl.text;
      } else {
        StudyPlanner.sessions.add(StudySession(id: DateTime.now().toString(), subject: subjectCtrl.text, time: timeCtrl.text, duration: durationCtrl.text, color: selectedColor));
      }
    });
    _saveData();
    Navigator.pop(context);
    _clearInputs();
  }

  void _deleteSession(String id) { setState(() => StudyPlanner.sessions.removeWhere((s) => s.id == id)); _saveData(); }
  void _clearInputs() { subjectCtrl.clear(); timeCtrl.clear(); durationCtrl.clear(); }

  void _showTimerSetDialog(String subject) {
    final isDark = widget.isDarkMode;
    final timerInputCtrl = TextEditingController(text: "25");
    showDialog(context: context, builder: (context) => AlertDialog(backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white, title: Text("Focus Duration", style: TextStyle(color: isDark ? Colors.white : Colors.black)), content: TextField(controller: timerInputCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(suffixText: "min")), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")), ElevatedButton(onPressed: () { int? mins = int.tryParse(timerInputCtrl.text); if (mins != null) { _startTimer(subject, mins); Navigator.pop(context); } }, child: const Text("Start"))]));
  }

  Widget _buildDateSelector() {
    final isDark = widget.isDarkMode;
    return Container(padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10), child: Row(children: [
      Expanded(child: Text(DateFormat('MMMM d, yyyy').format(_selectedDate), style: TextStyle(fontWeight: FontWeight.w900, fontSize: 22, color: isDark ? Colors.white : const Color(0xFF1E293B)))),
      _dateNavButton(Icons.chevron_left, () => setState(() => _selectedDate = _selectedDate.subtract(const Duration(days: 1)))),
      const SizedBox(width: 8),
      _dateNavButton(Icons.chevron_right, () => setState(() => _selectedDate = _selectedDate.add(const Duration(days: 1)))),
    ]));
  }

  Widget _dateNavButton(IconData icon, VoidCallback onTap) {
    final isDark = widget.isDarkMode;
    return InkWell(onTap: onTap, child: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: isDark ? Colors.white.withOpacity(0.05) : Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200)), child: Icon(icon, color: isDark ? Colors.white : Colors.black)));
  }

  Widget _buildCalendarGridView() => const Center(child: Text("Calendar View"));
  Widget _buildCongratsView() => Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [const Icon(Icons.emoji_events_rounded, size: 80, color: Colors.amber), const Text("Mission Accomplished!")]));
}