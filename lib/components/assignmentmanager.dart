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
  bool isReminderEnabled;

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
  final bool isDarkMode; // Added for theme support

  const AssignmentManager({super.key, required this.isDarkMode});

  @override
  State<AssignmentManager> createState() => _AssignmentManagerState();
}

class _AssignmentManagerState extends State<AssignmentManager> {
  final _formKey = GlobalKey<FormState>();

  List<Assignment> assignments = [
    Assignment(
      id: '1',
      title: 'Physics Lab Report',
      subject: 'Physics',
      dueDate: DateTime.now().add(const Duration(days: 1)),
      description: 'Complete experiment analysis',
      status: AssignmentStatus.pending,
      priority: Priority.high,
      isReminderEnabled: true,
    ),
    Assignment(
      id: '2',
      title: 'Calculus Quiz',
      subject: 'Math',
      dueDate: DateTime.now().add(const Duration(days: 4)),
      description: 'Review integrals',
      status: AssignmentStatus.pending,
      priority: Priority.medium,
    ),
  ];

  AssignmentStatus? filter;
  final titleCtrl = TextEditingController();
  final subjectCtrl = TextEditingController();
  final descriptionCtrl = TextEditingController();
  DateTime? selectedDate;
  Priority selectedPriority = Priority.medium;
  bool setReminder = false;
  bool _showDateError = false; 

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

  List<Assignment> get _sortedAssignments {
    List<Assignment> sorted = List.from(assignments);
    sorted.sort((a, b) {
      if (a.status != b.status) return a.status.index.compareTo(b.status.index);
      int priorityComparison = a.priority.index.compareTo(b.priority.index);
      if (priorityComparison != 0) return priorityComparison;
      return a.dueDate.compareTo(b.dueDate);
    });
    return sorted;
  }

  double get _overallProgress {
    if (assignments.isEmpty) return 0.0;
    final completed = assignments.where((a) => a.status == AssignmentStatus.completed).length;
    return (completed / assignments.length);
  }

