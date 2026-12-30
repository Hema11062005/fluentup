
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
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

    _learningMode = widget.preferences.learningMode;
    _languageCode = widget.preferences.languageCode;

    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final reminderTime =
          await NotificationService.getReminderTime();

      if (!mounted) return;

      setState(() {
        _learningMode =
            prefs.getString(_learningModeKey) ??
            widget.preferences.learningMode;

        _languageCode =
            prefs.getString(_languageKey) ??
            widget.preferences.languageCode;

        _dailyGoal = prefs.getInt('daily_goal') ?? 10;

        _notificationsEnabled = kIsWeb
            ? false
            : prefs.getBool('notifications_enabled') ?? true;

        _soundEnabled = prefs.getBool('sound_enabled') ?? true;

        _reminderTime = TimeOfDay(
          hour: reminderTime.hour,
          minute: reminderTime.minute,
        );

        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading settings: $e');

      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _saveLearningPreferences() async {
    if (_isSaving) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final updatedPreferences = UserPreferences(
        languageCode: _languageCode,
        learningMode: _learningMode,
      );

      await widget.onSavePreferences(updatedPreferences);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Learning preferences updated successfully.'),
          behavior: SnackBarBehavior.floating,
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to save preferences: $e'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _saveInt(String key, int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(key, value);
  }

  Future<void> _saveBool(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }

  String _formatReminderTime(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';

    return '$hour:$minute $period';
  }

  Future<void> _selectReminderTime() async {
    if (kIsWeb || _isSavingReminderTime) return;

    final selectedTime = await showTimePicker(
      context: context,
      initialTime: _reminderTime,
      helpText: 'Select daily reminder time',
      initialEntryMode: TimePickerEntryMode.dial,
    );

    if (selectedTime == null || !mounted) return;

    setState(() {
      _isSavingReminderTime = true;
    });

    try {
      await NotificationService.setReminderTime(
        hour: selectedTime.hour,
        minute: selectedTime.minute,
      );

      if (!mounted) return;

      setState(() {
        _reminderTime = selectedTime;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Daily reminder set to ${_formatReminderTime(selectedTime)}.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to update reminder time: $e'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSavingReminderTime = false;
        });
      }
    }
  }

  Future<void> _updateNotifications(bool enabled) async {
    if (kIsWeb || _isUpdatingNotifications) return;

    setState(() {
      _isUpdatingNotifications = true;
    });

    try {
      await NotificationService.setNotificationsEnabled(enabled);

      await _saveBool('notifications_enabled', enabled);

      if (!mounted) return;

      setState(() {
        _notificationsEnabled = enabled;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            enabled
                ? 'Daily ${_formatReminderTime(_reminderTime)} learning reminder enabled!'
                : 'Learning reminders disabled.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      debugPrint('Notification setting error: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            enabled
                ? 'Unable to enable notifications. Please check permission.'
                : 'Unable to disable notifications: $e',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isUpdatingNotifications = false;
        });
      }
    }
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 12),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: AppTheme.primary,
        ),
      ),
    );
  }

  Widget _settingsCard({required Widget child}) {
    return Material(
      color: AppTheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: AppTheme.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: double.infinity,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: child,
        ),
      ),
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
          ? const Center(
              child: CircularProgressIndicator(
                color: AppTheme.secondary,
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _sectionTitle('Learning Preferences'),

                _settingsCard(
                  child: Column(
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
                          if (value == null) return;

                          setState(() {
                            _learningMode = value;
                          });
                        },
                      ),

                      const SizedBox(height: 18),

                      DropdownButtonFormField<String>(
                        initialValue: _languageCode,
                        decoration: const InputDecoration(
                          labelText: 'Native Language',
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'ta',
                            child: Text('Tamil'),
                          ),
                          DropdownMenuItem(
                            value: 'hi',
                            child: Text('Hindi'),
                          ),
                          DropdownMenuItem(
                            value: 'te',
                            child: Text('Telugu'),
                          ),
                          DropdownMenuItem(
                            value: 'ml',
                            child: Text('Malayalam'),
                          ),
                          DropdownMenuItem(
                            value: 'kn',
                            child: Text('Kannada'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value == null) return;

                          setState(() {
                            _languageCode = value;
                          });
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
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.save_rounded),
                          label: Text(
                            _isSaving
                                ? 'Saving...'
                                : 'Save Learning Preferences',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                _sectionTitle('Daily Learning Goal'),

                _settingsCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$_dailyGoal words per day',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.primary,
                        ),
                      ),
                      Slider(
                        value: _dailyGoal.toDouble(),
                        min: 5,
                        max: 30,
                        divisions: 5,
                        activeColor: AppTheme.secondary,
                        label: '$_dailyGoal',
                        onChanged: (value) {
                          setState(() {
                            _dailyGoal = value.round();
                          });
                        },
                        onChangeEnd: (value) {
                          _saveInt('daily_goal', value.round());
                        },
                      ),
                    ],
                  ),
                ),

                _sectionTitle('App Preferences'),

                _settingsCard(
                  child: Column(
                    children: [
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Notifications'),
                        subtitle: Text(
                          kIsWeb
                              ? 'Available on Android devices'
                              : _isUpdatingNotifications
                                  ? 'Updating notification settings...'
                                  : _notificationsEnabled
                                      ? 'Daily reminder at ${_formatReminderTime(_reminderTime)}'
                                      : 'Daily learning reminders are disabled',
                        ),
                        value: _notificationsEnabled,
                        activeThumbColor: AppTheme.secondary,
                        onChanged: (kIsWeb || _isUpdatingNotifications)
                            ? null
                            : _updateNotifications,
                      ),

                      if (!kIsWeb) ...[
                        const Divider(),

                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(
                            Icons.access_time_rounded,
                            color: AppTheme.secondary,
                          ),
                          title: const Text('Reminder Time'),
                          subtitle: Text(
                            _formatReminderTime(_reminderTime),
                          ),
                          trailing: _isSavingReminderTime
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.edit_rounded),
                          enabled: !_isSavingReminderTime,
                          onTap: _selectReminderTime,
                        ),
                      ],

                      const Divider(),

                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Sound Effects'),
                        subtitle: const Text(
                          'Enable learning sound preferences',
                        ),
                        value: _soundEnabled,
                        activeThumbColor: AppTheme.secondary,
                        onChanged: (value) async {
                          setState(() {
                            _soundEnabled = value;
                          });

                          await _saveBool('sound_enabled', value);
                        },
                      ),
                    ],
                  ),
                ),

                _sectionTitle('About FluentUp'),

                _settingsCard(
                  child: const Column(
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          Icons.school_rounded,
                          color: AppTheme.secondary,
                        ),
                        title: Text('FluentUp'),
                        subtitle: Text(
                          'English Vocabulary & Speaking Practice',
                        ),
                      ),

                      Divider(),

                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          Icons.info_outline,
                          color: AppTheme.secondary,
                        ),
                        title: Text('App Version'),
                        subtitle: Text('Version 1.0.0'),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 30),

                const Center(
                  child: Text(
                    'Learn Every Day. Speak With Confidence.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ),

                const SizedBox(height: 20),
              ],
            ),
    );
  }
}
