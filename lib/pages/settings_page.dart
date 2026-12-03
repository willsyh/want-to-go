import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import 'profile_page.dart';
import 'budget_insights_page.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({
    super.key,
    required this.onThemeChanged,
    required this.currentThemeMode,
  });

  final void Function(ThemeMode) onThemeChanged;
  final ThemeMode currentThemeMode;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _isLoading = true;
  String _fullName = '';
  String _username = '';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    try {
      final profile = await AuthService.getUserProfile();

      if (mounted) {
        final fullName = profile['full_name'] as String? ?? 'Traveler';
        final username = profile['username'] as String? ?? '';

        setState(() {
          _fullName = fullName.trim().isEmpty ? 'Traveler' : fullName.trim();
          _username = username;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Settings load error: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _logout() async {
    try {
      await AuthService.signOut();
      if (mounted) {
        Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Failed to logout. Please try again.'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _loadData,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
                  children: [
                    Text(
                      'Settings',
                      style: textTheme.headlineLarge?.copyWith(fontSize: 28),
                    ),
                    const SizedBox(height: 24),

                    _SettingsSection(
                      title: 'Profile',
                      isDark: isDark,
                      child: Material(
                        color: Colors.transparent,
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: AppColors.primary,
                            child: Icon(Icons.person_outline_rounded, color: Colors.white),
                          ),
                          title: Text(_fullName),
                          subtitle: Text('@$_username'),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          contentPadding: EdgeInsets.zero,
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const ProfilePage(),
                              ),
                            );
                            _loadData();
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    _SettingsSection(
                      title: 'Appearance',
                      isDark: isDark,
                      child: Column(
                        children: [
                          _ThemeOption(
                            icon: Icons.light_mode_rounded,
                            label: 'Light Mode',
                            value: ThemeMode.light,
                            groupValue: widget.currentThemeMode,
                            onChanged: widget.onThemeChanged,
                          ),
                          const SizedBox(height: 8),
                          _ThemeOption(
                            icon: Icons.dark_mode_rounded,
                            label: 'Dark Mode',
                            value: ThemeMode.dark,
                            groupValue: widget.currentThemeMode,
                            onChanged: widget.onThemeChanged,
                          ),
                          const SizedBox(height: 8),
                          _ThemeOption(
                            icon: Icons.settings_brightness_rounded,
                            label: 'System Default',
                            value: ThemeMode.system,
                            groupValue: widget.currentThemeMode,
                            onChanged: widget.onThemeChanged,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    _SettingsSection(
                      title: 'Budget Insights',
                      isDark: isDark,
                      child: Material(
                        color: Colors.transparent,
                        child: ListTile(
                          leading: Container(
                            height: 44,
                            width: 44,
                            decoration: BoxDecoration(
                              color: AppColors.primary.withAlpha(28),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(Icons.insights_rounded, color: AppColors.primary),
                          ),
                          title: const Text('View Budget Insights'),
                          subtitle: const Text('Monthly, yearly, average budget & chart'),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          contentPadding: EdgeInsets.zero,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const BudgetInsightsPage(),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    _SettingsSection(
                      title: 'Partner Settings',
                      isDark: isDark,
                      child: Material(
                        color: Colors.transparent,
                        child: ListTile(
                          leading: const Icon(Icons.people_outline_rounded),
                          title: const Text('Partner'),
                          subtitle: const Text('Coming in Sprint 2'),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          contentPadding: EdgeInsets.zero,
                          enabled: false,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    _SettingsSection(
                      title: 'About',
                      isDark: isDark,
                      child: Column(
                        children: [
                          _SettingsTile(
                            icon: Icons.info_outline_rounded,
                            title: 'Want To Go',
                            subtitle: 'Version 1.0.0',
                            isDark: isDark,
                          ),
                          _SettingsTile(
                            icon: Icons.code_rounded,
                            title: 'Built with Flutter',
                            subtitle: 'Material 3',
                            isDark: isDark,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    OutlinedButton.icon(
                      onPressed: _logout,
                      icon: const Icon(Icons.logout_rounded),
                      label: const Text('Logout'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Theme.of(context).colorScheme.error,
                        side: BorderSide(
                          color: Theme.of(context).colorScheme.error,
                        ),
                        minimumSize: const Size(double.infinity, 52),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _ThemeOption extends StatelessWidget {
  const _ThemeOption({
    required this.icon,
    required this.label,
    required this.value,
    required this.groupValue,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final ThemeMode value;
  final ThemeMode groupValue;
  final void Function(ThemeMode) onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isSelected = value == groupValue;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => onChanged(value),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          child: Row(
            children: [
              Icon(
                icon,
                color: isSelected ? AppColors.primary : AppColors.textSecondaryLight,
                size: 22,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  style: textTheme.titleMedium?.copyWith(
                    color: isSelected ? AppColors.primary : null,
                  ),
                ),
              ),
              Radio<ThemeMode>(
                value: value,
                groupValue: groupValue,
                activeColor: AppColors.primary,
                onChanged: (v) {
                  if (v != null) onChanged(v);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({
    required this.title,
    required this.isDark,
    required this.child,
  });

  final String title;
  final bool isDark;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: textTheme.titleMedium?.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isDark,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary, size: 20),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(subtitle, style: textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
