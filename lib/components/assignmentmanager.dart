import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

enum AssignmentStatus { pending, completed }
enum Priority { high, medium, low }

class AssignmentManager extends StatefulWidget {
  final bool isDarkMode;
  const AssignmentManager({super.key, required this.isDarkMode});

  @override
  State<AssignmentManager> createState() => _AssignmentManagerState();
}

class _AssignmentManagerState extends State<AssignmentManager> {
  final _formKey = GlobalKey<FormState>();
  final String uid = FirebaseAuth.instance.currentUser?.uid ?? '';

  AssignmentStatus? filter;
  final titleCtrl = TextEditingController();
  final subjectCtrl = TextEditingController();
  final descriptionCtrl = TextEditingController();
  DateTime? selectedDate;
  Priority selectedPriority = Priority.medium;
  bool setReminder = false;
  String? editingDocId;

  // --- Logic Functions ---

  void _saveAssignmentToFirestore() {
    if (!_formKey.currentState!.validate() || selectedDate == null) return;

    final taskData = {
      'title': titleCtrl.text,
      'subject': subjectCtrl.text,
      'dueDate': Timestamp.fromDate(selectedDate!),
      'description': descriptionCtrl.text,
      'priority': selectedPriority.name,
      'isReminderEnabled': setReminder,
    };

    if (editingDocId == null) {
      FirebaseFirestore.instance.collection('users').doc(uid).collection('tasks').add({
        ...taskData,
        'status': 'pending',
        'isCompleted': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } else {
      FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('tasks')
          .doc(editingDocId)
          .update(taskData);
    }

    Navigator.pop(context);
    _clearInputs();
  }

  void _openEditSheet(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    setState(() {
      editingDocId = doc.id;
      titleCtrl.text = data['title'] ?? '';
      subjectCtrl.text = data['subject'] ?? '';
      descriptionCtrl.text = data['description'] ?? '';
      selectedDate = (data['dueDate'] as Timestamp).toDate();
      selectedPriority = Priority.values.firstWhere(
        (e) => e.name == (data['priority'] ?? 'medium'),
        orElse: () => Priority.medium,
      );
      setReminder = data['isReminderEnabled'] ?? false;
    });
    
    showModalBottomSheet(
      context: context, 
      isScrollControlled: true, 
      backgroundColor: Colors.transparent, 
      builder: (_) => _buildTaskSheet()
    ).then((_) => _clearInputs());
  }

  void _toggleStatus(String docId, bool currentStatus) {
    bool newStatus = !currentStatus;
    FirebaseFirestore.instance.collection('users').doc(uid).collection('tasks').doc(docId).update({
      'isCompleted': newStatus,
      'status': newStatus ? 'completed' : 'pending',
    });
  }

  void _deleteAssignment(String docId) {
    FirebaseFirestore.instance.collection('users').doc(uid).collection('tasks').doc(docId).delete();
  }

  int daysUntil(DateTime due) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dueDay = DateTime(due.year, due.month, due.day);
    return dueDay.difference(today).inDays;
  }

  IconData _getSubjectIcon(String subject) {
    String s = subject.toLowerCase();
    if (s.contains('math')) return Icons.calculate_rounded;
    if (s.contains('physics')) return Icons.science_rounded;
    if (s.contains('chem')) return Icons.biotech_rounded;
    if (s.contains('code') || s.contains('cs')) return Icons.terminal_rounded;
    if (s.contains('art')) return Icons.palette_rounded;
    if (s.contains('music')) return Icons.music_note_rounded;
    return Icons.menu_book_rounded;
  }

  void _clearInputs() {
    setState(() {
      editingDocId = null;
      titleCtrl.clear();
      subjectCtrl.clear();
      descriptionCtrl.clear();
      selectedDate = null;
      selectedPriority = Priority.medium;
      setReminder = false;
    });
  }

  // --- Build Method ---

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDarkMode;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: isDark ? const Color(0xFF6366F1) : const Color(0xFF1E293B),
        elevation: 4,
        onPressed: () {
          _clearInputs();
          showModalBottomSheet(
            context: context, 
            isScrollControlled: true, 
            backgroundColor: Colors.transparent, 
            builder: (_) => _buildTaskSheet()
          );
        },
        label: const Text("Add Task", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        icon: const Icon(Icons.add_rounded, color: Colors.white),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('users').doc(uid).collection('tasks').orderBy('dueDate').snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final allDocs = snapshot.data!.docs;

          // FIXED FILTER LOGIC: Matches Dashboard exactly
          final filtered = allDocs.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            // Logic: Use isCompleted, fallback to status string check
            bool isDone = data['isCompleted'] ?? (data['status'] == 'completed');
            
            if (filter == null) return true;
            return filter == AssignmentStatus.completed ? isDone : !isDone;
          }).toList();

