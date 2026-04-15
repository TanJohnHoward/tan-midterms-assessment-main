import 'package:flutter/material.dart';
import '../models/task_model.dart';
import '../services/sync_service.dart';

class CloudTasksScreen extends StatelessWidget {
  final String userId;

  const CloudTasksScreen({super.key, required this.userId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<TaskModel>>(
      stream: SyncService.instance.streamCloudTasks(userId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(valueColor: AlwaysStoppedAnimation(Color(0xFFFFB6C1))));
        }

        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset('lib/images/fcdd5b98-bc7b-4319-911b-875571e4f318.jpg', width: 100),
                  const SizedBox(height: 16),
                  const Text('Index Required',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF374151))),
                  const SizedBox(height: 8),
                  const Text(
                    'Please click the link in your terminal to create the Firestore index.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, color: Color(0xFF6B7280)),
                  ),
                ],
              ),
            ),
          );
        }

        final tasks = snapshot.data ?? [];

        if (tasks.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Opacity(
                    opacity: 0.5,
                    child: Image.asset('lib/images/usagi.gif', width: 120),
                  ),
                  const SizedBox(height: 16),
                  const Text('No cloud tasks yet',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF374151))),
                  const SizedBox(height: 8),
                  const Text(
                    'Sync your local tasks to see them here!',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, color: Color(0xFF9CA3AF)),
                  ),
                ],
              ),
            ),
          );
        }

        return Column(
          children: [
            // Header bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFB6C1).withOpacity(0.1),
                border: const Border(
                  bottom: BorderSide(color: Color(0xFFFFB6C1)),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.cloud_done_outlined,
                      size: 16, color: Color(0xFFFFB6C1)),
                  const SizedBox(width: 6),
                  Text(
                    '${tasks.length} task${tasks.length == 1 ? '' : 's'} synced to cloud',
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFFFFB6C1),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  const Text(
                    'Live',
                    style: TextStyle(
                        fontSize: 11,
                        color: Color(0xFF059669),
                        fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(width: 4),
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: Color(0xFF059669),
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: tasks.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, i) => _CloudTaskCard(task: tasks[i]),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _CloudTaskCard extends StatelessWidget {
  final TaskModel task;

  const _CloudTaskCard({required this.task});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFFFB6C1)),
      ),
      color: Colors.white.withOpacity(0.8),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.cloud_done_outlined,
                    size: 14, color: Color(0xFFFFB6C1)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    task.title,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: Color(0xFF111827)),
                  ),
                ),
                _PriorityChip(priority: task.priority),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              task.description,
              style: const TextStyle(
                  fontSize: 13, color: Color(0xFF4B5563)),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _PriorityChip extends StatelessWidget {
  final String priority;

  const _PriorityChip({required this.priority});

  @override
  Widget build(BuildContext context) {
    Color color;
    switch (priority) {
      case 'high':
        color = const Color(0xFFB91C1C);
        break;
      case 'medium':
        color = const Color(0xFFD97706);
        break;
      default:
        color = const Color(0xFF059669);
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        priority.toUpperCase(),
        style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w800,
            color: color,
            letterSpacing: .5),
      ),
    );
  }
}
