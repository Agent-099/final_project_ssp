import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class DatabaseService {
  final String uid = FirebaseAuth.instance.currentUser!.uid;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // --- USER DATA ---
  Stream<DocumentSnapshot> get userData {
    return _db.collection('users').doc(uid).snapshots();
  }

  // --- TASKS / PLANNER ---
  // Adding a task specifically for THIS user
  Future<void> addTask(String title, DateTime date) async {
    await _db.collection('users').doc(uid).collection('tasks').add({
      'title': title,
      'date': date,
      'isCompleted': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // --- THE "LINKED" PROGRESS DATA ---
  // This calculates progress by looking at your tasks
  Stream<double> getTaskProgress() {
    return _db.collection('users').doc(uid).collection('tasks').snapshots().map((snap) {
      if (snap.docs.isEmpty) return 0.0;
      int completed = snap.docs.where((doc) => doc['isCompleted'] == true).length;
      return completed / snap.docs.length;
    });
  }
}