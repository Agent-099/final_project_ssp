import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class Dashboard extends StatelessWidget {
  final String nickname;
  final int studyHours;
  final double attendanceRate;
  final int pendingTasks;

  const Dashboard({
    super.key,
    required this.nickname,
    required this.studyHours,
    required this.attendanceRate,
    required this.pendingTasks,
  });

  String _getGreeting() {
    var hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  @override
  Widget build(BuildContext context) {
    final String currentDate = DateFormat('EEEE, MMM d').format(DateTime.now());

    return Scaffold(
      // Dynamic Background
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
                  _PremiumHeader(
                    nickname: nickname,
                    greeting: _getGreeting(),
                    currentDate: currentDate,
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      children: [
                        _EnhancedBentoGrid(
                          studyHours: studyHours,
                          attendanceRate: attendanceRate,
                          pendingTasks: pendingTasks,
                        ),
                        const SizedBox(height: 32),
                        _buildSectionHeader(context, "Quick Actions"),
                        const SizedBox(height: 16),
                        _buildQuickActionRow(context),
                        const SizedBox(height: 32),
                        _buildSectionHeader(context, "Today's Schedule"),
                        const SizedBox(height: 16),
                        const _GlassScheduleCard(
                          time: '09:00 AM',
                          subject: 'Advanced Mathematics',
                          topic: 'Vector Calculus',
                          color: Color(0xFF6366F1),
                          icon: Icons.functions_rounded,
                        ),
                        const _GlassScheduleCard(
                          time: '01:30 PM',
                          subject: 'Quantum Physics',
                          topic: 'Wave-Particle Duality',
                          color: Color(0xFFEC4899),
                          icon: Icons.waves_rounded,
                        ),
                        const SizedBox(height: 32),
                        _buildSectionHeader(context, "Performance Tracker"),
                        const SizedBox(height: 16),
                        _DarkProgressCard(studyHours: studyHours, attendanceRate: attendanceRate),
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
  }

  Widget _buildBackgroundDecor() {
    return Stack(
      children: [
        Positioned(
          top: -50,
          left: -50,
          child: CircleAvatar(radius: 120, backgroundColor: const Color(0xFF6366F1).withOpacity(0.1)),
        ),
        Positioned(
          top: 200,
          right: -80,
          child: CircleAvatar(radius: 150, backgroundColor: const Color(0xFFEC4899).withOpacity(0.05)),
        ),
      ],
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: [
        Container(
          width: 4,
          height: 24,
          decoration: BoxDecoration(
            color: const Color(0xFF6366F1),
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          title,
          style: TextStyle(
            fontSize: 20, 
            fontWeight: FontWeight.w900, 
            color: isDark ? Colors.white : const Color(0xFF1E293B)
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActionRow(BuildContext context) {
    return const Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _QuickActionIcon(icon: Icons.add_rounded, label: "Add Task", color: Color(0xFF6366F1)),
        _QuickActionIcon(icon: Icons.timer_outlined, label: "Focus", color: Color(0xFF10B981)),
        _QuickActionIcon(icon: Icons.book_rounded, label: "Library", color: Color(0xFFF59E0B)),
        _QuickActionIcon(icon: Icons.people_rounded, label: "Group", color: Color(0xFF8B5CF6)),
      ],
    );
  }
}

class _PremiumHeader extends StatelessWidget {
  const _PremiumHeader({required this.nickname, required this.greeting, required this.currentDate});
  final String nickname, greeting, currentDate;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(currentDate, style: const TextStyle(color: Color(0xFF94A3B8), fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 4),
                  Text(
                    "$greeting, $nickname!", 
                    style: TextStyle(
                      fontSize: 28, 
                      fontWeight: FontWeight.w900, 
                      color: isDark ? Colors.white : const Color(0xFF0F172A)
                    )
                  ),
                ],
              ),
              const _NotificationBadge(),
            ],
          ),
          const SizedBox(height: 20),
          const _SearchBar(),
        ],
      ),
    );
  }
}

class _NotificationBadge extends StatelessWidget {
  const _NotificationBadge();
  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Stack(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: isDark ? Colors.white.withOpacity(0.05) : Colors.white, 
            borderRadius: BorderRadius.circular(14), 
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)]
          ),
          child: Icon(Icons.notifications_outlined, color: isDark ? Colors.white70 : const Color(0xFF64748B)),
        ),
        Positioned(
          right: 10, 
          top: 10, 
          child: Container(
            height: 8, 
            width: 8, 
            decoration: const BoxDecoration(color: Colors.redAccent, shape: BoxShape.circle)
          )
        ),
      ],
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar();
  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.05) : Colors.white, 
        borderRadius: BorderRadius.circular(20), 
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 20, offset: const Offset(0, 10))]
      ),
      child: TextField(
        style: TextStyle(color: isDark ? Colors.white : Colors.black87),
        decoration: const InputDecoration(
          icon: Icon(Icons.search, color: Color(0xFF94A3B8)), 
          hintText: "Search your courses...", 
          border: InputBorder.none, 
          hintStyle: TextStyle(color: Color(0xFF94A3B8))
        ),
      ),
    );
  }
}