  void addAssignment() {
    bool isFormValid = _formKey.currentState!.validate();
    if (selectedDate == null) {
      setState(() => _showDateError = true);
    }

    if (!isFormValid || selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text("⚠️ Please complete all required fields!"),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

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
    
    Navigator.pop(context);
    _clearInputs();
  }

  void _clearInputs() {
    titleCtrl.clear();
    subjectCtrl.clear();
    descriptionCtrl.clear();
    selectedDate = null;
    selectedPriority = Priority.medium;
    setReminder = false;
    _showDateError = false;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDarkMode;
    final filtered = _sortedAssignments.where((a) {
      if (filter == null) return true;
      return a.status == filter;
    }).toList();

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: isDark ? const Color(0xFF6366F1) : const Color(0xFF1E293B),
        elevation: 4,
        onPressed: () => showModalBottomSheet(
          context: context, 
          isScrollControlled: true,
          backgroundColor: Colors.transparent, // Required for custom rounded sheet
          builder: (_) => _buildAddSheet()
        ),
        label: const Text("Add Task", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        icon: const Icon(Icons.add_rounded, color: Colors.white),
      ),
      body: CustomScrollView(
        slivers: [
          _buildSliverHeader(),
          SliverToBoxAdapter(child: _buildFilterToggle()),
          filtered.isEmpty 
          ? SliverFillRemaining(child: _buildEmptyState())
          : SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (_, i) => _buildAssignmentCard(filtered[i]),
                  childCount: filtered.length,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSliverHeader() {
    final isDark = widget.isDarkMode;
    return SliverAppBar(
      expandedHeight: 220,
      backgroundColor: Colors.transparent,
      elevation: 0,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark 
                ? [const Color(0xFF312E81), const Color(0xFF4338CA)] // Deeper indigo for Dark Mode
                : [const Color(0xFF4F46E5), const Color(0xFF7C3AED)],
            ),
            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(40)),
          ),
          child: Stack(
            children: [
              Positioned(
                top: -50, right: -50,
                child: CircleAvatar(radius: 100, backgroundColor: Colors.white.withOpacity(0.05)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(25, 60, 25, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("My Assignments", 
                      style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
                    const SizedBox(height: 25),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("${(_overallProgress * 100).toInt()}% Done", 
                              style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
                            Text("${assignments.length} Total Tasks", 
                              style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 14)),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(20)),
                          child: Icon(_overallProgress == 1.0 ? Icons.celebration_rounded : Icons.rocket_launch_rounded, color: Colors.white, size: 30),
                        )
                      ],
                    ),
                    const Spacer(),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: _overallProgress,
                        backgroundColor: Colors.white10,
                        color: Colors.white,
                        minHeight: 8,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    final isDark = widget.isDarkMode;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.auto_awesome_rounded, size: 80, color: isDark ? Colors.white10 : Colors.purple.withOpacity(0.1)),
          const SizedBox(height: 16),
          Text("Zero tasks left!", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: isDark ? Colors.white54 : Colors.blueGrey)),
          Text("Enjoy your free time.", style: TextStyle(color: isDark ? Colors.white24 : Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildFilterToggle() {
    final isDark = widget.isDarkMode;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [null, AssignmentStatus.pending, AssignmentStatus.completed].map((status) {
            bool isSelected = filter == status;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                showCheckmark: false,
                label: Text(status == null ? "All Tasks" : status.name.toUpperCase()),
                selected: isSelected,
                onSelected: (_) => setState(() => filter = status),
                selectedColor: isDark ? const Color(0xFF6366F1) : const Color(0xFF4F46E5),
                labelStyle: TextStyle(
                  color: isSelected ? Colors.white : (isDark ? Colors.white54 : Colors.black54),
                  fontWeight: FontWeight.bold,
                  fontSize: 12
                ),
                backgroundColor: isDark ? Colors.white.withOpacity(0.05) : Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                side: BorderSide(color: isSelected ? Colors.transparent : (isDark ? Colors.white10 : Colors.grey[200]!)),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildAssignmentCard(Assignment a) {
    final isDark = widget.isDarkMode;
    final days = daysUntil(a.dueDate);
    final isOverdue = days < 0 && a.status == AssignmentStatus.pending;
    final isCompleted = a.status == AssignmentStatus.completed;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isCompleted 
          ? (isDark ? Colors.white.withOpacity(0.02) : Colors.grey[50]) 
          : (isDark ? Colors.white.withOpacity(0.05) : Colors.white),
        borderRadius: BorderRadius.circular(24),
        border: isDark ? Border.all(color: Colors.white10) : null,
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.03), blurRadius: 10, offset: const Offset(0, 4))
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Dismissible(
          key: Key(a.id),
          direction: DismissDirection.endToStart,
          onDismissed: (_) => setState(() => assignments.removeWhere((x) => x.id == a.id)),
          background: Container(
            color: Colors.redAccent,
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 25),
            child: const Icon(Icons.delete_sweep_rounded, color: Colors.white, size: 28),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.all(20),
            leading: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isCompleted 
                  ? (isDark ? Colors.white10 : Colors.grey[200]) 
                  : (isDark ? const Color(0xFF6366F1).withOpacity(0.1) : const Color(0xFFEEF2FF)),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(_getSubjectIcon(a.subject), 
                color: isCompleted ? Colors.grey : (isDark ? const Color(0xFF818CF8) : const Color(0xFF4F46E5))),
            ),
            title: Text(a.title, 
              style: TextStyle(
                fontWeight: FontWeight.w800, 
                fontSize: 17, 
                color: isCompleted ? Colors.grey : (isDark ? Colors.white : const Color(0xFF1E293B)),
                decoration: isCompleted ? TextDecoration.lineThrough : null)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text(a.subject, style: TextStyle(fontSize: 13, color: isDark ? Colors.white38 : Colors.blueGrey, fontWeight: FontWeight.w500)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _priorityBadge(a.priority),
                    const SizedBox(width: 8),
                    _dateBadge(days, isOverdue),
                  ],
                ),
              ],
            ),
            trailing: _buildCheckButton(a),
          ),
        ),
      ),
    );
  }

