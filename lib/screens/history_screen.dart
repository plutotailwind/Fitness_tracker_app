import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/db/app_database.dart';
import '../providers/auth_provider.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  bool _loading = true;
  List<ExerciseSession> _sessions = const [];
  ExerciseSession? _selected;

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
        _loading = false;
      });
      return;
    }
    final sessions = await db.listSessionsForUser(user.id);
    setState(() {
      _sessions = sessions;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Workout History'),
        leading: _selected == null
            ? null
            : IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => setState(() => _selected = null),
              ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : (_selected == null ? _buildSessionButtons() : _buildSessionDetail(_selected!)),
    );
  }

  Widget _buildSessionButtons() {
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
      padding: const EdgeInsets.all(16),
        itemCount: _sessions.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, i) {
          final s = _sessions[i];
          final subtitle = [
            if ((s.startedAt ?? '').isNotEmpty) s.startedAt!,
            'Reps: ${s.totalReps}',
          ].join(' • ');
          return SizedBox(
            height: 60,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () => setState(() => _selected = s),
      child: Row(
        children: [
                  CircleAvatar(
                    backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.12),
                    child: Icon(Icons.fitness_center, color: Theme.of(context).colorScheme.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                        Text(s.exerciseType.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w600)),
                        const SizedBox(height: 2),
                        Text(subtitle, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
              ],
            ),
          ),
                  const Icon(Icons.chevron_right),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSessionDetail(ExerciseSession session) {
    return FutureBuilder<List<ExerciseRepFeedback>>(
      future: context.read<AppDatabase>().listRepFeedbacks(session.id),
      builder: (context, snapshot) {
        final reps = snapshot.data ?? const [];
        final rawScores = _repScoresFrom(reps);
        final scores = _normalizeScores01(rawScores);
        final avg = _avg(scores);
        final yMax = 1.0;
        final displayReps = session.totalReps == 0 ? scores.length : session.totalReps;
        return Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceVariant,
                    borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text('Reps: $displayReps', style: const TextStyle(fontWeight: FontWeight.w600)),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceVariant,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text('Avg score: ${avg.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: Card(
                  elevation: 3,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: scores.isEmpty
                        ? const Center(child: Text('No rep scores recorded'))
                        : LineChart(
                            LineChartData(
                              minY: 0,
                              maxY: yMax,
                              lineBarsData: [
                                LineChartBarData(
                                  spots: [for (int j = 0; j < scores.length; j++) FlSpot((j + 1).toDouble(), scores[j])],
                                  isCurved: true,
                                  color: Theme.of(context).colorScheme.secondary,
                                  barWidth: 3,
                                  dotData: FlDotData(
                                    show: true,
                                    getDotPainter: (s, p, b, i) {
                                      return FlDotCirclePainter(
                                        radius: 3.5,
                                        color: Theme.of(context).colorScheme.secondary,
                                        strokeWidth: 1.5,
                                        strokeColor: Theme.of(context).colorScheme.onSecondaryContainer.withOpacity(0.3),
                                      );
                                    },
                ),
              ),
            ],
                              titlesData: FlTitlesData(
                                leftTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    reservedSize: 36,
                                    interval: 0.2,
                                    getTitlesWidget: (v, _) => Text(v.toStringAsFixed(1)),
                                  ),
                                ),
                                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                bottomTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    reservedSize: 20,
                                    interval: 1,
                                    getTitlesWidget: (v, _) {
                                      final i = v.toInt();
                                      if (i <= 0) return const SizedBox.shrink();
                                      return Text('R$i', style: const TextStyle(fontSize: 10));
                                    },
                                  ),
                                ),
                              ),
                              gridData: const FlGridData(show: true),
                              borderData: FlBorderData(
                                show: true,
                                border: const Border(
                                  left: BorderSide(color: Colors.black12),
                                  bottom: BorderSide(color: Colors.black12),
                                ),
                              ),
                            ),
                          ),
                  ),
              ),
            ),
          ],
          ),
        );
      },
    );
  }

  List<double> _normalizeScores01(List<double> scores) {
    if (scores.isEmpty) return scores;
    // If scores look like 0-10, normalize to 0-1
    final maxVal = scores.reduce((a, b) => a > b ? a : b);
    if (maxVal > 1.0 && maxVal <= 10.0) {
      return scores.map((s) => (s / 10.0).clamp(0.0, 1.0)).toList();
    }
    // If already 0-1 (or mixed), clamp to [0,1]
    return scores.map((s) => s.clamp(0.0, 1.0)).toList();
  }

  List<double> _repScoresFrom(List<ExerciseRepFeedback> reps) {
    final out = <double>[];
    for (final r in reps) {
      final v = _extractScore(r.extraJson);
      if (v != null) out.add(v);
    }
    return out;
  }

  double _avg(List<double> scores) => scores.isEmpty ? 0.0 : scores.reduce((a, b) => a + b) / scores.length;

  double? _extractScore(String? extraJson) {
    if (extraJson == null || extraJson.isEmpty) return null;
    try {
      final map = jsonDecode(extraJson);
      final val = map['score'];
      if (val is num) return val.toDouble();
    } catch (_) {
      final m = RegExp(r"[-+]?[0-9]*\.?[0-9]+").firstMatch(extraJson);
      if (m != null) return double.tryParse(m.group(0)!);
    }
    return null;
  }
}


