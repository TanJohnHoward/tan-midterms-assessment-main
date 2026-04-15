import 'package:flutter/material.dart';
import '../models/resource_model.dart';
import '../services/api_service.dart';

/// Displays external resource data fetched from the DummyJSON API.
class ResourcesScreen extends StatefulWidget {
  const ResourcesScreen({super.key});

  @override
  State<ResourcesScreen> createState() => _ResourcesScreenState();
}

class _ResourcesScreenState extends State<ResourcesScreen> {
  List<ResourceModel> _resources = [];
  bool _isLoading = false;
  String? _error;
  String _filter = 'all'; // all | pending | done

  @override
  void initState() {
    super.initState();
    _fetchResources();
  }

  Future<void> _fetchResources() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final data = await ApiService.instance.fetchResources(limit: 30);
      if (mounted) setState(() => _resources = data);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<ResourceModel> get _filteredResources {
    switch (_filter) {
      case 'pending':
        return _resources.where((r) => !r.completed).toList();
      case 'done':
        return _resources.where((r) => r.completed).toList();
      default:
        return _resources;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFFFB6C1).withOpacity(0.1),
            border: const Border(bottom: BorderSide(color: Color(0xFFFFB6C1))),
          ),
          child: Row(
            children: [
              Container(
                width: 20,
                height: 20,
                clipBehavior: Clip.antiAlias,
                decoration: const BoxDecoration(shape: BoxShape.circle),
                child: Image.asset(
                  'lib/images/e7741d47-095b-466f-a741-e49bbf62ab88.jpg',
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Live data from dummyjson.com/todos',
                  style: TextStyle(
                      fontSize: 12,
                      color: Color(0xFFFFB6C1),
                      fontWeight: FontWeight.w700),
                ),
              ),
              if (!_isLoading)
                GestureDetector(
                  onTap: _fetchResources,
                  child: const Icon(Icons.refresh_outlined,
                      size: 18, color: Color(0xFFFFB6C1)),
                ),
            ],
          ),
        ),

        // Filter chips
        if (_resources.isNotEmpty)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                _FilterChip(
                  label: 'All (${_resources.length})',
                  selected: _filter == 'all',
                  onTap: () => setState(() => _filter = 'all'),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label:
                  'Pending (${_resources.where((r) => !r.completed).length})',
                  selected: _filter == 'pending',
                  onTap: () => setState(() => _filter = 'pending'),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label:
                  'Done (${_resources.where((r) => r.completed).length})',
                  selected: _filter == 'done',
                  onTap: () => setState(() => _filter = 'done'),
                ),
              ],
            ),
          ),

        // Body
        Expanded(child: _buildBody()),
      ],
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(valueColor: AlwaysStoppedAnimation(Color(0xFFFFB6C1))),
            SizedBox(height: 16),
            Text('Fetching resources from DummyJSON...',
                style: TextStyle(color: Color(0xFF6B7280))),
          ],
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'lib/images/e7741d47-095b-466f-a741-e49bbf62ab88.jpg',
                width: 80,
                height: 80,
              ),
              const SizedBox(height: 16),
              const Text('Could not load resources',
                  style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF374151))),
              const SizedBox(height: 8),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 13, color: Color(0xFF9CA3AF), height: 1.5),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: _fetchResources,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFFB6C1)),
              ),
            ],
          ),
        ),
      );
    }

    final filtered = _filteredResources;

    if (filtered.isEmpty) {
      return const Center(
        child: Text('No items match the selected filter.',
            style: TextStyle(color: Color(0xFF9CA3AF))),
      );
    }

    return RefreshIndicator(
      color: const Color(0xFFFFB6C1),
      onRefresh: _fetchResources,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        itemCount: filtered.length,
        separatorBuilder: (_, __) => const SizedBox(height: 6),
        itemBuilder: (_, i) => _ResourceTile(resource: filtered[i]),
      ),
    );
  }
}

class _ResourceTile extends StatelessWidget {
  final ResourceModel resource;

  const _ResourceTile({required this.resource});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: resource.completed
            ? const Color(0xFFFFB6C1).withOpacity(0.05)
            : Colors.white.withOpacity(0.7),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: resource.completed
              ? const Color(0xFFFFB6C1)
              : const Color(0xFFE5E7EB),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 1),
            width: 20,
            height: 20,
            child: resource.completed
                ? const Icon(Icons.check_circle_rounded, color: Color(0xFFFFB6C1), size: 20)
                : Image.asset('lib/images/e7741d47-095b-466f-a741-e49bbf62ab88.jpg', fit: BoxFit.contain),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  resource.title,
                  style: TextStyle(
                    fontSize: 13,
                    color: const Color(0xFF111827),
                    fontWeight: resource.completed ? FontWeight.normal : FontWeight.w500,
                    decoration: resource.completed
                        ? TextDecoration.lineThrough
                        : TextDecoration.none,
                    decorationColor: const Color(0xFF9CA3AF),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'User #${resource.userId}  ·  Task #${resource.id}',
                  style: const TextStyle(
                      fontSize: 11, color: Color(0xFF9CA3AF)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip(
      {required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFFFB6C1) : Colors.white.withOpacity(0.5),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? const Color(0xFFFFB6C1) : const Color(0xFFE5E7EB)),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : const Color(0xFF6B7280),
          ),
        ),
      ),
    );
  }
}
