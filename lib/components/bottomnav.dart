import 'dart:ui';
import 'package:flutter/material.dart';

class BottomNav extends StatelessWidget {
  final String activeTab;
  final Function(String) onTabChanged;

  const BottomNav({
    super.key,
    required this.activeTab,
    required this.onTabChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      // Increased height slightly to accommodate text without cramping
      padding: const EdgeInsets.only(bottom: 20, left: 12, right: 12),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: Container(
            height: 80, // Slightly taller for labels
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.7),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: Colors.white.withOpacity(0.4)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 25,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildNavItem(context, 'home', Icons.home_rounded, 'Home'),
                _buildNavItem(context, 'planner', Icons.calendar_today_rounded, 'Planner'),
                _buildNavItem(context, 'attendance', Icons.assignment_rounded, 'Attendance'),
                _buildNavItem(context, 'assignments', Icons.task_alt_rounded, 'Tasks'),
                _buildNavItem(context, 'progress', Icons.auto_graph_rounded, 'Chart'),
                _buildNavItem(context, 'profile', Icons.person_rounded, 'Me'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(BuildContext context, String tab, IconData icon, String label) {
    final bool isActive = activeTab == tab;
    final Color activeColor = Theme.of(context).primaryColor;

    return GestureDetector(
      onTap: () => onTabChanged(tab),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 400),
        curve: Curves.fastOutSlowIn,
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
        decoration: BoxDecoration(
          // Background pill becomes more visible when active
          color: isActive ? activeColor.withOpacity(0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedScale(
              scale: isActive ? 1.1 : 1.0,
              duration: const Duration(milliseconds: 300),
              child: Icon(
                icon,
                color: isActive ? activeColor : Colors.grey[600],
                size: 24,
              ),
            ),
            const SizedBox(height: 2),
            // The 2026 Animated Label
            AnimatedCrossFade(
              duration: const Duration(milliseconds: 250),
              firstChild: Text(
                label,
                style: TextStyle(
                  color: activeColor,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
              // Second child is an empty space or a tiny dot
              secondChild: Container(
                margin: const EdgeInsets.only(top: 4),
                height: 3,
                width: 3,
                decoration: BoxDecoration(
                  color: Colors.grey[400],
                  shape: BoxShape.circle,
                ),
              ),
              crossFadeState: isActive ? CrossFadeState.showFirst : CrossFadeState.showSecond,
            ),
          ],
        ),
      ),
    );
  }
}