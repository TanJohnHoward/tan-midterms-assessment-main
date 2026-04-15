import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/connectivity_service.dart';
import '../services/sync_service.dart';
import '../services/database_helper.dart';
import '../models/task_model.dart';
import 'tasks_screen.dart';
import 'cloud_tasks_screen.dart';
import 'resources_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  bool _isSyncing = false;
  final GlobalKey<TasksScreenState> _tasksKey = GlobalKey<TasksScreenState>();

  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    final user = AuthService.instance.currentUser!;
    _screens = [
      TasksScreen(key: _tasksKey, userId: user.uid),
      CloudTasksScreen(userId: user.uid),
      const ResourcesScreen(),
    ];

    // Auto-sync when connectivity is restored
    ConnectivityService.instance.onConnectivityChanged.listen((online) {
      if (online && mounted) _syncTasks(silent: true);
    });
  }

  Future<void> _syncTasks({bool silent = false}) async {
    if (_isSyncing) return;
    final user = AuthService.instance.currentUser;
    if (user == null) return;

    final isOnline = await ConnectivityService.instance.isConnected;
    if (!isOnline) {
      if (!silent && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No internet connection. Cannot sync right now.'),
            backgroundColor: Color(0xFFB91C1C),
          ),
        );
      }
      return;
    }

    setState(() => _isSyncing = true);
    try {
      final count = await SyncService.instance.syncPendingTasks(user.uid);
      if (mounted && !silent) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              count == 0
                  ? 'Everything is already synced!'
                  : '$count task${count == 1 ? '' : 's'} synced successfully.',
            ),
            backgroundColor: const Color(0xFF059669),
          ),
        );
      }
      // Refresh local tasks if sync happened
      if (count > 0) {
        _tasksKey.currentState?.loadTasks();
      }
    } catch (e) {
      if (mounted && !silent) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Sync failed: $e'),
            backgroundColor: const Color(0xFFB91C1C),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService.instance.currentUser!;

    return Stack(
      children: [
        // Background Image
        Positioned.fill(
          child: Opacity(
            opacity: 0.15, // Make it subtle/transparent
            child: Image.asset(
              'lib/images/usagi.gif',
              fit: BoxFit.cover,
            ),
          ),
        ),
        Scaffold(
          backgroundColor: Colors.transparent, // Make Scaffold transparent
          appBar: AppBar(
            backgroundColor: Colors.white.withOpacity(0.8), // semi-transparent appbar
            title: Row(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Image.asset(
                    'lib/images/usagi.gif',
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return const Icon(Icons.shield_outlined, size: 22);
                    },
                  ),
                ),
                const SizedBox(width: 8),
                const Text('STRM',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
              ],
            ),
            actions: [
              _isSyncing
                  ? const Padding(
                padding: EdgeInsets.all(12),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation(Color(0xFFFFB6C1)),
                  ),
                ),
              )
                  : IconButton(
                icon: const Icon(Icons.sync_rounded),
                tooltip: 'Sync tasks to cloud',
                onPressed: () => _syncTasks(),
              ),
              PopupMenuButton<String>(
                icon: CircleAvatar(
                  radius: 16,
                  backgroundColor: const Color(0xFFFFB6C1),
                  child: Text(
                    (user.displayName?.isNotEmpty == true
                        ? user.displayName![0]
                        : user.email![0])
                        .toUpperCase(),
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                ),
                onSelected: (value) async {
                  if (value == 'signout') await AuthService.instance.signOut();
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    enabled: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.displayName ?? 'Field Agent',
                          style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF111827)),
                        ),
                        Text(
                          user.email ?? '',
                          style: const TextStyle(
                              fontSize: 12, color: Color(0xFF6B7280)),
                        ),
                      ],
                    ),
                  ),
                  const PopupMenuDivider(),
                  const PopupMenuItem(
                    value: 'signout',
                    child: Row(
                      children: [
                        Icon(Icons.logout, size: 18, color: Color(0xFF6B7280)),
                        SizedBox(width: 8),
                        Text('Sign Out'),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: IndexedStack(index: _currentIndex, children: _screens),
          bottomNavigationBar: NavigationBar(
            backgroundColor: Colors.white.withOpacity(0.8),
            selectedIndex: _currentIndex,
            onDestinationSelected: (i) => setState(() => _currentIndex = i),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.task_outlined),
                selectedIcon: Icon(Icons.task, color: Color(0xFFFFB6C1)),
                label: 'Draft Tasks',
              ),
              NavigationDestination(
                icon: Icon(Icons.cloud_outlined),
                selectedIcon: Icon(Icons.cloud, color: Color(0xFFFFB6C1)),
                label: 'Cloud Tasks',
              ),
              NavigationDestination(
                icon: Icon(Icons.public_outlined),
                selectedIcon: Icon(Icons.public, color: Color(0xFFFFB6C1)),
                label: 'Resources',
              ),
            ],
          ),
          floatingActionButton: _currentIndex == 0
              ? FloatingActionButton.extended(
            onPressed: () => _showAddTaskDialog(context),
            icon: const Icon(Icons.add),
            label: const Text('New Task'),
            backgroundColor: const Color(0xFFFFB6C1),
            foregroundColor: Colors.white,
          )
              : null,
        ),
      ],
    );
  }

  void _showAddTaskDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => AddTaskSheet(
        userId: AuthService.instance.currentUser!.uid,
        onTaskAdded: () {
          // Trigger the TasksScreen to reload its data
          _tasksKey.currentState?.loadTasks();
        },
      ),
    );
  }
}