  Widget _buildCheckButton(Assignment a) {
    final isDark = widget.isDarkMode;
    bool isDone = a.status == AssignmentStatus.completed;
    return GestureDetector(
      onTap: () => setState(() => a.status = isDone ? AssignmentStatus.pending : AssignmentStatus.completed),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        height: 32, width: 32,
        decoration: BoxDecoration(
          color: isDone ? const Color(0xFF10B981) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: isDone ? Colors.transparent : (isDark ? Colors.white24 : Colors.grey[300]!), width: 2),
        ),
        child: isDone ? const Icon(Icons.check, color: Colors.white, size: 20) : null,
      ),
    );
  }

  Widget _priorityBadge(Priority p) {
    Color color = p == Priority.high ? Colors.red : (p == Priority.medium ? Colors.orange : Colors.blue);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
      child: Text(p.name.toUpperCase(), style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 0.5)),
    );
  }

  Widget _dateBadge(int days, bool isOverdue) {
    final isDark = widget.isDarkMode;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isOverdue ? Colors.red : (isDark ? Colors.white10 : Colors.grey[100]),
        borderRadius: BorderRadius.circular(8)
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.calendar_month_rounded, size: 12, color: isOverdue ? Colors.white : (isDark ? Colors.white38 : Colors.black54)),
          const SizedBox(width: 4),
          Text(isOverdue ? "OVERDUE" : (days == 0 ? "TODAY" : "$days DAYS"),
            style: TextStyle(color: isOverdue ? Colors.white : (isDark ? Colors.white38 : Colors.black54), fontSize: 10, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildAddSheet() {
    final isDark = widget.isDarkMode;
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
      ),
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
                Text("Create Task", style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: isDark ? Colors.white : const Color(0xFF1E293B))),
                const SizedBox(height: 20),
                
                _buildSheetTextField(titleCtrl, "Assignment Title", Icons.edit_note_rounded, isDark),
                const SizedBox(height: 12),
                _buildSheetTextField(subjectCtrl, "Subject (e.g. Physics)", Icons.book_outlined, isDark),
                const SizedBox(height: 20),

                Text("Priority", style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white38 : Colors.blueGrey)),
                Row(
                  children: Priority.values.map((p) => Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        selected: selectedPriority == p,
                        label: Center(child: Text(p.name)),
                        onSelected: (_) => setSheetState(() => selectedPriority = p),
                        selectedColor: const Color(0xFF6366F1),
                        labelStyle: TextStyle(color: selectedPriority == p ? Colors.white : (isDark ? Colors.white38 : Colors.black)),
                        backgroundColor: isDark ? Colors.white.withOpacity(0.05) : Colors.grey[100],
                        side: BorderSide.none,
                      ),
                    ),
                  )).toList(),
                ),
                const SizedBox(height: 20),

                ListTile(
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context, 
                      firstDate: DateTime.now(), 
                      lastDate: DateTime(2030), 
                      initialDate: DateTime.now(),
                      builder: (context, child) {
                        return Theme(
                          data: isDark ? ThemeData.dark().copyWith(
                            colorScheme: const ColorScheme.dark(primary: Color(0xFF6366F1), onPrimary: Colors.white, surface: Color(0xFF1E293B)),
                            dialogBackgroundColor: const Color(0xFF1E293B),
                          ) : ThemeData.light(),
                          child: child!,
                        );
                      }
                    );
                    if (date != null) {
                      setSheetState(() {
                        selectedDate = date;
                        _showDateError = false;
                      });
                    }
                  },
                  tileColor: isDark ? Colors.white.withOpacity(0.05) : Colors.grey[100],
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                    side: BorderSide(color: (selectedDate == null && _showDateError) ? Colors.red : Colors.transparent),
                  ),
                  leading: Icon(Icons.calendar_today_rounded, color: (selectedDate == null && _showDateError) ? Colors.red : (isDark ? Colors.white38 : Colors.black54)),
                  title: Text(
                    selectedDate == null ? "Set Due Date" : DateFormat.yMMMd().format(selectedDate!), 
                    style: TextStyle(
                      fontWeight: FontWeight.bold, 
                      color: selectedDate == null ? ( _showDateError ? Colors.red : Colors.grey) : (isDark ? Colors.white : Colors.black)
                    )
                  ),
                ),
                if (selectedDate == null && _showDateError)
                  const Padding(
                    padding: EdgeInsets.only(left: 16, top: 4),
                    child: Text("Please select a due date.", style: TextStyle(color: Colors.red, fontSize: 12)),
                  ),

                const SizedBox(height: 30),
                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF6366F1),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    ),
                    onPressed: () => setSheetState(() => addAssignment()),
                    child: const Text("Save Assignment", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white)),
                  ),
                ),
                const SizedBox(height: 40),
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
      validator: (val) => val == null || val.isEmpty ? "Field required" : null,
      style: TextStyle(color: isDark ? Colors.white : Colors.black, fontWeight: FontWeight.bold),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: isDark ? Colors.white24 : Colors.grey),
        filled: true,
        fillColor: isDark ? Colors.white.withOpacity(0.05) : Colors.grey[100],
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
        prefixIcon: Icon(icon, color: isDark ? Colors.white38 : Colors.black54),
      ),
    );
  }
}