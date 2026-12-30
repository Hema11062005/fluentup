
import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../services/progress_service.dart';

class SpeakingAnalyticsScreen extends StatefulWidget {
  const SpeakingAnalyticsScreen({super.key});

  @override
  State<SpeakingAnalyticsScreen> createState() =>
      _SpeakingAnalyticsScreenState();
}

class _SpeakingAnalyticsScreenState
    extends State<SpeakingAnalyticsScreen> {
  late Future<ProgressSummary> _progressFuture;

  @override
  void initState() {
    super.initState();
    _loadProgress();
  }

  void _loadProgress() {
    _progressFuture = ProgressService.getTodayProgress();
  }

  Future<void> _refresh() async {
    setState(_loadProgress);
    await _progressFuture;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Speaking Analytics'),
        backgroundColor: AppTheme.background,
        elevation: 0,
      ),
      body: FutureBuilder<ProgressSummary>(
        future: _progressFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                color: AppTheme.secondary,
              ),
            );
          }

          if (snapshot.hasError || !snapshot.hasData) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.analytics_outlined,
                    size: 48,
                    color: AppTheme.textSecondary,
                  ),
                  const SizedBox(height: 12),
                  const Text('Unable to load speaking analytics.'),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: _refresh,
                    child: const Text('Try Again'),
                  ),
                ],
              ),
            );
          }

          final progress = snapshot.data!;

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _buildHeader(),
                const SizedBox(height: 22),
                _buildStatCard(
                  title: 'Words Learned Today',
                  value: '${progress.wordsLearned}',
                  icon: Icons.menu_book_rounded,
                ),
                _buildStatCard(
                  title: 'Daily Goal',
                  value: '${progress.wordsLearned} / ${progress.dailyGoal}',
                  icon: Icons.flag_rounded,
                ),
                _buildStatCard(
                  title: 'Current Learning Streak',
                  value: '${progress.currentStreak} days',
                  icon: Icons.local_fire_department_rounded,
                ),
                _buildStatCard(
                  title: 'Activities Completed',
                  value: '${progress.activitiesCompleted}',
                  icon: Icons.check_circle_rounded,
                ),
                const SizedBox(height: 20),
                _buildGoalProgress(progress),
                const SizedBox(height: 20),
                _buildSpeakingTip(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            AppTheme.primary,
            AppTheme.secondary,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.analytics_rounded,
            color: Colors.white,
            size: 38,
          ),
          SizedBox(height: 14),
          Text(
            'Your Learning Progress',
            style: TextStyle(
              color: Colors.white,
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 7),
          Text(
            'Review your daily learning activity and stay consistent.',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 13,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 13),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 9,
        ),
        leading: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppTheme.secondary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(
            icon,
            color: AppTheme.secondary,
          ),
        ),
        title: Text(
          title,
          style: const TextStyle(
            color: AppTheme.textSecondary,
            fontSize: 13,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(
            value,
            style: const TextStyle(
              color: AppTheme.primary,
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGoalProgress(ProgressSummary progress) {
    final percentage =
        progress.progressPercentage.clamp(0.0, 1.0).toDouble();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(19),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Daily Goal Progress',
              style: TextStyle(
                color: AppTheme.primary,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 15),
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: LinearProgressIndicator(
                value: percentage,
                minHeight: 10,
                backgroundColor: AppTheme.border,
                color: AppTheme.secondary,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '${(percentage * 100).round()}% completed',
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSpeakingTip() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.secondary.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.lightbulb_outline_rounded,
            color: AppTheme.secondary,
            size: 28,
          ),
          SizedBox(height: 10),
          Text(
            'Daily Speaking Tip',
            style: TextStyle(
              color: AppTheme.primary,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 7),
          Text(
            'Speak in English for at least five minutes every day. '
            'Focus on clear pronunciation, natural pauses and complete sentences.',
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 13,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

