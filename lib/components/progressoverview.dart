import 'dart:ui';
import 'dart:math' as math;
import 'package:flutter/material.dart';

class AppColors {
  static const primary = Color(0xFF6366F1);
  static const secondary = Color(0xFF10B981);
  static const accent = Color(0xFFF59E0B);
  static const bgLight = Color(0xFFF8FAFF);
  static const bgDark = Color(0xFF020617); 
  static const cardDark = Color(0xFF1E293B);
  static const glassDark = Color(0x1AFFFFFF);
  static const textSub = Color(0xFF64748B);
  static const textMainLight = Color(0xFF0F172A);
}

class ProgressOverview extends StatelessWidget {
  final int studyHours;
  final double attendanceRate;
  final int completedTasks;
  final int totalTasks;
  final bool isDarkMode;

  const ProgressOverview({
    super.key,
    required this.studyHours,
    required this.attendanceRate,
    required this.completedTasks,
    required this.totalTasks,
    required this.isDarkMode,
  });

  double get _masteryScore {
    double taskScore = totalTasks == 0 ? 0 : (completedTasks / totalTasks);
    double attendScore = attendanceRate / 100;
    double studyScore = (studyHours / 40).clamp(0, 1.0); 
    return (taskScore + attendScore + studyScore) / 3;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = isDarkMode;
    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      body: Stack(
        children: [
          if (isDark) ...[
            Positioned(top: -50, left: -50, child: _glowOrb(AppColors.primary, 0.15)),
            Positioned(bottom: 100, right: -50, child: _glowOrb(AppColors.secondary, 0.1)),
          ],
          
          CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              _buildPremiumHeader(context),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    const SizedBox(height: 30),
                    _sectionLabel("AI PERFORMANCE INSIGHTS", Icons.auto_awesome_rounded),
                    const SizedBox(height: 16),
                    _PremiumRadarCard(isDark: isDark, score: _masteryScore),
                    
                    const SizedBox(height: 32),
                    _sectionLabel("REAL-TIME ANALYTICS", Icons.analytics_outlined),
                    const SizedBox(height: 16),
                    _BentoGrid(
                      studyHours: studyHours,
                      attendance: attendanceRate,
                      tasks: "$completedTasks/$totalTasks",
                      isDark: isDark,
                    ),
                    
                    const SizedBox(height: 32),
                    _sectionLabel("PRODUCTIVITY VELOCITY", Icons.speed_rounded),
                    const SizedBox(height: 16),
                    _GlowingLineChart(isDark: isDark),
                    
                    const SizedBox(height: 32),
                    _sectionLabel("CURRICULUM MASTERY", Icons.terminal_rounded),
                    const SizedBox(height: 16),
                    _SubjectHeatMap(isDark: isDark),
                    const SizedBox(height: 120),
                  ]),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _glowOrb(Color color, double opacity) {
    return Container(
      width: 400,
      height: 400,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withOpacity(opacity),
      ),
      child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 100, sigmaY: 100), child: Container()),
    );
  }

  Widget _buildPremiumHeader(BuildContext context) {
    return SliverAppBar(
      expandedHeight: 280,
      pinned: true,
      backgroundColor: Colors.transparent,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDarkMode 
                ? [const Color(0xFF1E1B4B), AppColors.bgDark] 
                : [AppColors.primary, const Color(0xFF4338CA)],
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 40),
              _circularMasteryIndicator(),
              const SizedBox(height: 15),
              const Text("MASTER PERFORMANCE", style: TextStyle(color: Colors.white60, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 2)),
              Text("${(_masteryScore * 100).toInt()}%", style: const TextStyle(color: Colors.white, fontSize: 48, fontWeight: FontWeight.w900)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _circularMasteryIndicator() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white10, width: 2),
      ),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.1),
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.rocket_launch_rounded, color: Colors.white, size: 30),
      ),
    );
  }

  Widget _sectionLabel(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.primary),
        const SizedBox(width: 8),
        Text(title, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: AppColors.textSub, letterSpacing: 1.2)),
      ],
    );
  }
}

