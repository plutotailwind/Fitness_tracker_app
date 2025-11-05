import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:drift/drift.dart' as drift;
import 'package:intl/intl.dart';
import '../providers/auth_provider.dart';
import '../services/db/app_database.dart';

class RewardsScreen extends StatefulWidget {
  const RewardsScreen({super.key});

  @override
  State<RewardsScreen> createState() => _RewardsScreenState();
}

class _RewardsScreenState extends State<RewardsScreen> {
  bool _loading = true;
  List<FitnessChallenge> _completed = const [];
  List<WalletTransaction> _coinRewards = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final auth = context.read<AuthProvider>();
    final db = context.read<AppDatabase>();
    final user = auth.currentUser;
    if (user == null) {
      setState(() {
        _completed = const [];
        _coinRewards = const [];
        _loading = false;
      });
      return;
    }
    final list = await db.getChallengesForUser(user.id);
    final rewardsTx = await (db.select(db.walletTransactions)
          ..where((t) => t.userId.equals(user.id) & t.type.equals('challenge_reward'))
          ..orderBy([(t) => drift.OrderingTerm.desc(t.timestamp)])).get();
    setState(() {
      _completed = list.where((c) => (c.status ?? 'pending').toLowerCase() == 'completed').toList();
      _coinRewards = rewardsTx;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Badges'),
        actions: [
          IconButton(onPressed: _loading ? null : _load, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : (_completed.isEmpty
              ? const _EmptyBadges()
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      // Badges grid
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                          childAspectRatio: 1.1,
                        ),
                        itemCount: _completed.length,
                        itemBuilder: (context, i) => _BadgeCard(challenge: _completed[i]),
                      ),
                      const SizedBox(height: 24),
                      if (_coinRewards.isNotEmpty) ...[
                        const _SectionHeader(title: 'Coin Rewards'),
                        const SizedBox(height: 8),
                        for (final tx in _coinRewards) _RewardTile(tx: tx),
                      ],
                    ],
                  ),
                )),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.card_giftcard, color: Colors.amber),
        const SizedBox(width: 8),
        Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
      ],
    );
  }
}

class _RewardTile extends StatelessWidget {
  const _RewardTile({required this.tx});
  final WalletTransaction tx;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.amber.withOpacity(0.15),
          child: const Icon(Icons.emoji_events, color: Colors.amber),
        ),
        title: Text(tx.description?.isNotEmpty == true ? tx.description! : 'Challenge reward'),
        subtitle: Text(DateFormat('MMM dd, yyyy - HH:mm').format(tx.timestamp)),
        trailing: Text('+ 🪙 ${tx.amountCoins}', style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
      ),
    );
  }
}

class _BadgeCard extends StatelessWidget {
  const _BadgeCard({required this.challenge});

  final FitnessChallenge challenge;

  @override
  Widget build(BuildContext context) {
    final endStr = DateFormat('MMM dd, yyyy').format(challenge.endDate);
    final pastel = _pastelFor(challenge.id);
    final pastelBorder = _pastelBorderFor(pastel);
    return Container(
      decoration: BoxDecoration(
        color: pastel,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: pastelBorder),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 6, offset: const Offset(0, 3)),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.amber.withOpacity(0.18),
                    border: Border.all(color: Colors.amber.withOpacity(0.4)),
                  ),
                  child: const Icon(Icons.emoji_events, color: Colors.amber, size: 18),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    challenge.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                ),
              ],
            ),
            const Spacer(),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.green.withOpacity(0.45)),
                  ),
                  child: const Text('COMPLETED', style: TextStyle(color: Colors.green, fontWeight: FontWeight.w600, fontSize: 10)),
                ),
                const Spacer(),
                Text('Earned $endStr', style: TextStyle(color: Colors.grey[700], fontSize: 11)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _pastelFor(int id) {
    final colors = <Color>[
      const Color(0xFFFFF3E0), // pastel orange
      const Color(0xFFE8F5E9), // pastel green
      const Color(0xFFE3F2FD), // pastel blue
      const Color(0xFFFFEBEE), // pastel red
      const Color(0xFFF3E5F5), // pastel purple
      const Color(0xFFE0F2F1), // pastel teal
    ];
    return colors[id % colors.length];
  }

  Color _pastelBorderFor(Color base) {
    return Color.alphaBlend(Colors.black.withOpacity(0.06), base);
  }
}

class _EmptyBadges extends StatelessWidget {
  const _EmptyBadges();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.emoji_events_outlined, size: 72, color: Colors.grey[400]),
          const SizedBox(height: 12),
          Text('No badges yet', style: TextStyle(color: Colors.grey[600])),
          const SizedBox(height: 6),
          Text('Complete a challenge to earn a badge', style: TextStyle(color: Colors.grey[500], fontSize: 12)),
        ],
      ),
    );
  }
}
