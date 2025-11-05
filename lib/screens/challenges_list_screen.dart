import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/db/app_database.dart';
import '../providers/auth_provider.dart';
import 'create_challenge_screen.dart';

class ChallengesListScreen extends StatefulWidget {
  const ChallengesListScreen({super.key});

  @override
  State<ChallengesListScreen> createState() => _ChallengesListScreenState();
}

class _ChallengesListScreenState extends State<ChallengesListScreen> {
  bool _loading = true;
  List<FitnessChallenge> _challenges = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final auth = context.read<AuthProvider>();
    final db = context.read<AppDatabase>();
    final user = auth.currentUser;
    if (user == null) {
      setState(() {
        _loading = false;
        _challenges = const [];
      });
      return;
    }
    final items = await db.getChallengesForUser(user.id);
    setState(() {
      _loading = false;
      _challenges = items;
    });
  }

  Widget _buildChallengeCard(FitnessChallenge c) {
    final startStr = DateFormat('MMM dd, yyyy').format(c.startDate);
    final endStr = DateFormat('MMM dd, yyyy').format(c.endDate);
    final status = (c.status ?? 'pending').toLowerCase();
    Color chipColor;
    String chipText;
    switch (status) {
      case 'ongoing':
        chipColor = Colors.orange;
        chipText = 'ONGOING';
        break;
      case 'completed':
        chipColor = Colors.green;
        chipText = 'COMPLETED';
        break;
      default:
        chipColor = Colors.grey;
        chipText = 'PENDING';
    }
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.blue,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    c.type.toUpperCase(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: chipColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: chipColor.withOpacity(0.5)),
                  ),
                  child: Text(chipText, style: TextStyle(color: chipColor, fontWeight: FontWeight.w600, fontSize: 11)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              c.title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              c.description,
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 14,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.calendar_today, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                  '$startStr - $endStr',
                  style: TextStyle(color: Colors.grey[600], fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.monetization_on, size: 16, color: Colors.amber),
                const SizedBox(width: 4),
                Text('Entry: 🪙 ${c.entryCoins}', style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                const Spacer(),
                if (status == 'pending')
                  OutlinedButton.icon(
                    onPressed: () async {
                      final db = context.read<AppDatabase>();
                      await db.startChallenge(c.id);
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Challenge started')));
                      _load();
                    },
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Start'),
                  )
                else if (status == 'ongoing')
                  FilledButton.icon(
                    onPressed: () async {
                      final db = context.read<AppDatabase>();
                      await db.completeChallenge(challengeId: c.id);
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Challenge completed! +${(c.entryCoins * 1.5).round()} 🪙')));
                      _load();
                    },
                    icon: const Icon(Icons.flag),
                    label: const Text('Finish'),
                  )
                else
                  const SizedBox.shrink(),
              ],
            ),
            if (status == 'completed') ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.amber.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.amber.withOpacity(0.4)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.emoji_events, color: Colors.amber),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Badge earned: '+c.title,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Challenges'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : (_challenges.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.flag_outlined, size: 64, color: Colors.grey[400]),
                      const SizedBox(height: 16),
                      Text('No challenges yet', style: TextStyle(color: Colors.grey[600], fontSize: 18)),
                      const SizedBox(height: 8),
                      Text('Create your first personal challenge', style: TextStyle(color: Colors.grey[500])),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    itemCount: _challenges.length,
                    itemBuilder: (context, i) => _buildChallengeCard(_challenges[i]),
                  ),
                )),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const CreateChallengeScreen(),
            ),
          );
          if (mounted) _load();
        },
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
    );
  }
} 