          // Count completed for the progress bar using the SAME logic
          int completed = allDocs.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return (data['isCompleted'] ?? (data['status'] == 'completed')) == true;
          }).length;
          
          double progress = allDocs.isEmpty ? 0.0 : completed / allDocs.length;

          return CustomScrollView(
            slivers: [
              _buildSliverHeader(progress, allDocs.length),
              SliverToBoxAdapter(child: _buildFilterToggle()),
              filtered.isEmpty 
                ? SliverFillRemaining(child: _buildEmptyState()) 
                : SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 100), 
                    sliver: SliverList(delegate: SliverChildBuilderDelegate((_, i) => _buildAssignmentCard(filtered[i]), childCount: filtered.length))
                  ),
            ],
          );
        },
      ),
    );
  }

  // --- UI Components ---

  Widget _buildSliverHeader(double progress, int total) {
    final isDark = widget.isDarkMode;
    return SliverAppBar(expandedHeight: 220, backgroundColor: Colors.transparent, elevation: 0, flexibleSpace: FlexibleSpaceBar(background: Container(decoration: BoxDecoration(gradient: LinearGradient(colors: isDark ? [const Color(0xFF312E81), const Color(0xFF4338CA)] : [const Color(0xFF4F46E5), const Color(0xFF7C3AED)]), borderRadius: const BorderRadius.vertical(bottom: Radius.circular(40))), child: Stack(children: [Positioned(top: -50, right: -50, child: CircleAvatar(radius: 100, backgroundColor: Colors.white.withOpacity(0.05))), Padding(padding: const EdgeInsets.fromLTRB(25, 60, 25, 20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text("My Assignments", style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)), const SizedBox(height: 25), Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text("${(progress * 100).toInt()}% Done", style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)), Text("$total Total Tasks", style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 14))]), Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(20)), child: Icon(progress == 1.0 ? Icons.celebration_rounded : Icons.rocket_launch_rounded, color: Colors.white, size: 30))]), const Spacer(), ClipRRect(borderRadius: BorderRadius.circular(10), child: LinearProgressIndicator(value: progress, backgroundColor: Colors.white10, color: Colors.white, minHeight: 8))]))]))));
  }

  Widget _buildEmptyState() {
    final isDark = widget.isDarkMode;
    return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.auto_awesome_rounded, size: 80, color: isDark ? Colors.white10 : Colors.purple.withOpacity(0.1)), const SizedBox(height: 16), Text("Zero tasks left!", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: isDark ? Colors.white54 : Colors.blueGrey))]));
  }

  Widget _buildFilterToggle() {
    final isDark = widget.isDarkMode;
    return Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20), child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [null, AssignmentStatus.pending, AssignmentStatus.completed].map((status) { bool isSelected = filter == status; return Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(showCheckmark: false, label: Text(status == null ? "All Tasks" : status.name.toUpperCase()), selected: isSelected, onSelected: (_) => setState(() => filter = status), selectedColor: isDark ? const Color(0xFF6366F1) : const Color(0xFF4F46E5), labelStyle: TextStyle(color: isSelected ? Colors.white : (isDark ? Colors.white54 : Colors.black54), fontWeight: FontWeight.bold, fontSize: 12), backgroundColor: isDark ? Colors.white.withOpacity(0.05) : Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)), side: BorderSide(color: isSelected ? Colors.transparent : (isDark ? Colors.white10 : Colors.grey[200]!)))); }).toList())));
  }

  Widget _buildAssignmentCard(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    // CONSISTENT CHECK
    final bool isDone = data['isCompleted'] ?? (data['status'] == 'completed');
    final DateTime due = (data['dueDate'] as Timestamp).toDate();
    final isDark = widget.isDarkMode;
    final days = daysUntil(due);
    final isOverdue = days < 0 && !isDone;

    return Container(
      margin: const EdgeInsets.only(bottom: 12), 
      decoration: BoxDecoration(color: isDone ? (isDark ? Colors.white10 : Colors.grey[50]) : (isDark ? Colors.white.withOpacity(0.05) : Colors.white), borderRadius: BorderRadius.circular(24), boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.03), blurRadius: 10, offset: const Offset(0, 4))]), 
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24), 
        child: Dismissible(
          key: Key(doc.id), 
          direction: DismissDirection.endToStart, 
          onDismissed: (_) => _deleteAssignment(doc.id), 
          background: Container(color: Colors.redAccent, alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: 25), child: const Icon(Icons.delete_sweep_rounded, color: Colors.white, size: 28)), 
          child: ListTile(
            onTap: () => _openEditSheet(doc),
            contentPadding: const EdgeInsets.all(20), 
            leading: Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: isDone ? Colors.white10 : const Color(0xFFEEF2FF), borderRadius: BorderRadius.circular(16)), child: Icon(_getSubjectIcon(data['subject'] ?? ''), color: isDone ? Colors.grey : const Color(0xFF4F46E5))), 
            title: Text(data['title'] ?? '', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: isDone ? Colors.grey : (isDark ? Colors.white : const Color(0xFF1E293B)), decoration: isDone ? TextDecoration.lineThrough : null)), 
            subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const SizedBox(height: 4), Text(data['subject'] ?? '', style: TextStyle(fontSize: 13, color: isDark ? Colors.white38 : Colors.blueGrey)), const SizedBox(height: 12), Row(children: [_priorityBadge(data['priority'] ?? 'medium'), const SizedBox(width: 8), _dateBadge(days, isOverdue)])]), 
            trailing: _buildCheckButton(doc.id, isDone)
          )
        )
      )
    );
  }

  Widget _buildCheckButton(String id, bool done) {
    return GestureDetector(onTap: () => _toggleStatus(id, done), child: AnimatedContainer(duration: const Duration(milliseconds: 300), height: 32, width: 32, decoration: BoxDecoration(color: done ? const Color(0xFF10B981) : Colors.transparent, borderRadius: BorderRadius.circular(10), border: Border.all(color: done ? Colors.transparent : Colors.grey[300]!, width: 2)), child: done ? const Icon(Icons.check, color: Colors.white, size: 20) : null));
  }

  Widget _priorityBadge(String p) {
    Color color = p == 'high' ? Colors.red : (p == 'medium' ? Colors.orange : Colors.blue);
    return Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)), child: Text(p.toUpperCase(), style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w900)));
  }

  Widget _dateBadge(int days, bool overdue) {
    return Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: overdue ? Colors.red : Colors.grey[100], borderRadius: BorderRadius.circular(8)), child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.calendar_month_rounded, size: 12, color: overdue ? Colors.white : Colors.black54), const SizedBox(width: 4), Text(overdue ? "OVERDUE" : "$days DAYS", style: TextStyle(color: overdue ? Colors.white : Colors.black54, fontSize: 10, fontWeight: FontWeight.bold))]));
  }

  Widget _buildTaskSheet() {
    final isDark = widget.isDarkMode;
    return Container(
      decoration: BoxDecoration(color: isDark ? const Color(0xFF1E293B) : Colors.white, borderRadius: const BorderRadius.vertical(top: Radius.circular(30))), 
      child: StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 25, right: 25, top: 25), 
          child: Form(
            key: _formKey, 
            child: Column(
              mainAxisSize: MainAxisSize.min, 
              crossAxisAlignment: CrossAxisAlignment.start, 
              children: [
                Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: isDark ? Colors.white10 : Colors.grey[300], borderRadius: BorderRadius.circular(10)))), 
                const SizedBox(height: 25), 
                Text(editingDocId == null ? "Create Task" : "Edit Task", style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: isDark ? Colors.white : const Color(0xFF1E293B))), 
                const SizedBox(height: 20), 
                _buildSheetTextField(titleCtrl, "Assignment Title", Icons.edit_note_rounded, isDark), 
                const SizedBox(height: 12), 
                _buildSheetTextField(subjectCtrl, "Subject", Icons.book_outlined, isDark), 
                const SizedBox(height: 20), 
                Row(
                  children: Priority.values.map((p) => Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4), 
                      child: ChoiceChip(
                        selected: selectedPriority == p, 
                        label: Center(child: Text(p.name.toUpperCase())), 
                        onSelected: (_) => setSheetState(() => selectedPriority = p), 
                        selectedColor: const Color(0xFF6366F1), 
                        labelStyle: TextStyle(color: selectedPriority == p ? Colors.white : (isDark ? Colors.white38 : Colors.black)), 
                        backgroundColor: isDark ? Colors.white.withOpacity(0.05) : Colors.grey[100], 
                        side: BorderSide.none
                      )
                    )
                  )).toList()
                ), 
                const SizedBox(height: 20), 
                ListTile(
                  onTap: () async { 
                    final date = await showDatePicker(context: context, firstDate: DateTime.now().subtract(const Duration(days: 365)), lastDate: DateTime(2030), initialDate: selectedDate ?? DateTime.now()); 
                    if (date != null) setSheetState(() => selectedDate = date); 
                  }, 
                  tileColor: isDark ? Colors.white.withOpacity(0.05) : Colors.grey[100], 
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)), 
                  leading: const Icon(Icons.calendar_today_rounded), 
                  title: Text(selectedDate == null ? "Set Due Date" : DateFormat.yMMMd().format(selectedDate!))
                ), 
                const SizedBox(height: 30), 
                SizedBox(
                  width: double.infinity, 
                  height: 55, 
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6366F1), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))), 
                    onPressed: _saveAssignmentToFirestore, 
                    child: Text(editingDocId == null ? "Save Assignment" : "Update Assignment", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white))
                  )
                ), 
                const SizedBox(height: 40)
              ]
            )
          )
        )
      )
    );
  }

  Widget _buildSheetTextField(TextEditingController ctrl, String hint, IconData icon, bool isDark) {
    return TextFormField(controller: ctrl, validator: (val) => val == null || val.isEmpty ? "Required" : null, style: TextStyle(color: isDark ? Colors.white : Colors.black, fontWeight: FontWeight.bold), decoration: InputDecoration(hintText: hint, filled: true, fillColor: isDark ? Colors.white10 : Colors.grey[100], border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none), prefixIcon: Icon(icon)));
  }
}