import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

enum AssignmentStatus { pending, completed }
enum Priority { high, medium, low }

class Assignment {
  final String id;
  final String title;
  final String subject;
  final DateTime dueDate;
  final String description;
  AssignmentStatus status;
  final Priority priority;
  bool isReminderEnabled; // New field

  Assignment({
    required this.id,
    required this.title,
    required this.subject,
    required this.dueDate,
    required this.description,
    required this.status,
    required this.priority,
    this.isReminderEnabled = false,
  });
}

class AssignmentManager extends StatefulWidget {
  const AssignmentManager({super.key});

  @override
  State<AssignmentManager> createState() => _AssignmentManagerState();
}

class _AssignmentManagerState extends State<AssignmentManager> {
  List<Assignment> assignments = [
    Assignment(
      id: '1',
      title: 'Physics Lab Report',
      subject: 'Physics',
      dueDate: DateTime(2026, 1, 28),
      description: 'Complete experiment analysis',
      status: AssignmentStatus.pending,
      priority: Priority.high,
      isReminderEnabled: true,
    ),
  ];

  AssignmentStatus? filter;
  final titleCtrl = TextEditingController();
  final subjectCtrl = TextEditingController();
  final descriptionCtrl = TextEditingController();
  DateTime? selectedDate;
  Priority selectedPriority = Priority.medium;
  bool setReminder = false; // New dialog state

