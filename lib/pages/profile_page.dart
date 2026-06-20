import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  bool _isLoading = true;
  bool _isSaving = false;
  bool _isEditingName = false;
  bool _isEditingUsername = false;
  bool _isSavingUsername = false;
  String? _errorMessage;

  final _fullNameController = TextEditingController();
  final _usernameController = TextEditingController();
  String _gender = '';
  String _email = '';
  String _fullName = '';
  String _username = '';
  DateTime? _usernameChangedAt;
  int _usernameChangeCount = 0;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _usernameController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final profile = await AuthService.getUserProfile();
      if (mounted) {
        final fullName = profile['full_name'] as String? ?? '';
        final email = profile['email'] as String?;
        final gender = profile['gender'] as String?;
        final username = profile['username'] as String? ?? '';
        final changedAtStr = profile['username_changed_at'] as String?;
        final changeCount = profile['username_change_count'] as int? ?? 0;
        final normalizedGender = gender?.trim() ?? '';

        setState(() {
          _fullName = fullName.trim().isEmpty ? 'Traveler' : fullName.trim();
          _fullNameController.text = _fullName;
          _username = username;
          _usernameController.text = _username;
          _usernameChangeCount = changeCount;
          if (changedAtStr != null) {
            _usernameChangedAt = DateTime.tryParse(changedAtStr);
          }
          _gender = normalizedGender.isEmpty ? 'Not set' : normalizedGender;
          _email = email ?? AuthService.currentUser?.email ?? '';
          _isEditingName = false;
          _isEditingUsername = false;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Failed to load profile. Please try again.';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _saveProfile() async {
    final newName = _fullNameController.text.trim();
    if (newName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Full name cannot be empty')),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      await AuthService.updateProfile(fullName: newName);
      if (mounted) {
        setState(() {
          _fullName = newName;
          _isEditingName = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile updated successfully'),
            backgroundColor: Color(0xFF2E7D32),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Failed to update profile'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _saveUsername() async {
    final newUsername = _usernameController.text.trim();
    if (newUsername == _username) {
      setState(() => _isEditingUsername = false);
      return;
    }

    if (!RegExp(r'^[a-z0-9_]{4,20}$').hasMatch(newUsername)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Username must be 4-20 chars, containing only lowercase letters, numbers, and underscores.'),
        ),
      );
      return;
    }

    setState(() => _isSavingUsername = true);

    try {
      final isAvailable = await AuthService.isUsernameAvailable(newUsername);
      if (!isAvailable) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Username is already taken.')),
          );
        }
        return;
      }

      await AuthService.updateUsername(
        username: newUsername,
        currentChangeCount: _usernameChangeCount,
      );
      if (mounted) {
        setState(() {
          _username = newUsername;
          _usernameChangedAt = DateTime.now().toUtc();
          _usernameChangeCount++;
          _isEditingUsername = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Username updated successfully'),
            backgroundColor: Color(0xFF2E7D32),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Failed to update username'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSavingUsername = false);
      }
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

    bool canChangeUsername = true;
    DateTime? nextChangeDate;
    if (_usernameChangeCount > 0 && _usernameChangedAt != null) {
      // 6 months approximation (180 days)
      nextChangeDate = _usernameChangedAt!.add(const Duration(days: 180));
      if (DateTime.now().isBefore(nextChangeDate)) {
        canChangeUsername = false;
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(_errorMessage!, style: textTheme.bodyLarge),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _loadProfile,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : SingleChildScrollView(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color:
                              isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color:
                                isDark ? AppColors.borderDark : AppColors.borderLight,
                          ),
                        ),
                        child: Column(
                          children: [
                            CircleAvatar(
                              radius: 48,
                              backgroundColor: AppColors.primary.withAlpha(28),
                              child: const Icon(
                                Icons.person_outline_rounded,
                                size: 48,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(height: 18),
                            Text(
                              _fullName,
                              textAlign: TextAlign.center,
                              style:
                                  textTheme.headlineLarge?.copyWith(fontSize: 24),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '@$_username',
                              textAlign: TextAlign.center,
                              style: textTheme.titleMedium?.copyWith(
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _email.isEmpty ? 'No email available' : _email,
                              textAlign: TextAlign.center,
                              style: textTheme.bodyMedium,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _gender.isEmpty
                                  ? 'Gender: Not set'
                                  : 'Gender: $_gender',
                              textAlign: TextAlign.center,
                              style: textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color:
                              isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color:
                                isDark ? AppColors.borderDark : AppColors.borderLight,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Edit Full Name',
                                    style: textTheme.titleMedium?.copyWith(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                TextButton.icon(
                                  onPressed: _isSaving
                                      ? null
                                      : () {
                                          setState(() {
                                            _isEditingName = true;
                                          });
                                        },
                                  icon: const Icon(Icons.edit_outlined),
                                  label: const Text('Edit'),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _fullNameController,
                              enabled: _isEditingName && !_isSaving,
                              style: textTheme.titleMedium,
                              decoration: const InputDecoration(
                                labelText: 'Full Name',
                                prefixIcon: Icon(Icons.person_outline_rounded),
                              ),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: _isSaving || !_isEditingName
                                  ? null
                                  : _saveProfile,
                              child: _isSaving
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Text('Save'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isDark ? AppColors.borderDark : AppColors.borderLight,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Edit Username',
                                    style: textTheme.titleMedium?.copyWith(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                if (canChangeUsername)
                                  TextButton.icon(
                                    onPressed: _isSavingUsername
                                        ? null
                                        : () {
                                            setState(() {
                                              _isEditingUsername = true;
                                            });
                                          },
                                    icon: const Icon(Icons.edit_outlined),
                                    label: const Text('Edit'),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _usernameController,
                              enabled: _isEditingUsername && !_isSavingUsername,
                              style: textTheme.titleMedium,
                              decoration: const InputDecoration(
                                labelText: 'Username',
                                prefixText: '@',
                                prefixIcon: Icon(Icons.alternate_email),
                              ),
                            ),
                            if (!canChangeUsername && nextChangeDate != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  'You can change your username again on ${nextChangeDate!.toLocal().toString().split(' ')[0]}.',
                                  style: textTheme.bodySmall?.copyWith(
                                      color: Theme.of(context).colorScheme.error),
                                ),
                              ),
                            if (_isEditingUsername) ...[
                              const SizedBox(height: 16),
                              ElevatedButton(
                                onPressed: _isSavingUsername ? null : _saveUsername,
                                child: _isSavingUsername
                                    ? const SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Text('Save Username'),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      _ProfileInfoTile(
                        icon: Icons.email_outlined,
                        label: 'Email',
                        value: _email.isEmpty ? 'No email available' : _email,
                      ),
                      const SizedBox(height: 12),
                      _ProfileInfoTile(
                        icon: Icons.people_outline_rounded,
                        label: 'Gender',
                        value: _gender.isEmpty ? 'Not set' : _gender,
                      ),
                      const SizedBox(height: 32),
                      OutlinedButton.icon(
                        onPressed: _logout,
                        icon: const Icon(Icons.logout_rounded),
                        label: const Text('Logout'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Theme.of(context).colorScheme.error,
                          side: BorderSide(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }
}

class _ProfileInfoTile extends StatelessWidget {
  const _ProfileInfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: textTheme.bodyMedium),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: textTheme.titleMedium,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
