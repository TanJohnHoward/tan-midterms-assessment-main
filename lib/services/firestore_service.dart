import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/task_model.dart';
import '../models/user_model.dart';

class FirestoreService {
  final CollectionReference tasksCollection = FirebaseFirestore.instance.collection('tasks');
  final CollectionReference usersCollection = FirebaseFirestore.instance.collection('users');

  // ─── TASKS ──────────────────────────────────────────────────────────────

  Future<String> addTask(TaskModel task) async {
    try {
      DocumentReference docRef = await tasksCollection.add(task.toFirestoreMap());
      return docRef.id;
    } catch (e) {
      print(e.toString());
      rethrow;
    }
  }

  Future<void> syncTasks(List<TaskModel> tasks, Function(int, String) onSyncSuccess) async {
    for (var task in tasks) {
      String firestoreId = await addTask(task);
      await onSyncSuccess(task.id!, firestoreId);
    }
  }

  Future<void> deleteTask(String firestoreId) async {
    try {
      await tasksCollection.doc(firestoreId).delete();
    } catch (e) {
      print(e.toString());
      rethrow;
    }
  }

  Stream<List<String>> getDeletedTaskIdsStream() {
    return tasksCollection.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => doc.id).toList();
    });
  }

  // ─── USERS ──────────────────────────────────────────────────────────────

  Future<void> saveUser(UserModel user) async {
    try {
      await usersCollection.doc(user.uid).set(user.toMap());
    } catch (e) {
      print('Firestore saveUser error: $e');
      rethrow;
    }
  }

  Future<UserModel?> getUser(String uid) async {
    try {
      final doc = await usersCollection.doc(uid).get();
      if (doc.exists) {
        return UserModel.fromMap(doc.data() as Map<String, dynamic>);
      }
      return null;
    } catch (e) {
      print('Firestore getUser error: $e');
      rethrow;
    }
  }
}
