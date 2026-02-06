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

  // --- Smart Greeting Logic ---
  String _getGreeting() {
    var hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  String _getMotivation() {
    var hour = DateTime.now().hour;
    if (hour < 12) return "Let's kickstart your goals! ☕";
    if (hour < 17) return "Keep the momentum going! ⚡";
    return "Finish the day strong! 🌙";
  }

  @override
  Widget build(BuildContext context) {
    final String currentDate = DateFormat('EEEE, MMM d').format(DateTime.now());

    return Scaffold(
      backgroundColor: const Color(0xFFFBFDFF),
      body: Stack(
        children: [
          // Background Aesthetic Glows
          Positioned(
            top: -100,
            right: -50,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF6366F1).withOpacity(0.05),
              ),
            ),
          ),
          SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              children: [
                _Header(
                  currentDate: currentDate, 
                  nickname: nickname, 
                  greeting: _getGreeting(),
                  motivation: _getMotivation(),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _BentoStats(
                        studyHours: studyHours,
                        attendanceRate: attendanceRate,
                        pendingTasks: pendingTasks,
                      ),
                      const SizedBox(height: 40),
                      _buildSectionHeader("Today's Focus", "2 active sessions"),
                      const SizedBox(height: 16),
                      const _ModernScheduleCard(
                        time: '09:00 - 11:00',
                        subject: 'Mathematics',
                        topic: 'Calculus - Chapter 5',
                        icon: Icons.functions_rounded,
                        color: Color(0xFF6366F1),
                      ),
                      const _ModernScheduleCard(
                        time: '13:00 - 15:00',
                        subject: 'Physics',
                        topic: 'Lab Experiment',
                        icon: Icons.biotech_rounded,
                        color: Color(0xFF10B981),
                      ),
                      const SizedBox(height: 40),
                      _buildSectionHeader("Weekly Pulse", "Last 7 days"),
                      const SizedBox(height: 16),
                      _WeeklyProgressCard(
                        studyHours: studyHours,
                        attendanceRate: attendanceRate,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, String subtitle) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF0F172A))),
        Text(subtitle, style: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8), fontWeight: FontWeight.w500)),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.currentDate, 
    required this.nickname, 
    required this.greeting, 
    required this.motivation
  });
  final String currentDate, nickname, greeting, motivation;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 70, 24, 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                currentDate.toUpperCase(),
                style: const TextStyle(
                  color: Color(0xFF6366F1),
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                ),
              ),
              const CircleAvatar(
                radius: 20,
                backgroundColor: Color(0xFFE2E8F0),
                child: Icon(Icons.notifications_none_rounded, color: Color(0xFF64748B), size: 20),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            '$greeting, $nickname!',
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w900,
              color: Color(0xFF0F172A),
              letterSpacing: -1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            motivation,
            style: const TextStyle(
              fontSize: 16,
              color: Color(0xFF64748B),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _BentoStats extends StatelessWidget {
  const _BentoStats({required this.studyHours, required this.attendanceRate, required this.pendingTasks});
  final int studyHours, pendingTasks;
  final double attendanceRate;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Large Primary Card
        Expanded(
          flex: 3,
          child: _StatTile(
            label: "Focus Time",
            value: "${studyHours}h",
            icon: Icons.bolt_rounded,
            gradient: const [Color(0xFF6366F1), Color(0xFF8B5CF6)],
          ),
        ),
        const SizedBox(width: 12),
        // Two Stacked Smaller Cards
        Expanded(
          flex: 2,
          child: SizedBox(
            height: 180,
            child: Column(
              children: [
                _MiniStatTile(
                  value: "${attendanceRate.toInt()}%",
                  label: "Attendance",
                  icon: Icons.check_circle_outline_rounded,
                  color: const Color(0xFF10B981),
                ),
                const SizedBox(height: 12),
                _MiniStatTile(
                  value: "$pendingTasks",
                  label: "Pending",
                  icon: Icons.assignment_outlined,
                  color: const Color(0xFFF59E0B),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value, required this.icon, required this.gradient});
  final String label, value;
  final IconData icon;
  final List<Color> gradient;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 180,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: gradient, begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(color: gradient[0].withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 10)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: Colors.white, size: 24),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w900, letterSpacing: -1)),
              Text(label, style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 14, fontWeight: FontWeight.w600)),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniStatTile extends StatelessWidget {
  const _MiniStatTile({required this.value, required this.label, required this.icon, required this.color});
  final String value, label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFF1F5F9)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF0F172A))),
                Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8), fontWeight: FontWeight.bold)),
              ],
            )
          ],
        ),
      ),
    );
  }
}

class _ModernScheduleCard extends StatelessWidget {
  const _ModernScheduleCard({required this.time, required this.subject, required this.topic, required this.icon, required this.color});
  final String time, subject, topic;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFFF1F5F9)),
      ),
      child: Row(
        children: [
          Container(
            height: 50, width: 50,
            decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(16)),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(subject, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Color(0xFF0F172A))),
                Text(topic, style: const TextStyle(color: Color(0xFF64748B), fontSize: 13, fontWeight: FontWeight.w500)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(time.split(' - ')[0], style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF0F172A), fontSize: 15)),
              const Text("Today", style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11, fontWeight: FontWeight.bold)),
            ],
          ),
        ],
      ),
    );
  }
}

class _WeeklyProgressCard extends StatelessWidget {
  const _WeeklyProgressCard({required this.studyHours, required this.attendanceRate});
  final int studyHours;
  final double attendanceRate;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(32),
        boxShadow: [BoxShadow(color: const Color(0xFF0F172A).withOpacity(0.2), blurRadius: 20, offset: const Offset(0, 10))],
      ),
      child: Column(
        children: [
          _ModernProgressRow(label: "Study Goal", current: studyHours, total: 20, color: const Color(0xFF818CF8)),
          const SizedBox(height: 24),
          _ModernProgressRow(label: "Attendance", current: attendanceRate.toInt(), total: 100, color: const Color(0xFF34D399), isPercent: true),
        ],
      ),
    );
  }
}

class _ModernProgressRow extends StatelessWidget {
  const _ModernProgressRow({required this.label, required this.current, required this.total, required this.color, this.isPercent = false});
  final String label;
  final int current, total;
  final Color color;
  final bool isPercent;

  @override
  Widget build(BuildContext context) {
    double progress = (current / total).clamp(0.0, 1.0);
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(color: Colors.white60, fontSize: 14, fontWeight: FontWeight.w600)),
            Text(isPercent ? "$current%" : "$current/$total hrs", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
          ],
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Stack(
            children: [
              Container(height: 8, width: double.infinity, color: Colors.white10),
              AnimatedContainer(
                duration: const Duration(milliseconds: 1200),
                curve: Curves.easeOutCubic,
                height: 8,
                width: MediaQuery.of(context).size.width * 0.65 * progress,
                decoration: BoxDecoration(
                  color: color,
                  boxShadow: [BoxShadow(color: color.withOpacity(0.4), blurRadius: 8)],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}