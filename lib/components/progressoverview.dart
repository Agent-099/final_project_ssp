import 'dart:ui';
import 'dart:math' as math;
import 'package:flutter/material.dart';

class ProgressOverview extends StatelessWidget {
  final int studyHours;
  final double attendanceRate;
  final int completedTasks;
  final int totalTasks;

  const ProgressOverview({
    super.key,
    required this.studyHours,
    required this.attendanceRate,
    required this.completedTasks,
    required this.totalTasks,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFF),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          _buildSliverHeader(),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 20),
                  _buildSectionLabel("PERFORMANCE MAPPING", Icons.radar_rounded),
                  const SizedBox(height: 16),
                  const _PerformanceRadarCard(),
                  const SizedBox(height: 40),
                  _buildSectionLabel("VITAL STATS", Icons.grid_view_rounded),
                  _BentoMetrics(
                    studyHours: studyHours,
                    attendanceRate: attendanceRate,
                    completedTasks: completedTasks,
                    totalTasks: totalTasks,
                  ),
                  const SizedBox(height: 40),
                  _buildSectionLabel("WEEKLY ANALYTICS", Icons.bar_chart_rounded),
                  const SizedBox(height: 16),
                  const _ModernWeeklyChart(),
                  const SizedBox(height: 40),
                  _buildSectionLabel("SUBJECT MASTERY", Icons.auto_awesome_rounded),
                  const SizedBox(height: 16),
                  const _SubjectPerformanceList(),
                  const SizedBox(height: 40),
                  _buildSectionLabel("MISSION CONTROL", Icons.rocket_launch_rounded),
                  const SizedBox(height: 16),
                  _Goals(
                    studyHours: studyHours,
                    attendanceRate: attendanceRate,
                    completedTasks: completedTasks,
                    totalTasks: totalTasks,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSliverHeader() {
    return SliverAppBar(
      expandedHeight: 180,
      backgroundColor: const Color(0xFF6366F1),
      pinned: true,
      flexibleSpace: FlexibleSpaceBar(
        titlePadding: const EdgeInsets.only(left: 20, bottom: 16),
        title: const Text(
          'Growth Pilot',
          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 24, letterSpacing: -1),
        ),
        background: Stack(
          children: [
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF6366F1), Color(0xFF4338CA)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
            ),
            Positioned(
              right: -30, top: -20,
              child: CircleAvatar(radius: 80, backgroundColor: Colors.white.withOpacity(0.05)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionLabel(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 14, color: const Color(0xFF94A3B8)),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w900,
            color: Color(0xFF94A3B8),
            letterSpacing: 1.2,
          ),
        ),
      ],
    );
  }
}

// --- RADAR CHART COMPONENT ---
class _PerformanceRadarCard extends StatelessWidget {
  const _PerformanceRadarCard();

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(seconds: 1),
      builder: (context, value, child) {
        return Container(
          height: 280,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFF1E293B),
            borderRadius: BorderRadius.circular(32),
            boxShadow: [
              BoxShadow(color: const Color(0xFF6366F1).withOpacity(0.2), blurRadius: 30, offset: const Offset(0, 15))
            ],
          ),
          child: CustomPaint(
            size: Size.infinite,
            painter: RadarChartPainter(
              values: [0.8 * value, 0.7 * value, 0.9 * value, 0.6 * value, 0.85 * value],
              labels: ["Logic", "Focus", "Speed", "Attend", "Tasks"],
            ),
          ),
        );
      },
    );
  }
}

class RadarChartPainter extends CustomPainter {
  final List<double> values;
  final List<String> labels;
  RadarChartPainter({required this.values, required this.labels});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2.6;
    final angleStep = (2 * math.pi) / values.length;

    // Draw Background Grid
    final gridPaint = Paint()..color = Colors.white10..style = PaintingStyle.stroke;
    for (var i = 1; i <= 4; i++) {
      canvas.drawCircle(center, radius * (i / 4), gridPaint);
    }