  int daysUntil(DateTime due) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dueDay = DateTime(due.year, due.month, due.day);
    return dueDay.difference(today).inDays;
  }

  List<Assignment> get _sortedAssignments {
    List<Assignment> sorted = List.from(assignments);
    sorted.sort((a, b) {
      int priorityComparison = a.priority.index.compareTo(b.priority.index);
      if (priorityComparison != 0) return priorityComparison;
      return a.dueDate.compareTo(b.dueDate);
    });
    return sorted;
  }

  double get _overallProgress {
    if (assignments.isEmpty) return 0.0;
    final completed = assignments.where((a) => a.status == AssignmentStatus.completed).length;
    return (completed / assignments.length) * 100;
  }

  void addAssignment() {
    if (titleCtrl.text.isEmpty || subjectCtrl.text.isEmpty || selectedDate == null) return;
    setState(() {
      assignments.add(Assignment(
        id: DateTime.now().toString(),
        title: titleCtrl.text,
        subject: subjectCtrl.text,
        dueDate: selectedDate!,
        description: descriptionCtrl.text,
        status: AssignmentStatus.pending,
        priority: selectedPriority,
        isReminderEnabled: setReminder,
      ));
    });
    
    // Simulate Notification Logic
    if (setReminder) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Reminder set for ${titleCtrl.text}"),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.purple[700],
        ),
      );
    }

    Navigator.pop(context);
    titleCtrl.clear();
    subjectCtrl.clear();
    descriptionCtrl.clear();
    selectedDate = null;
    selectedPriority = Priority.medium;
    setReminder = false;
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _sortedAssignments.where((a) {
      if (filter == null) return true;
      return a.status == filter;
    }).toList();

    // Check if any high priority task is due within 1 day for the "Notification Header"
    final hasUrgentTask = assignments.any((a) => 
      a.priority == Priority.high && 
      daysUntil(a.dueDate) <= 1 && 
      a.status == AssignmentStatus.pending
    );

    return Scaffold(
      backgroundColor: Colors.grey[100],
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Colors.purple[800],
        onPressed: () => showDialog(context: context, builder: (_) => _buildAddDialog()),
        label: const Text("New Task", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        icon: const Icon(Icons.add, color: Colors.white),
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildOverallStatsCard(),
            if (hasUrgentTask) _buildUrgentNotificationHeader(),
            _buildFilterToggle(),
            Expanded(
              child: filtered.isEmpty
                  ? const Center(child: Text('All caught up!'))
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      itemCount: filtered.length,
                      itemBuilder: (_, i) => _buildAssignmentCard(filtered[i]),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUrgentNotificationHeader() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red[50]!,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red[200]!),
      ),
      child: Row(
        children: [
          Icon(Icons.notification_important, color: Colors.red[700]),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              "Urgent: You have High Priority tasks due soon!",
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOverallStatsCard() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [Colors.purple[900]!, Colors.purple[600]!]),
        borderRadius: BorderRadius.circular(25),
        boxShadow: [BoxShadow(color: Colors.purple.withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 8))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("TOTAL PROGRESS", style: TextStyle(color: Colors.white70, letterSpacing: 1.2, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text("${_overallProgress.toStringAsFixed(1)}%", 
                style: const TextStyle(color: Colors.white, fontSize: 48, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: _overallProgress / 100,
              backgroundColor: Colors.white24,
              color: Colors.white,
              minHeight: 10,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterToggle() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [null, AssignmentStatus.pending, AssignmentStatus.completed].map((status) {
          bool isSelected = filter == status;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => filter = status),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: isSelected ? Colors.purple[800] : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: isSelected ? Colors.purple[800]! : Colors.grey[300]!),
                ),
                child: Center(
                  child: Text(status == null ? "ALL" : status.name.toUpperCase(),
                      style: TextStyle(color: isSelected ? Colors.white : Colors.black54, fontSize: 11, fontWeight: FontWeight.bold)),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildAssignmentCard(Assignment a) {
    final days = daysUntil(a.dueDate);
    final priorityColor = a.priority == Priority.high ? Colors.red : (a.priority == Priority.medium ? Colors.orange : Colors.blue);
    
    Color countdownColor;
    String countdownText;
    if (days < 0) {
      countdownColor = Colors.red[900]!;
      countdownText = "OVERDUE";
    } else if (days == 0) {
      countdownColor = Colors.red;
      countdownText = "DUE TODAY";
    } else if (days <= 2) {
      countdownColor = Colors.orange[800]!;
      countdownText = "$days DAYS LEFT";
    } else {
      countdownColor = Colors.grey[600]!;
      countdownText = "$days days left";
    }

    return Dismissible(
      key: Key(a.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => setState(() => assignments.removeWhere((x) => x.id == a.id)),
      background: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(15)),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15), side: BorderSide(color: Colors.grey[300]!)),
        margin: const EdgeInsets.symmetric(vertical: 6),
        child: ListTile(
          contentPadding: const EdgeInsets.all(16),
          title: Row(
            children: [
              Expanded(
                child: Text(a.title, 
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, decoration: a.status == AssignmentStatus.completed ? TextDecoration.lineThrough : null)),
              ),
              if (a.isReminderEnabled) Icon(Icons.notifications_active, size: 16, color: Colors.purple[300]),
            ],
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(a.subject, style: const TextStyle(fontSize: 13, color: Colors.black54)),
              const SizedBox(height: 12),
              Row(
                children: [
                  _badge(a.priority.name.toUpperCase(), priorityColor),
                  const SizedBox(width: 12),
                  Icon(Icons.timer_outlined, size: 14, color: countdownColor),
                  const SizedBox(width: 4),
                  Text(countdownText, 
                      style: TextStyle(color: countdownColor, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                ],
              ),
            ],
          ),
          trailing: GestureDetector(
            onTap: () => setState(() => a.status = a.status == AssignmentStatus.pending ? AssignmentStatus.completed : AssignmentStatus.pending),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: 44, width: 44,
              decoration: BoxDecoration(
                color: a.status == AssignmentStatus.completed ? Colors.green : Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: a.status == AssignmentStatus.completed ? Colors.green : Colors.grey[300]!),
              ),
              child: Icon(Icons.check, color: a.status == AssignmentStatus.completed ? Colors.white : Colors.grey[200]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _badge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
      child: Text(text, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }

  Widget _buildAddDialog() {
    return StatefulBuilder(
      builder: (context, setDialogState) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
          title: const Text('New Assignment', style: TextStyle(fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Task Title', border: UnderlineInputBorder())),
                TextField(controller: subjectCtrl, decoration: const InputDecoration(labelText: 'Subject', border: UnderlineInputBorder())),
                const SizedBox(height: 24),
                const Text("Set Priority", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
                const SizedBox(height: 8),
                Row(
                  children: Priority.values.map((p) => Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: ChoiceChip(
                        selectedColor: Colors.purple[100],
                        label: Text(p.name, style: TextStyle(fontSize: 11, color: selectedPriority == p ? Colors.purple[900] : Colors.black)),
                        selected: selectedPriority == p,
                        onSelected: (_) {
                          setDialogState(() => selectedPriority = p);
                          setState(() => selectedPriority = p);
                        },
                      ),
                    ),
                  )).toList(),
                ),
                const SizedBox(height: 16),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text("Remind Me", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                  subtitle: const Text("Notify 24h before due date", style: TextStyle(fontSize: 11)),
                  value: setReminder, 
                  activeColor: Colors.purple[800],
                  onChanged: (val) {
                    setDialogState(() => setReminder = val);
                    setState(() => setReminder = val);
                  }
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      side: BorderSide(color: Colors.purple[200]!),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () async {
                      final date = await showDatePicker(
                        context: context, 
                        firstDate: DateTime.now(), 
                        lastDate: DateTime(2030), 
                        initialDate: DateTime.now()
                      );
                      if (date != null) {
                        setDialogState(() => selectedDate = date);
                        setState(() => selectedDate = date);
                      }
                    },
                    icon: const Icon(Icons.calendar_today, size: 18),
                    label: Text(selectedDate == null ? 'Select Due Date' : DateFormat.yMMMd().format(selectedDate!)),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(bottom: 12, right: 8),
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.purple[800], 
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                ),
                onPressed: addAssignment, 
                child: const Text('Save Task', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))
              ),
            ),
          ],
        );
      }
    );
  }
}