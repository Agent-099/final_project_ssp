import 'package:flutter/material.dart';
import 'dart:async';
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
  const StudyPlanner({super.key});

  @override
  State<StudyPlanner> createState() => _StudyPlannerState();
}

class _StudyPlannerState extends State<StudyPlanner> with TickerProviderStateMixin {
  late TabController _tabController;
  DateTime _selectedDate = DateTime.now();
  
  // Timer Logic Variables
  Timer? _timer;
  int _secondsRemaining = 0;
  int _totalSeconds = 0;
  bool _isTimerRunning = false;
  String _activeSubject = "";
  final AudioPlayer _audioPlayer = AudioPlayer();

  final List<StudySession> _sessions = [
    StudySession(id: '1', subject: 'Mathematics', time: '09:00 AM', duration: '2h', color: Colors.blue),
    StudySession(id: '2', subject: 'Physics', time: '01:00 PM', duration: '1.5h', color: Colors.orange),
    StudySession(id: '3', subject: 'Computer Science', time: '04:00 PM', duration: '2h', color: Colors.purple),
  ];

  final subjectCtrl = TextEditingController();
  final timeCtrl = TextEditingController();
  final durationCtrl = TextEditingController();
  Color selectedColor = Colors.blue;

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

  // --- GOOGLE TIMER LOGIC ---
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
    // Make sure assets/sounds/alarm.mp3 exists in pubspec.yaml
    await _audioPlayer.play(AssetSource('funny_alarm.mp3'));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Time's up for $_activeSubject!"), 
          backgroundColor: Colors.redAccent,
          action: SnackBarAction(label: "Stop Sound", textColor: Colors.white, onPressed: () => _audioPlayer.stop()),
        ),
      );
    }
  }

  double get _overallProgress {
    if (_sessions.isEmpty) return 0.0;
    final completed = _sessions.where((s) => s.status == SessionStatus.completed).length;
    return (completed / _sessions.length);
  }

  // --- UI COMPONENTS ---

  Widget _buildHeaderStats() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(25),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 15, offset: const Offset(0, 8))],
      ),
      child: _activeSubject.isEmpty ? _buildProgressView() : _buildGoogleTimerUI(),
    );
  }

  Widget _buildProgressView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("DAILY GOALS", style: TextStyle(color: Colors.grey, letterSpacing: 1.2, fontWeight: FontWeight.bold, fontSize: 12)),
        const SizedBox(height: 8),
        Text("${(_overallProgress * 100).toStringAsFixed(0)}%", 
              style: const TextStyle(color: Colors.indigo, fontSize: 42, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: _overallProgress,
            backgroundColor: Colors.indigo.withOpacity(0.1),
            color: Colors.indigo,
            minHeight: 10,
          ),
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
        Text(_activeSubject.toUpperCase(), style: TextStyle(color: Colors.grey[600], fontWeight: FontWeight.bold, letterSpacing: 1.5, fontSize: 12)),
        const SizedBox(height: 15),
        Stack(
          alignment: Alignment.center,
          children: [
            SizedBox(
              width: 140,
              height: 140,
              child: CircularProgressIndicator(
                value: progress,
                strokeWidth: 4,
                backgroundColor: Colors.grey[200],
                valueColor: const AlwaysStoppedAnimation<Color>(Colors.blue),
              ),
            ),
            Text("$min:$sec", style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w300, color: Colors.black87)),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextButton(
              onPressed: _stopAndReset,
              child: const Text("RESET", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(width: 20),
            ElevatedButton(
              onPressed: _pauseResumeTimer,
              style: ElevatedButton.styleFrom(
                backgroundColor: _isTimerRunning ? Colors.white : Colors.blue,
                foregroundColor: _isTimerRunning ? Colors.blue : Colors.white,
                shape: const StadiumBorder(),
                side: const BorderSide(color: Colors.blue),
                elevation: 0,
              ),
              child: Text(_isTimerRunning ? "PAUSE" : "START"),
            ),
          ],
        )
      ],
    );
  }

  // --- CRUD & DIALOGS ---

  void _showTimerSetDialog(String subject) {
    final timerInputCtrl = TextEditingController(text: "25");
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("Set Timer: $subject"),
        content: TextField(
          controller: timerInputCtrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(suffixText: "minutes", hintText: "Enter minutes"),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () {
              int? mins = int.tryParse(timerInputCtrl.text);
              if (mins != null && mins > 0) {
                _startTimer(subject, mins);
                Navigator.pop(context);
              }
            },
            child: const Text("Start"),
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

  // --- LIST & CALENDAR VIEWS ---

  Widget _buildDateSelector() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(onPressed: () => setState(() => _selectedDate = _selectedDate.subtract(const Duration(days: 1))), icon: const Icon(Icons.arrow_back_ios, size: 16)),
          Text(DateFormat('EEEE, MMM d').format(_selectedDate), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          IconButton(onPressed: () => setState(() => _selectedDate = _selectedDate.add(const Duration(days: 1))), icon: const Icon(Icons.arrow_forward_ios, size: 16)),
        ],
      ),
    );
  }

  Widget _buildDailyList() {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: _sessions.length,
      itemBuilder: (context, index) {
        final session = _sessions[index];
        bool isDone = session.status == SessionStatus.completed;

        return Card(
          elevation: 0,
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: Colors.grey[200]!)),
          child: ListTile(
            leading: GestureDetector(
              onTap: () => setState(() => session.status = isDone ? SessionStatus.pending : SessionStatus.completed),
              child: CircleAvatar(
                backgroundColor: isDone ? Colors.green : Colors.grey[100],
                child: isDone ? const Icon(Icons.check, color: Colors.white) : null,
              ),
            ),
            title: Text(session.subject, style: TextStyle(fontWeight: FontWeight.bold, decoration: isDone ? TextDecoration.lineThrough : null)),
            subtitle: Text("${session.time} • ${session.duration}"),
            trailing: IconButton(icon: const Icon(Icons.more_horiz), onPressed: () => _showActionSheet(session)),
          ),
        );
      },
    );
  }

  Widget _buildCalendarGridView() {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 7, mainAxisSpacing: 10, crossAxisSpacing: 10),
      itemCount: 31,
      itemBuilder: (context, index) {
        int day = index + 1;
        bool isToday = day == DateTime.now().day;
        return Container(
          decoration: BoxDecoration(
            color: isToday ? Colors.indigo[100] : Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: isToday ? Colors.indigo : Colors.grey[200]!),
          ),
          child: Center(child: Text("$day", style: TextStyle(fontWeight: isToday ? FontWeight.bold : FontWeight.normal))),
        );
      },
    );
  }

  Widget _buildCongratsView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.emoji_events, size: 100, color: Colors.orange[400]),
          const SizedBox(height: 16),
          const Text("Congratulations!", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.indigo)),
          const Text("All tasks completed for today.", style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }

  void _showActionSheet(StudySession session) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(child: _buildActionButton(label: "Timer", icon: Icons.timer, color: Colors.teal, onTap: () { Navigator.pop(context); _showTimerSetDialog(session.subject); })),
                const SizedBox(width: 8),
                Expanded(child: _buildActionButton(label: "Edit", icon: Icons.edit, color: Colors.blue, onTap: () { Navigator.pop(context); _showSessionDialog(session: session); })),
                const SizedBox(width: 8),
                Expanded(child: _buildActionButton(label: "Delete", icon: Icons.delete, color: Colors.red, onTap: () { _deleteSession(session.id); Navigator.pop(context); })),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton({required String label, required IconData icon, required Color color, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(15)),
        child: Column(children: [Icon(icon, color: color), const SizedBox(height: 4), Text(label, style: TextStyle(color: color, fontWeight: FontWeight.bold))]),
      ),
    );
  }

  void _showSessionDialog({StudySession? session}) {
    if (session != null) {
      subjectCtrl.text = session.subject;
      timeCtrl.text = session.time;
      durationCtrl.text = session.duration;
    }
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(session == null ? 'Add Task' : 'Edit Task'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: subjectCtrl, decoration: const InputDecoration(hintText: "Subject")),
            TextField(controller: timeCtrl, decoration: const InputDecoration(hintText: "Time (e.g. 10:00 AM)")),
            TextField(controller: durationCtrl, decoration: const InputDecoration(hintText: "Duration (e.g. 1h)")),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(onPressed: () => _saveSession(existingSession: session), child: const Text("Save")),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showSessionDialog(),
        backgroundColor: Colors.indigo,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeaderStats(),
            _buildDateSelector(),
            TabBar(
              controller: _tabController,
              labelColor: Colors.indigo,
              unselectedLabelColor: Colors.grey,
              indicatorColor: Colors.indigo,
              tabs: const [Tab(text: 'Daily'), Tab(text: 'Calendar')],
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildDailyList(),
                  _overallProgress == 1.0 && _sessions.isNotEmpty ? _buildCongratsView() : _buildCalendarGridView(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}