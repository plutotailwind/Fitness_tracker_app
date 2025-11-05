import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/db/app_database.dart';

class FeedbackHistoryScreen extends StatefulWidget {
  const FeedbackHistoryScreen({super.key});

  @override
  State<FeedbackHistoryScreen> createState() => _FeedbackHistoryScreenState();
}

class _FeedbackHistoryScreenState extends State<FeedbackHistoryScreen> {
  bool _loading = true;
  List<ExerciseSession> _sessions = const [];
  Map<int, List<ExerciseRepFeedback>> _sessionIdToReps = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final auth = context.read<AuthProvider>();
    final db = context.read<AppDatabase>();
    final user = auth.currentUser;
    if (user == null) {
      setState(() {
        _sessions = const [];
        _sessionIdToReps = {};
        _loading = false;
      });
      return;
    }
    final sessions = await db.listSessionsForUser(user.id);
    final map = <int, List<ExerciseRepFeedback>>{};
    for (final s in sessions) {
      map[s.id] = await db.listRepFeedbacks(s.id);
    }
    setState(() {
      _sessions = sessions;
      _sessionIdToReps = map;
      _loading = false;
    });
  }

  Future<void> _clearAll() async {
    // Optional: implement deletion in DB if needed in future
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Feedback History'),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: _sessions.isEmpty || _loading ? null : _clearAll,
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Clear all',
          ),
          IconButton(
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _sessions.isEmpty
              ? const _EmptyState()
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: _sessions.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final s = _sessions[index];
                    final reps = _sessionIdToReps[s.id] ?? const [];
                    return Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.fitness_center, size: 18),
                              const SizedBox(width: 6),
                              Text(s.exerciseType.toUpperCase()),
                              const Spacer(),
                              if (s.formScore != null) Text('Form ${s.formScore}%'),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(Icons.timer, size: 16, color: Colors.black54),
                              const SizedBox(width: 4),
                              Text('${s.durationSeconds}s', style: const TextStyle(color: Colors.black54)),
                              const SizedBox(width: 12),
                              const Icon(Icons.repeat, size: 16, color: Colors.black54),
                              const SizedBox(width: 4),
                              Text('${(s.totalReps == 0 ? (_sessionIdToReps[s.id]?.length ?? 0) : s.totalReps)}', style: const TextStyle(color: Colors.black54)),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (reps.isNotEmpty) const Text('Rep feedback:'),
                          for (final r in reps)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: Row(
                                children: [
                                  Expanded(child: Text('Rep ${r.repIndex}: ${r.feedbackText}')),
                                  if ((r.extraJson ?? '').contains('score'))
                                    Text(
                                      'Score: ' +
                                          (() {
                                            try {
                                              final s = (r.extraJson ?? '').replaceAll('"', '"');
                                              // naive extract number
                                              final idx = s.indexOf('score');
                                              if (idx >= 0) {
                                                final sub = s.substring(idx);
                                                final num = RegExp(r"[-+]?[0-9]*\.?[0-9]+")
                                                    .firstMatch(sub)
                                                    ?.group(0);
                                                return (num ?? '').toString();
                                              }
                                            } catch (_) {}
                                            return '';
                                          }()),
                                      style: const TextStyle(color: Colors.black54),
                                    ),
                                ],
                              ),
                            ),
                          if (reps.isEmpty) const Text('No rep feedback captured'),
                          const SizedBox(height: 6),
                          Text(
                            'Started: ${s.startedAt}',
                            style: const TextStyle(fontSize: 12, color: Colors.black45),
                          ),
                          if (s.endedAt != null)
                            Text(
                              'Ended: ${s.endedAt}',
                              style: const TextStyle(fontSize: 12, color: Colors.black45),
                            ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: const [
          Icon(Icons.feedback, size: 100, color: Colors.grey),
          SizedBox(height: 16),
          Text('No feedback yet'),
          SizedBox(height: 8),
          Text('Start a live session to collect feedback'),
        ],
      ),
    );
  }
}