    // Draw Data Path
    final dataPath = Path();
    for (var i = 0; i < values.length; i++) {
      final angle = i * angleStep - math.pi / 2;
      final x = center.dx + math.cos(angle) * radius * values[i];
      final y = center.dy + math.sin(angle) * radius * values[i];
      if (i == 0) dataPath.moveTo(x, y); else dataPath.lineTo(x, y);

      // Draw Labels
      final textPainter = TextPainter(
        text: TextSpan(text: labels[i], style: const TextStyle(color: Colors.white38, fontSize: 10, fontWeight: FontWeight.bold)),
        textDirection: TextDirection.ltr,
      )..layout();
      final lX = center.dx + math.cos(angle) * (radius + 25) - (textPainter.width / 2);
      final lY = center.dy + math.sin(angle) * (radius + 25) - (textPainter.height / 2);
      textPainter.paint(canvas, Offset(lX, lY));
    }
    dataPath.close();
    canvas.drawPath(dataPath, Paint()..color = const Color(0xFF6366F1).withOpacity(0.3)..style = PaintingStyle.fill);
    canvas.drawPath(dataPath, Paint()..color = const Color(0xFF818CF8)..style = PaintingStyle.stroke..strokeWidth = 2);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class _BentoMetrics extends StatelessWidget {
  final int studyHours, completedTasks, totalTasks;
  final double attendanceRate;
  const _BentoMetrics({required this.studyHours, required this.attendanceRate, required this.completedTasks, required this.totalTasks});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: _MetricTile(
                title: "Study",
                value: "${studyHours}h",
                color: const Color(0xFF6366F1),
                icon: Icons.local_fire_department_rounded,
                delay: 0,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _MetricTile(
                title: "Attend",
                value: "${attendanceRate.toInt()}%",
                color: const Color(0xFF10B981),
                icon: Icons.verified_user_rounded,
                delay: 200,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _WideMetricTile(
          title: "Tasks Completed",
          value: "$completedTasks/$totalTasks",
          progress: totalTasks > 0 ? completedTasks / totalTasks : 0,
          color: const Color(0xFFF59E0B),
        ),
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String title, value;
  final Color color;
  final IconData icon;
  final int delay;

  const _MetricTile({required this.title, required this.value, required this.color, required this.icon, required this.delay});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder(
      tween: Tween<double>(begin: 0, end: 1),
      duration: Duration(milliseconds: 600 + delay),
      builder: (context, val, child) {
        return Opacity(
          opacity: val,
          child: Transform.translate(
            offset: Offset(0, 20 * (1 - val)),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.8),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: Colors.white.withOpacity(0.5)),
                boxShadow: [BoxShadow(color: color.withOpacity(0.05), blurRadius: 20, offset: const Offset(0, 10))],
              ),
              child: ClipRRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(icon, color: color, size: 28),
                      const SizedBox(height: 16),
                      Text(value, style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: Color(0xFF1E293B))),
                      Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF64748B))),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _WideMetricTile extends StatelessWidget {
  final String title, value;
  final double progress;
  final Color color;
  const _WideMetricTile({required this.title, required this.value, required this.progress, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: const Color(0xFF1E293B), borderRadius: BorderRadius.circular(28)),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w600)),
              Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18)),
            ],
          ),
          const SizedBox(height: 16),
          TweenAnimationBuilder(
            tween: Tween<double>(begin: 0, end: progress),
            duration: const Duration(seconds: 1),
            builder: (context, val, child) => ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(value: val, minHeight: 10, backgroundColor: Colors.white10, valueColor: AlwaysStoppedAnimation(color)),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModernWeeklyChart extends StatelessWidget {
  const _ModernWeeklyChart();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(32), border: Border.all(color: const Color(0xFFE2E8F0))),
      child: Column(
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("Avg: 3.4h / day", style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
              Text("+12% week surge", style: TextStyle(color: Color(0xFF10B981), fontSize: 10, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(7, (index) {
              final heights = [0.4, 0.7, 0.3, 0.9, 0.5, 0.2, 0.1];
              final days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
              return Column(
                children: [
                  TweenAnimationBuilder(
                    tween: Tween<double>(begin: 0, end: heights[index]),
                    duration: Duration(milliseconds: 400 + (index * 100)),
                    builder: (context, val, child) => Container(
                      height: 140 * val,
                      width: 28,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: index == 3 ? [const Color(0xFF6366F1), const Color(0xFF4338CA)] : [const Color(0xFFF1F5F9), const Color(0xFFE2E8F0)]),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(days[index], style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFF94A3B8))),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _SubjectPerformanceList extends StatelessWidget {
  const _SubjectPerformanceList();

  @override
  Widget build(BuildContext context) {
    final subjects = [
      {'name': 'Mathematics', 'val': 0.92, 'color': const Color(0xFF6366F1), 'status': 'MASTER'},
      {'name': 'Physics', 'val': 0.75, 'color': const Color(0xFF10B981), 'status': 'STABLE'},
      {'name': 'Computer Science', 'val': 0.98, 'color': const Color(0xFFF59E0B), 'status': 'ELITE'},
    ];

    return Column(
      children: subjects.map((s) {
        final progress = s['val'] as double;
        final color = s['color'] as Color;
        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: const Color(0xFFF1F5F9))),
          child: Column(
            children: [
              Row(
                children: [
                  Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(14)), child: Icon(Icons.auto_stories_rounded, color: color, size: 20)),
                  const SizedBox(width: 16),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(s['name'] as String, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)), Text(s['status'] as String, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w900))])),
                  Text("${(progress * 100).toInt()}%", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: List.generate(10, (index) {
                  bool isFilled = (index / 10) < progress;
                  return Expanded(child: Container(height: 6, margin: const EdgeInsets.only(right: 4), decoration: BoxDecoration(color: isFilled ? color : const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(2))));
                }),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _Goals extends StatelessWidget {
  final int studyHours, completedTasks, totalTasks;
  final double attendanceRate;
  const _Goals({required this.studyHours, required this.attendanceRate, required this.completedTasks, required this.totalTasks});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _GoalItem(title: "Weekly Focus", progress: studyHours / 20, color: const Color(0xFF6366F1), icon: Icons.bolt),
        _GoalItem(title: "Task Completion", progress: totalTasks > 0 ? completedTasks / totalTasks : 0, color: const Color(0xFFF59E0B), icon: Icons.auto_awesome_rounded),
      ],
    );
  }
}

class _GoalItem extends StatelessWidget {
  final String title;
  final double progress;
  final Color color;
  final IconData icon;
  const _GoalItem({required this.title, required this.progress, required this.color, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: const Color(0xFFE2E8F0))),
      child: Row(
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                const SizedBox(height: 8),
                TweenAnimationBuilder(
                  tween: Tween<double>(begin: 0, end: progress),
                  duration: const Duration(seconds: 1),
                  builder: (context, val, child) => ClipRRect(borderRadius: BorderRadius.circular(10), child: LinearProgressIndicator(value: val, minHeight: 8, backgroundColor: const Color(0xFFF1F5F9), valueColor: AlwaysStoppedAnimation(color))),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Text("${(progress * 100).toInt()}%", style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12)),
        ],
      ),
    );
  }
}