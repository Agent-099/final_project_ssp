import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:ui';

// Components
import 'components/welcomescreen.dart';
import 'components/bottomnav.dart';
import 'components/dashboard.dart';
import 'components/studyplanner.dart';
import 'components/attendancetracker.dart';
import 'components/assignmentmanager.dart';
import 'components/progressoverview.dart';
import 'components/profile.dart';

void main() {
  runApp(const StudyTrackApp());
}

class StudyTrackApp extends StatefulWidget {
  const StudyTrackApp({super.key});

  @override
  State<StudyTrackApp> createState() => _StudyTrackAppState();
}

class _StudyTrackAppState extends State<StudyTrackApp> {
  bool _isDarkMode = false;

  void _toggleTheme(bool val) async {
    setState(() {
      _isDarkMode = val;
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_dark_mode', val);
  }

  @override
  void initState() {
    super.initState();
    _loadTheme();
  }

  void _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _isDarkMode = prefs.getBool('is_dark_mode') ?? false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'StudyTrack',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.light,
        primarySwatch: Colors.indigo,
        scaffoldBackgroundColor: const Color(0xFFF1F5F9),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        primarySwatch: Colors.indigo,
        scaffoldBackgroundColor: const Color(0xFF0F172A),
        useMaterial3: true,
      ),
      themeMode: _isDarkMode ? ThemeMode.dark : ThemeMode.light,
      home: AppRoot(isDarkMode: _isDarkMode, onThemeChanged: _toggleTheme),
    );
  }
}

class AppRoot extends StatefulWidget {
  final bool isDarkMode;
  final Function(bool) onThemeChanged;

  const AppRoot({
    super.key, 
    required this.isDarkMode, 
    required this.onThemeChanged
  });

  @override
  State<AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<AppRoot> {
  bool _isOnboarded = false;
  String _nickname = '';
  String _activeTab = 'home';

  // --- DATA SOURCE ---
  // These variables are the "Source of Truth" for your app.
  // When you add Firebase later, these will be updated dynamically.
  final int _studyHours = 15;
  final int _attendanceRate = 87;
  final int _pendingTasks = 3;
  final int _completedTasks = 2;
  final int _totalTasks = 5;

  final List<Map<String, dynamic>> _subjects = [
    {'name': 'Mathematics', 'attended': 18, 'total': 20},
    {'name': 'Networking', 'attended': 15, 'total': 18},
    {'name': 'Flutter', 'attended': 10, 'total': 12},
  ];

  @override
  void initState() {
    super.initState();
    _loadSavedData();
  }

  Future<void> _loadSavedData() async {
    final prefs = await SharedPreferences.getInstance();
    final savedNickname = prefs.getString('studytrack_nickname');
    if (savedNickname != null && savedNickname.isNotEmpty) {
      setState(() {
        _nickname = savedNickname;
        _isOnboarded = true;
      });
    }
  }

  Future<void> _handleOnboardingComplete(String userNickname) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('studytrack_nickname', userNickname);
    setState(() {
      _nickname = userNickname;
      _isOnboarded = true;
    });
  }

  Future<void> _handleNicknameChange(String newNickname) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('studytrack_nickname', newNickname);
    setState(() {
      _nickname = newNickname;
    });
  }

  Future<void> _handleLogout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('studytrack_nickname');
    setState(() {
      _isOnboarded = false;
      _nickname = '';
      _activeTab = 'home';
    });
  }

  // --- TAB NAVIGATION ---
  Widget _buildActiveTab() {
    switch (_activeTab) {
      case 'home':
        return Dashboard(
          nickname: _nickname,
          studyHours: _studyHours,
          attendanceRate: _attendanceRate.toDouble(),
          pendingTasks: _pendingTasks,
        );
      case 'planner':
        return StudyPlanner(isDarkMode: widget.isDarkMode);
      case 'attendance':
        return AttendanceTracker(
          subjectNames: _subjects.map((s) => s['name'] as String).toList(),
          isDarkMode: widget.isDarkMode,
        );
      case 'assignments':
        return AssignmentManager(isDarkMode: widget.isDarkMode);
      case 'progress':
        // Mixing the code here! 
        // We pass the global variables into the ProgressOverview constructor
        return ProgressOverview(
          studyHours: _studyHours, 
          attendanceRate: _attendanceRate.toDouble(),
          completedTasks: _completedTasks,
          totalTasks: _totalTasks,
          isDarkMode: widget.isDarkMode,
        );
      case 'profile':
        return Profile(
          nickname: _nickname,
          isDarkMode: widget.isDarkMode,
          onThemeChanged: widget.onThemeChanged,
          onNicknameChange: _handleNicknameChange,
          onLogout: _handleLogout,
        );
      default:
        return Dashboard(
          nickname: _nickname,
          studyHours: _studyHours,
          attendanceRate: _attendanceRate.toDouble(),
          pendingTasks: _pendingTasks,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isOnboarded) {
      return WelcomeScreen(
        onOnboardingComplete: _handleOnboardingComplete,
      );
    }

    return Scaffold(
      body: _buildActiveTab(),
      bottomNavigationBar: BottomNav(
        activeTab: _activeTab,
        onTabChanged: (newTab) {
          setState(() {
            _activeTab = newTab;
          });
        },
      ),
    );
  }
}