/// Bottom sheet for creating a new draft task (saves to SQLite and Firebase if online).
class AddTaskSheet extends StatefulWidget {
  final String userId;
  final VoidCallback onTaskAdded;

  const AddTaskSheet(
      {super.key, required this.userId, required this.onTaskAdded});

  @override
  State<AddTaskSheet> createState() => _AddTaskSheetState();
}

class _AddTaskSheetState extends State<AddTaskSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  String _priority = 'medium';
  bool _isLoading = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      final isOnline = await ConnectivityService.instance.isConnected;

      var task = TaskModel(
        title: _titleController.text.trim(),
        description: _descController.text.trim(),
        priority: _priority,
        synced: false,
        userId: widget.userId,
        createdAt: DateTime.now(),
      );

      // Save to local database first
      int localId = await DatabaseHelper.instance.insertTask(task);
      task = task.copyWith(id: localId);

      // If online, save to Firebase as well
      if (isOnline) {
        try {
          final firestoreId = await SyncService.instance.addTaskToFirestore(task);
          await DatabaseHelper.instance.markAsSynced(localId, firestoreId);
        } catch (e) {
          print('Firebase save failed, task remains local: $e');
        }
      }

      widget.onTaskAdded();
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving task: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 20, 24, 24 + bottomPadding),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Text('New Task',
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF111827))),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Form(
            key: _formKey,
            child: Column(
              children: [
                TextFormField(
                  controller: _titleController,
                  decoration: const InputDecoration(labelText: 'Task Title'),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Title is required'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    alignLabelWithHint: true,
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Description is required'
                      : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _priority,
                  decoration: const InputDecoration(labelText: 'Priority'),
                  items: const [
                    DropdownMenuItem(value: 'low', child: Text('Low')),
                    DropdownMenuItem(value: 'medium', child: Text('Medium')),
                    DropdownMenuItem(value: 'high', child: Text('High')),
                  ],
                  onChanged: (v) => setState(() => _priority = v!),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _isLoading ? null : _save,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFFB6C1),
              foregroundColor: Colors.white,
            ),
            child: _isLoading
                ? const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation(Colors.white),
              ),
            )
                : const Text('Save Task',
                style: TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
