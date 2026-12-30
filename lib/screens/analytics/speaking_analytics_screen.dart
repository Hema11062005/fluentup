
import 'package:flutter/material.dart';

import '../../services/progress_service.dart';

class SpeakingAnalyticsScreen extends StatefulWidget {
  const SpeakingAnalyticsScreen({super.key});

  @override
  State<SpeakingAnalyticsScreen> createState() =>
      _SpeakingAnalyticsScreenState();
}

class _SpeakingAnalyticsScreenState
    extends State<SpeakingAnalyticsScreen> {
  late Future<SpeakingAnalyticsSummary> _analyticsFuture;
  late Future<List<SpeakingDailyAnalytics>> _weeklyFuture;

  @override
  void initState() {
    super.initState();
    _loadAnalytics();
  }

  void _loadAnalytics() {
    _analyticsFuture = ProgressService.getSpeakingAnalytics();
    _weeklyFuture =
        ProgressService.getLast7DaysSpeakingAnalytics();
  }

  Future<void> _refreshAnalytics() async {
    setState(_loadAnalytics);

    await Future.wait([
      _analyticsFuture,
      _weeklyFuture,
    ]);
  }

  String _formatDuration(int seconds) {
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    final remainingSeconds = seconds % 60;

    if (hours > 0) {
      return '${hours}h ${minutes}m';
    }

    if (minutes > 0) {
      return '${minutes}m ${remainingSeconds}s';
    }

    return '${remainingSeconds}s';
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: color.withValues(alpha: 0.12),
              child: Icon(icon, color: color),
            ),
            const SizedBox(height: 14),
            Text(
              value,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(
        top: 24,
        bottom: 12,
      ),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildWeeklyAnalytics(
    List<SpeakingDailyAnalytics> weekly,
  ) {
    final totalSessions = weekly.fold<int>(
      0,
      (sum, day) => sum + day.sessions,
    );

    final totalWords = weekly.fold<int>(
      0,
      (sum, day) => sum + day.words,
    );

    final totalDuration = weekly.fold<int>(
      0,
      (sum, day) => sum + day.durationSeconds,
    );

    final maxWords = weekly.fold<int>(
      0,
      (maximum, day) =>
          day.words > maximum ? day.words : maximum,
    );

    return Column(
      children: [
        Card(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Words spoken each day',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Your speaking activity over the last 7 days',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 24),

                SizedBox(
                  height: 160,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: weekly.map((day) {
                      final barHeight = maxWords == 0
                          ? 0.0
                          : (day.words / maxWords) * 110;

                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 3,
                          ),
                          child: Column(
                            mainAxisAlignment:
                                MainAxisAlignment.end,
                            children: [
                              Text(
                                '${day.words}',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Container(
                                height: barHeight < 4
                                    ? 4
                                    : barHeight,
                                decoration: BoxDecoration(
                                  color: day.words > 0
                                      ? Colors.teal
                                      : Colors.grey.shade300,
                                  borderRadius:
                                      BorderRadius.circular(6),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                day.dayLabel,
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),

                if (totalWords == 0) ...[
                  const SizedBox(height: 12),
                  const Center(
                    child: Text(
                      'Complete a speaking session to see your chart.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),

        const SizedBox(height: 12),

        Card(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                _buildTodayRow(
                  Icons.mic,
                  'Weekly sessions',
                  '$totalSessions',
                ),
                const Divider(height: 24),
                _buildTodayRow(
                  Icons.text_fields,
                  'Weekly words spoken',
                  '$totalWords',
                ),
                const Divider(height: 24),
                _buildTodayRow(
                  Icons.timer,
                  'Weekly speaking time',
                  _formatDuration(totalDuration),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAnalyticsContent(
    SpeakingAnalyticsSummary analytics,
    List<SpeakingDailyAnalytics> weekly,
  ) {
    final hasSessions = analytics.totalSessions > 0;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Track your speaking journey and see how your confidence '
          'and practice are progressing.',
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey,
          ),
        ),

        _buildSectionTitle('Overall Performance'),

        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.15,
          children: [
            _buildStatCard(
              title: 'Speaking Sessions',
              value: '${analytics.totalSessions}',
              subtitle: 'Total completed sessions',
              icon: Icons.mic,
              color: Colors.blue,
            ),
            _buildStatCard(
              title: 'Words Spoken',
              value: '${analytics.totalWords}',
              subtitle: 'Total spoken words',
              icon: Icons.text_fields,
              color: Colors.deepPurple,
            ),
            _buildStatCard(
              title: 'Speaking Time',
              value: _formatDuration(
                analytics.totalDurationSeconds,
              ),
              subtitle: 'Total practice duration',
              icon: Icons.timer,
              color: Colors.orange,
            ),
            _buildStatCard(
              title: 'Average WPM',
              value: analytics.averageWordsPerMinute
                  .toStringAsFixed(1),
              subtitle: 'Words per minute',
              icon: Icons.speed,
              color: Colors.teal,
            ),
          ],
        ),

        _buildSectionTitle("Today's Performance"),

        Card(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                _buildTodayRow(
                  Icons.mic,
                  'Sessions completed',
                  '${analytics.todaySessions}',
                ),
                const Divider(height: 24),
                _buildTodayRow(
                  Icons.text_fields,
                  'Words spoken',
                  '${analytics.todayWords}',
                ),
                const Divider(height: 24),
                _buildTodayRow(
                  Icons.timer,
                  'Speaking duration',
                  _formatDuration(
                    analytics.todayDurationSeconds,
                  ),
                ),
                const Divider(height: 24),
                _buildTodayRow(
                  Icons.speed,
                  'Speaking speed',
                  '${analytics.todayWordsPerMinute.toStringAsFixed(1)} WPM',
                ),
              ],
            ),
          ),
        ),

        _buildSectionTitle('7-Day Speaking Activity'),

        _buildWeeklyAnalytics(weekly),

        _buildSectionTitle('Your Progress'),

        Card(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: hasSessions
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Keep practising every day!',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'You have completed '
                        '${analytics.totalSessions} speaking sessions '
                        'and spoken ${analytics.totalWords} words.',
                        style: const TextStyle(
                          color: Colors.grey,
                          height: 1.5,
                        ),
                      ),
                    ],
                  )
                : const Column(
                    children: [
                      Icon(
                        Icons.record_voice_over,
                        size: 42,
                        color: Colors.teal,
                      ),
                      SizedBox(height: 12),
                      Text(
                        'Your speaking journey starts here!',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Complete a speaking practice session '
                        'to see your analytics here.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
          ),
        ),

        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildTodayRow(
    IconData icon,
    String label,
    String value,
  ) {
    return Row(
      children: [
        Icon(icon, color: Colors.teal),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 14),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Speaking Analytics'),
        centerTitle: true,
      ),
      body: FutureBuilder<SpeakingAnalyticsSummary>(
        future: _analyticsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError || snapshot.data == null) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.error_outline,
                    size: 42,
                    color: Colors.red,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Unable to load speaking analytics.',
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () {
                      setState(_loadAnalytics);
                    },
                    child: const Text('Try Again'),
                  ),
                ],
              ),
            );
          }

          return FutureBuilder<List<SpeakingDailyAnalytics>>(
            future: _weeklyFuture,
            builder: (context, weeklySnapshot) {
              if (weeklySnapshot.connectionState ==
                  ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              if (weeklySnapshot.hasError ||
                  weeklySnapshot.data == null) {
                return Center(
                  child: ElevatedButton(
                    onPressed: () {
                      setState(_loadAnalytics);
                    },
                    child: const Text('Try Again'),
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: _refreshAnalytics,
                child: _buildAnalyticsContent(
                  snapshot.data!,
                  weeklySnapshot.data!,
                ),
              );
            },
          );
        },
      ),
    );
  }
}
