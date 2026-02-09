import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:ui';
import 'package:audioplayers/audioplayers.dart';
import 'package:intl/intl.dart';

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
}

class StudyPlanner extends StatefulWidget {
  final bool isDarkMode; // Added for theme support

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

  final List<StudySession> _sessions = [
    StudySession(id: '1', subject: 'Mathematics', time: '09:00 AM', duration: '2h', color: const Color(0xFF6366F1)),
    StudySession(id: '2', subject: 'Physics', time: '01:00 PM', duration: '1.5h', color: const Color(0xFFF59E0B)),
    StudySession(id: '3', subject: 'Computer Science', time: '04:00 PM', duration: '2h', color: const Color(0xFF8B5CF6)),
  ];

  final subjectCtrl = TextEditingController();
  final timeCtrl = TextEditingController();
  final durationCtrl = TextEditingController();
  Color selectedColor = const Color(0xFF6366F1);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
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

  // --- LOGIC (KEEPING YOUR EXISTING TIMER LOGIC) ---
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
    if (_sessions.isEmpty) return 0.0;
    final completed = _sessions.where((s) => s.status == SessionStatus.completed).length;
    return (completed / _sessions.length);
  }

  // --- UI COMPONENTS (THEME UPDATED) ---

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

  Widget _buildDateSelector() {
    final isDark = widget.isDarkMode;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(DateFormat('MMMM d, yyyy').format(_selectedDate), 
              style: TextStyle(
                fontWeight: FontWeight.w900, 
                fontSize: 22, 
                color: isDark ? Colors.white : const Color(0xFF1E293B)
              )),
          ),
          _dateNavButton(Icons.chevron_left, () => setState(() => _selectedDate = _selectedDate.subtract(const Duration(days: 1)))),
          const SizedBox(width: 8),
          _dateNavButton(Icons.chevron_right, () => setState(() => _selectedDate = _selectedDate.add(const Duration(days: 1)))),
        ],
      ),
    );
  }

  Widget _dateNavButton(IconData icon, VoidCallback onTap) {
    final isDark = widget.isDarkMode;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withOpacity(0.05) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade200),
        ),
        child: Icon(icon, size: 20, color: isDark ? Colors.white : const Color(0xFF1E293B)),
      ),
    );
  }

  Widget _buildDailyList() {
    final isDark = widget.isDarkMode;
    if (_sessions.isEmpty) {
      return Center(child: Text("No sessions planned", style: TextStyle(color: Colors.grey.shade400)));
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 100),
      itemCount: _sessions.length,
      itemBuilder: (context, index) {
        final session = _sessions[index];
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
                          onTap: () => setState(() => session.status = isDone ? SessionStatus.pending : SessionStatus.completed),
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

  void _showTimerSetDialog(String subject) {
    final isDark = widget.isDarkMode;
    final timerInputCtrl = TextEditingController(text: "25");
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
        title: Text("Focus Duration: $subject", style: TextStyle(color: isDark ? Colors.white : Colors.black)),
        content: TextField(
          controller: timerInputCtrl,
          autofocus: true,
          style: TextStyle(color: isDark ? Colors.white : Colors.black),
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            suffixText: "min", 
            filled: true,
            fillColor: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade100,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none)
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6366F1), shape: const StadiumBorder()),
            onPressed: () {
              int? mins = int.tryParse(timerInputCtrl.text);
              if (mins != null && mins > 0) {
                _startTimer(subject, mins);
                Navigator.pop(context);
              }
            },
            child: const Text("Start Focus", style: TextStyle(color: Colors.white)),
          )
        ],
      ),
    );
  }

  void _saveSession({StudySession? existingSession}) {
    if (subjectCtrl.text.isEmpty) return;
    setState(() {
      if (existingSession != null) {
        existingSession.subject = subjectCtrl.text;
        existingSession.time = timeCtrl.text;
        existingSession.duration = durationCtrl.text;
      } else {
        _sessions.add(StudySession(
          id: DateTime.now().toString(),
          subject: subjectCtrl.text,
          time: timeCtrl.text.isEmpty ? "Flexible" : timeCtrl.text,
          duration: durationCtrl.text.isEmpty ? "1h" : durationCtrl.text,
          color: selectedColor,
        ));
      }
    });
    Navigator.pop(context);
    _clearInputs();
  }

  void _deleteSession(String id) {
    setState(() => _sessions.removeWhere((s) => s.id == id));
  }

  void _clearInputs() {
    subjectCtrl.clear();
    timeCtrl.clear();
    durationCtrl.clear();
  }

  Widget _buildCalendarGridView() {
    final isDark = widget.isDarkMode;
    return GridView.builder(
      padding: const EdgeInsets.all(20),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7, mainAxisSpacing: 12, crossAxisSpacing: 12),
      itemCount: 31,
      itemBuilder: (context, index) {
        int day = index + 1;
        bool isToday = day == DateTime.now().day;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          decoration: BoxDecoration(
            color: isToday ? const Color(0xFF6366F1) : (isDark ? Colors.white.withOpacity(0.05) : Colors.white),
            borderRadius: BorderRadius.circular(12),
            boxShadow: isToday ? [BoxShadow(color: const Color(0xFF6366F1).withOpacity(0.3), blurRadius: 8)] : null,
            border: Border.all(color: isToday ? Colors.transparent : (isDark ? Colors.white10 : Colors.grey.shade200)),
          ),
          child: Center(
            child: Text("$day", 
              style: TextStyle(
                fontWeight: isToday ? FontWeight.w900 : FontWeight.normal,
                color: isToday ? Colors.white : (isDark ? Colors.white70 : const Color(0xFF1E293B)))),
          ),
        );
      },
    );
  }

  Widget _buildCongratsView() {
    final isDark = widget.isDarkMode;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: Colors.amber.withOpacity(0.1), shape: BoxShape.circle),
            child: const Icon(Icons.emoji_events_rounded, size: 80, color: Colors.amber),
          ),
          const SizedBox(height: 24),
          Text("Mission Accomplished!", 
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: isDark ? Colors.white : const Color(0xFF1E293B))),
          const SizedBox(height: 8),
          Text("You've cleared your schedule for today.", style: TextStyle(color: isDark ? Colors.white54 : Colors.grey.shade600)),
        ],
      ),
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
    }
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        title: Text(session == null ? 'New Mission' : 'Update Mission', 
          style: TextStyle(fontWeight: FontWeight.w900, color: isDark ? Colors.white : Colors.black)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildDialogField(subjectCtrl, "Subject Name", Icons.book_rounded),
            const SizedBox(height: 12),
            _buildDialogField(timeCtrl, "Start Time (e.g. 10:00 AM)", Icons.access_time_filled_rounded),
            const SizedBox(height: 12),
            _buildDialogField(durationCtrl, "Duration (e.g. 1h)", Icons.hourglass_full_rounded),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Maybe later")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: isDark ? const Color(0xFF6366F1) : const Color(0xFF1E293B), shape: const StadiumBorder()),
            onPressed: () => _saveSession(existingSession: session), 
            child: const Text("Save Task", style: TextStyle(color: Colors.white))),
        ],
      ),
    );
  }

  Widget _buildDialogField(TextEditingController ctrl, String hint, IconData icon) {
    final isDark = widget.isDarkMode;
    return TextField(
      controller: ctrl, 
      style: TextStyle(color: isDark ? Colors.white : Colors.black),
      decoration: InputDecoration(
        prefixIcon: Icon(icon, size: 18, color: isDark ? Colors.white70 : Colors.black54),
        hintText: hint,
        hintStyle: TextStyle(color: isDark ? Colors.white30 : Colors.black38),
        filled: true,
        fillColor: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade100,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none)
      ),
    );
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
                  _overallProgress == 1.0 && _sessions.isNotEmpty ? _buildCongratsView() : _buildDailyList(),
                  _buildCalendarGridView(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}