
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/theme/app_theme.dart';
import '../../models/user_preferences.dart';
import '../../services/notification_service.dart';

class SettingsScreen extends StatefulWidget {
  final UserPreferences preferences;
  final Future<void> Function(UserPreferences) onSavePreferences;

  const SettingsScreen({
    super.key,
    required this.preferences,
    required this.onSavePreferences,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const String _languageKey = 'fluentup_language';
  static const String _learningModeKey = 'fluentup_learning_mode';

  String _learningMode = 'beginner';
  String _languageCode = 'ta';

  int _dailyGoal = 10;
  int _studyMinutes = 10;

  TimeOfDay _reminderTime = const TimeOfDay(hour: 19, minute: 0);

  bool _notificationsEnabled = true;
  bool _soundEnabled = true;

  bool _isLoading = true;
  bool _isSaving = false;
  bool _isUpdatingNotifications = false;
  bool _isSavingReminderTime = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final reminder = await NotificationService.getReminderTime();

      if (!mounted) return;

      setState(() {
        _learningMode =
            prefs.getString(_learningModeKey) ??
            widget.preferences.learningMode;

        _languageCode =
            prefs.getString(_languageKey) ??
            widget.preferences.languageCode;

        _dailyGoal = (prefs.getInt('daily_goal') ?? 10).clamp(5, 30);
        _studyMinutes =
            (prefs.getInt('daily_study_minutes') ?? 10).clamp(10, 30);

        _notificationsEnabled = kIsWeb
            ? false
            : prefs.getBool('notifications_enabled') ?? true;

        _soundEnabled = prefs.getBool('sound_enabled') ?? true;

        _reminderTime = TimeOfDay(
          hour: reminder.hour,
          minute: reminder.minute,
        );

        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Settings loading error: $e');

      if (!mounted) return;

      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveLearningPreferences() async {
    if (_isSaving) return;

    setState(() => _isSaving = true);

    try {
      final prefs = await SharedPreferences.getInstance();

      await prefs.setString(_languageKey, _languageCode);
      await prefs.setString(_learningModeKey, _learningMode);
      await prefs.setInt('daily_goal', _dailyGoal);
      await prefs.setInt('daily_study_minutes', _studyMinutes);

      final updated = UserPreferences(
        languageCode: _languageCode,
        learningMode: _learningMode,
      );

      await widget.onSavePreferences(updated);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Learning preferences saved successfully.'),
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to save preferences: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _selectReminderTime() async {
    if (kIsWeb || _isSavingReminderTime) return;

    final selected = await showTimePicker(
      context: context,
      initialTime: _reminderTime,
      helpText: 'Choose your daily learning reminder',
    );

    if (selected == null || !mounted) return;

    setState(() => _isSavingReminderTime = true);

    try {
      await NotificationService.setReminderTime(
        hour: selected.hour,
        minute: selected.minute,
      );

      if (!mounted) return;

      setState(() => _reminderTime = selected);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Reminder time set to ${selected.format(context)}.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to set reminder time: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isSavingReminderTime = false);
      }
    }
  }

  Future<void> _updateNotifications(bool enabled) async {
    if (kIsWeb || _isUpdatingNotifications) return;

    setState(() => _isUpdatingNotifications = true);

    try {
      await NotificationService.setNotificationsEnabled(enabled);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('notifications_enabled', enabled);

      if (!mounted) return;

      setState(() => _notificationsEnabled = enabled);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            enabled
                ? 'Notification permission is unavailable.'
                : 'Unable to update notification settings.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isUpdatingNotifications = false);
      }
    }
  }

  Future<void> _updateSound(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('sound_enabled', enabled);

    if (!mounted) return;

    setState(() => _soundEnabled = enabled);
  }

  Future<void> _updateDailyGoal(double value) async {
    final goal = value.round();

    setState(() => _dailyGoal = goal);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('daily_goal', goal);
  }

  Future<void> _updateStudyMinutes(double value) async {
    final minutes = value.round();

    setState(() => _studyMinutes = minutes);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('daily_study_minutes', minutes);
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 12),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.bold,
          color: AppTheme.primary,
        ),
      ),
    );
  }

  Widget _settingsCard(Widget child) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.border),
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: AppTheme.background,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _sectionTitle('Learning Preferences'),
                _settingsCard(
                  Column(
                    children: [
                      DropdownButtonFormField<String>(
                        initialValue: _learningMode,
                        decoration: const InputDecoration(
                          labelText: 'Learning Level',
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'beginner',
                            child: Text('Beginner'),
                          ),
                          DropdownMenuItem(
                            value: 'advanced',
                            child: Text('Advanced'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _learningMode = value);
                          }
                        },
                      ),
                      const SizedBox(height: 18),
                      DropdownButtonFormField<String>(
                        initialValue: _languageCode,
                        decoration: const InputDecoration(
                          labelText: 'Native Language',
                        ),
                        items: const [
                          DropdownMenuItem(value: 'ta', child: Text('Tamil')),
                          DropdownMenuItem(value: 'hi', child: Text('Hindi')),
                          DropdownMenuItem(value: 'te', child: Text('Telugu')),
                          DropdownMenuItem(value: 'ml', child: Text('Malayalam')),
                          DropdownMenuItem(value: 'kn', child: Text('Kannada')),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _languageCode = value);
                          }
                        },
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _isSaving
                              ? null
                              : _saveLearningPreferences,
                          icon: _isSaving
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.save),
                          label: Text(
                            _isSaving ? 'Saving...' : 'Save Preferences',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                _sectionTitle('Daily Learning Goals'),
                _settingsCard(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Daily vocabulary: $_dailyGoal words',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Slider(
                        value: _dailyGoal.toDouble(),
                        min: 5,
                        max: 30,
                        divisions: 5,
                        label: '$_dailyGoal',
                        activeColor: AppTheme.secondary,
                        onChanged: (value) {
                          setState(() => _dailyGoal = value.round());
                        },
                        onChangeEnd: _updateDailyGoal,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Daily study time: $_studyMinutes minutes',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Slider(
                        value: _studyMinutes.toDouble(),
                        min: 10,
                        max: 30,
                        divisions: 4,
                        label: '$_studyMinutes minutes',
                        activeColor: AppTheme.secondary,
                        onChanged: (value) {
                          setState(() => _studyMinutes = value.round());
                        },
                        onChangeEnd: _updateStudyMinutes,
                      ),
                    ],
                  ),
                ),

                _sectionTitle('Notifications and Sound'),
                _settingsCard(
                  Column(
                    children: [
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Daily Notifications'),
                        subtitle: Text(
                          kIsWeb
                              ? 'Available on Android'
                              : _notificationsEnabled
                                  ? 'Reminder at ${_reminderTime.format(context)}'
                                  : 'Reminders disabled',
                        ),
                        value: _notificationsEnabled,
                        activeThumbColor: AppTheme.secondary,
                        onChanged: kIsWeb || _isUpdatingNotifications
                            ? null
                            : _updateNotifications,
                      ),
                      if (!kIsWeb) ...[
                        const Divider(),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(
                            Icons.access_time,
                            color: AppTheme.secondary,
                          ),
                          title: const Text('Reminder Time'),
                          subtitle: Text(_reminderTime.format(context)),
                          trailing: _isSavingReminderTime
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.edit),
                          onTap: _isSavingReminderTime
                              ? null
                              : _selectReminderTime,
                        ),
                      ],
                      const Divider(),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Sound Effects'),
                        subtitle: const Text('Save your sound preference'),
                        value: _soundEnabled,
                        activeThumbColor: AppTheme.secondary,
                        onChanged: _updateSound,
                      ),
                    ],
                  ),
                ),

                _sectionTitle('About'),
                _settingsCard(
                  const Column(
                    children: [
                      ListTile(
                        leading: Icon(Icons.school),
                        title: Text('FluentUp'),
                        subtitle: Text(
                          'English Vocabulary and Speaking Practice',
                        ),
                      ),
                      Divider(),
                      ListTile(
                        leading: Icon(Icons.info_outline),
                        title: Text('Version'),
                        subtitle: Text('1.0.0'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 30),
                const Center(
                  child: Text(
                    'Learn Every Day. Speak With Confidence.',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
