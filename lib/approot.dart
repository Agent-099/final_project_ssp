import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_core/firebase_core.dart'; 
import 'package:firebase_auth/firebase_auth.dart'; 
import 'package:cloud_firestore/cloud_firestore.dart'; 
import 'firebase_options.dart'; 

// Components
import 'components/welcomescreen.dart';
import 'components/bottomnav.dart';
import 'components/dashboard.dart';
import 'components/studyplanner.dart';
import 'components/attendancetracker.dart';
import 'components/assignmentmanager.dart';
import 'components/profile.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const StudyTrackApp());
}

class StudyTrackApp extends StatefulWidget {
  const StudyTrackApp({super.key});

  @override
  State<StudyTrackApp> createState() => _StudyTrackAppState();
}

class _StudyTrackAppState extends State<StudyTrackApp> {
  bool _isDarkMode = false;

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

  void _toggleTheme(bool val) async {
    setState(() {
      _isDarkMode = val;
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_dark_mode', val);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'StudyTrack',
      debugShowCheckedModeBanner: false,
      themeMode: _isDarkMode ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData(
        brightness: Brightness.light,
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF1F5F9),
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFF0F172A),
      ),
      home: StreamBuilder<User?>(
        key: const ValueKey('auth-logic'),
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          if (snapshot.hasData) {
            return AppRoot(
              key: const PageStorageKey('app-root-stable'),
              isDarkMode: _isDarkMode, 
              onThemeChanged: _toggleTheme,
              uid: snapshot.data!.uid,
            );
          }
          // If no user, show WelcomeScreen
          return WelcomeScreen(onOnboardingComplete: (nickname) async {});
        },
      ),
    );
  }
}

class AppRoot extends StatefulWidget {
  final bool isDarkMode;
  final Function(bool) onThemeChanged;
  final String uid;

  const AppRoot({
    super.key, 
    required this.isDarkMode, 
    required this.onThemeChanged,
    required this.uid,
  });

  @override
  State<AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<AppRoot> {
  // --- FIXED: Changed index from 4 to 0 so Dashboard is the first screen ---
  int _selectedIndex = 0; 
  
  late final Stream<DocumentSnapshot> _userStream = 
      FirebaseFirestore.instance.collection('users').doc(widget.uid).snapshots();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: _userStream,
      builder: (context, snapshot) {
        String nickname = "Student";
        if (snapshot.hasData && snapshot.data!.exists) {
          nickname = snapshot.data!.get('nickname') ?? "Student";
        }

        return Scaffold(
          body: IndexedStack(
            index: _selectedIndex,
            children: [
              const Dashboard(),
              StudyPlanner(isDarkMode: widget.isDarkMode),
              AttendanceTracker(
                subjectNames: const ['Math', 'Network', 'Flutter'],
                isDarkMode: widget.isDarkMode,
              ),
              AssignmentManager(isDarkMode: widget.isDarkMode),
              Profile(
                nickname: nickname,
                isDarkMode: widget.isDarkMode,
                onThemeChanged: widget.onThemeChanged,
                onNicknameChange: (name) => FirebaseFirestore.instance
                    .collection('users').doc(widget.uid).update({'nickname': name}),
                onLogout: () => FirebaseAuth.instance.signOut(),
              ),
            ],
          ),
          bottomNavigationBar: BottomNav(
            activeTab: _mapIndexToTab(_selectedIndex),
            onTabChanged: (newTab) => setState(() => _selectedIndex = _mapTabToIndex(newTab)),
          ),
        );
      },
    );
  }

  int _mapTabToIndex(String tab) {
    switch (tab) {
      case 'home': return 0;
      case 'planner': return 1;
      case 'attendance': return 2;
      case 'assignments': return 3;
      case 'profile': return 4;
      default: return 0;
    }
  }

  String _mapIndexToTab(int index) {
    const tabs = ['home', 'planner', 'attendance', 'assignments', 'profile'];
    return tabs[index];
  }
}