class _EnhancedBentoGrid extends StatelessWidget {
  const _EnhancedBentoGrid({required this.studyHours, required this.attendanceRate, required this.pendingTasks});
  final int studyHours, pendingTasks;
  final double attendanceRate;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 220,
      child: Row(
        children: [
          Expanded(
            flex: 1,
            child: _MainBentoCard(
              title: "Focus\nHours",
              value: "$studyHours",
              subtitle: "Top 5% this week",
              icon: Icons.local_fire_department_rounded,
              color: const Color(0xFF6366F1),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            flex: 1,
            child: Column(
              children: [
                _SmallBentoCard(label: "Attendance", value: "${attendanceRate.toInt()}%", icon: Icons.radar_rounded, color: const Color(0xFF10B981)),
                const SizedBox(height: 16),
                _SmallBentoCard(label: "Pending", value: "$pendingTasks", icon: Icons.pending_actions_rounded, color: const Color(0xFFF59E0B)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MainBentoCard extends StatelessWidget {
  const _MainBentoCard({required this.title, required this.value, required this.subtitle, required this.icon, required this.color});
  final String title, value, subtitle;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [BoxShadow(color: color.withOpacity(0.3), blurRadius: 25, offset: const Offset(0, 12))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.white, size: 32),
          const Spacer(),
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 48, fontWeight: FontWeight.w900)),
          Text(title, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold, height: 1.1)),
          const SizedBox(height: 8),
          Text(subtitle, style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 12)),
        ],
      ),
    );
  }
}

class _SmallBentoCard extends StatelessWidget {
  const _SmallBentoCard({required this.label, required this.value, required this.icon, required this.color});
  final String label, value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withOpacity(0.05) : Colors.white, 
          borderRadius: BorderRadius.circular(28), 
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10)]
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8), 
              decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle), 
              child: Icon(icon, color: color, size: 20)
            ),
            const SizedBox(width: 16),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: isDark ? Colors.white : const Color(0xFF1E293B))),
                Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8), fontWeight: FontWeight.w600)),
              ],
            )
          ],
        ),
      ),
    );
  }
}

class _GlassScheduleCard extends StatelessWidget {
  const _GlassScheduleCard({required this.time, required this.subject, required this.topic, required this.color, required this.icon});
  final String time, subject, topic;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      height: 100,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: isDark ? Colors.white.withOpacity(0.05) : Colors.white.withOpacity(0.7),
              border: Border.all(color: isDark ? Colors.white12 : Colors.white.withOpacity(0.3)),
              borderRadius: BorderRadius.circular(30),
            ),
            child: Row(
              children: [
                Container(
                  width: 50, height: 50, 
                  decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(18)), 
                  child: Icon(icon, color: Colors.white)
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text(subject, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: isDark ? Colors.white : const Color(0xFF1E293B))),
                    Text(topic, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13)),
                  ]),
                ),
                Text(time, style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF6366F1))),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DarkProgressCard extends StatelessWidget {
  const _DarkProgressCard({required this.studyHours, required this.attendanceRate});
  final int studyHours;
  final double attendanceRate;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? Colors.black.withOpacity(0.3) : const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(35),
        border: isDark ? Border.all(color: Colors.white10) : null,
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 10))],
      ),
      child: Column(
        children: [
          _ModernBar(label: "Weekly Study Goal", current: studyHours, total: 40, color: const Color(0xFF818CF8)),
          const SizedBox(height: 20),
          _ModernBar(label: "Attendance Rate", current: attendanceRate.toInt(), total: 100, color: const Color(0xFF2DD4BF)),
        ],
      ),
    );
  }
}

class _ModernBar extends StatelessWidget {
  const _ModernBar({required this.label, required this.current, required this.total, required this.color});
  final String label;
  final int current, total;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold)),
          Text("$current/$total", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ]),
        const SizedBox(height: 10),
        Stack(
          children: [
            Container(height: 10, decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(20))),
            FractionallySizedBox(
              widthFactor: (current / total).clamp(0, 1),
              child: Container(
                height: 10,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [BoxShadow(color: color.withOpacity(0.5), blurRadius: 10)],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _QuickActionIcon extends StatelessWidget {
  const _QuickActionIcon({required this.icon, required this.label, required this.color});
  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? Colors.white.withOpacity(0.05) : Colors.white, 
            borderRadius: BorderRadius.circular(20), 
            border: Border.all(color: isDark ? Colors.white12 : const Color(0xFFF1F5F9))
          ),
          child: Icon(icon, color: color),
        ),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF94A3B8))),
      ],
    );
  }
}