class _PremiumRadarCard extends StatelessWidget {
  final bool isDark;
  final double score;
  const _PremiumRadarCard({required this.isDark, required this.score});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 300,
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: isDark ? Colors.white.withOpacity(0.05) : Colors.transparent),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(isDark ? 0.2 : 0.1), 
            blurRadius: 40, 
            offset: const Offset(0, 20)
          )
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: Stack(
          children: [
            Positioned(right: -20, top: -20, child: Icon(Icons.radar, size: 150, color: AppColors.primary.withOpacity(0.05))),
            Padding(
              padding: const EdgeInsets.all(24),
              child: CustomPaint(
                size: Size.infinite,
                painter: RadarChartPainter(
                  values: [0.85, 0.72, 0.9, score, 0.8], 
                  labels: ["LOGIC", "FOCUS", "SPEED", "TOTAL", "TASKS"],
                  isDark: isDark,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BentoGrid extends StatelessWidget {
  final int studyHours;
  final double attendance;
  final String tasks;
  final bool isDark;
  const _BentoGrid({required this.studyHours, required this.attendance, required this.tasks, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: 15,
      mainAxisSpacing: 15,
      childAspectRatio: 1.1,
      children: [
        _buildBentoItem("Study Time", "$studyHours hrs", Icons.timer_outlined, AppColors.primary),
        _buildBentoItem("Attendance", "${attendance.toInt()}%", Icons.calendar_today_rounded, AppColors.secondary),
        _buildBentoItem("Tasks Done", tasks, Icons.task_alt_rounded, AppColors.accent),
        _buildBentoItem("Consistency", "92%", Icons.auto_graph_rounded, Colors.pinkAccent),
      ],
    );
  }

  Widget _buildBentoItem(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: isDark ? Colors.white.withOpacity(0.05) : Colors.transparent),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 24),
          const Spacer(),
          Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: isDark ? Colors.white : AppColors.textMainLight)),
          Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSub, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _GlowingLineChart extends StatelessWidget {
  final bool isDark;
  const _GlowingLineChart({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 180,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: isDark ? [const Color(0xFF1E1B4B), AppColors.cardDark] : [Colors.white, Colors.white]),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: isDark ? Colors.white.withOpacity(0.05) : Colors.transparent),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(7, (i) {
          double h = [40, 70, 50, 90, 60, 80, 45][i].toDouble();
          return Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              AnimatedContainer(
                duration: const Duration(seconds: 1),
                height: h,
                width: 8,
                decoration: BoxDecoration(
                  color: i == 3 ? AppColors.primary : AppColors.primary.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    if(i == 3) BoxShadow(color: AppColors.primary.withOpacity(0.5), blurRadius: 10)
                  ]
                ),
              ),
              const SizedBox(height: 8),
              Text("D$i", style: const TextStyle(fontSize: 9, color: AppColors.textSub)),
            ],
          );
        }),
      ),
    );
  }
}

class _SubjectHeatMap extends StatelessWidget {
  final bool isDark;
  const _SubjectHeatMap({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _heatMapTile("Mathematics", 0.9, AppColors.primary),
        _heatMapTile("Physics", 0.7, AppColors.secondary),
        _heatMapTile("Computer Science", 0.95, AppColors.accent),
      ],
    );
  }

  Widget _heatMapTile(String name, double val, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.glassDark : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isDark ? Colors.white.withOpacity(0.05) : Colors.transparent),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: LinearProgressIndicator(value: val, backgroundColor: color.withOpacity(0.1), color: color, minHeight: 6),
                )
              ],
            ),
          ),
          const SizedBox(width: 20),
          Text("${(val * 100).toInt()}%", style: TextStyle(fontWeight: FontWeight.w900, color: color)),
        ],
      ),
    );
  }
}

class RadarChartPainter extends CustomPainter {
  final List<double> values;
  final List<String> labels;
  final bool isDark;
  RadarChartPainter({required this.values, required this.labels, required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2.5;
    final angleStep = (2 * math.pi) / values.length;

    final gridPaint = Paint()..color = isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.05)..style = PaintingStyle.stroke;
    for (var i = 1; i <= 4; i++) canvas.drawCircle(center, radius * (i / 4), gridPaint);

    final dataPath = Path();
    for (var i = 0; i < values.length; i++) {
      final angle = i * angleStep - math.pi / 2;
      final x = center.dx + math.cos(angle) * radius * values[i];
      final y = center.dy + math.sin(angle) * radius * values[i];
      if (i == 0) dataPath.moveTo(x, y); else dataPath.lineTo(x, y);
      
      final textPainter = TextPainter(
        text: TextSpan(text: labels[i], style: TextStyle(color: isDark ? Colors.white38 : Colors.black38, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1)),
        textDirection: TextDirection.ltr,
      )..layout();
      textPainter.paint(canvas, Offset(center.dx + math.cos(angle) * (radius + 25) - 15, center.dy + math.sin(angle) * (radius + 25) - 5));
    }
    dataPath.close();
    canvas.drawPath(dataPath, Paint()..color = AppColors.primary.withOpacity(0.3)..style = PaintingStyle.fill);
    canvas.drawPath(dataPath, Paint()..color = AppColors.primary..style = PaintingStyle.stroke..strokeWidth = 2);
  }

  @override bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}