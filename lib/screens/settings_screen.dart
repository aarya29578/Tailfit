import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/theme/app_theme.dart';
import '../core/constants/app_constants.dart';
import '../widgets/custom_card.dart';
import '../services/api_service.dart';
import '../providers/auth_provider.dart';
import '../providers/settings_provider.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String backendUrl = "";

  @override
  void initState() {
    super.initState();
    _loadBackendUrl();
  }

  Future<void> _loadBackendUrl() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      backendUrl = prefs.getString("api_base_url") ?? "";
    });
  }

  void _editBackendUrl() {
    final controller = TextEditingController(text: backendUrl);

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Set Backend Base URL'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              hintText: 'http://192.168.x.x:8000',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("Cancel"),
            ),
            TextButton(
              onPressed: () async {
                String newUrl = controller.text.trim();
                await ApiService.setBaseUrl(newUrl);

                setState(() => backendUrl = newUrl);

                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Backend URL Updated")),
                );
              },
              child: const Text(
                "Save",
                style: TextStyle(color: AppTheme.primaryBlue),
              ),
            ),
          ],
        );
      },
    );
  }

  // ── Preference pickers ────────────────────────────────────────────────────
  String _languageLabel(String code) {
    switch (code) {
      case 'hi': return 'Hindi';
      case 'es': return 'Spanish';
      case 'fr': return 'French';
      case 'ar': return 'Arabic';
      default:   return 'English';
    }
  }

  Future<void> _pickUnit(SettingsProvider s) async {
    final pick = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(title: Text('Measurement Units', style: TextStyle(fontWeight: FontWeight.bold))),
            const Divider(height: 1),
            RadioListTile(
              title: const Text('Centimeters (cm)'),
              value: 'cm',
              groupValue: s.unit,
              onChanged: (v) => Navigator.pop(ctx, v),
            ),
            RadioListTile(
              title: const Text('Inches'),
              value: 'inches',
              groupValue: s.unit,
              onChanged: (v) => Navigator.pop(ctx, v),
            ),
          ],
        ),
      ),
    );
    if (pick != null) await s.setUnit(pick);
  }

  Future<void> _pickLanguage(SettingsProvider s) async {
    const languages = {'en': 'English', 'hi': 'Hindi', 'es': 'Spanish', 'fr': 'French', 'ar': 'Arabic'};
    final pick = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(title: Text('Language', style: TextStyle(fontWeight: FontWeight.bold))),
            const Divider(height: 1),
            ...languages.entries.map((e) => RadioListTile(
              title: Text(e.value),
              value: e.key,
              groupValue: s.language,
              onChanged: (v) => Navigator.pop(ctx, v),
            )),
          ],
        ),
      ),
    );
    if (pick != null) await s.setLanguage(pick);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile & Settings'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppConstants.spacingXL),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Profile Section
              Consumer<AuthProvider>(
                builder: (context, auth, _) {
                  final user = auth.user;
                  final displayName = (user?.name?.isNotEmpty == true)
                      ? user!.name!
                      : 'No name set';
                  final displayEmail = user?.email ?? '';
                  return Center(
                    child: Column(
                      children: [
                        Container(
                          width: 100,
                          height: 100,
                          decoration: BoxDecoration(
                            color: AppTheme.primaryBlue.withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.person,
                            size: 50,
                            color: AppTheme.primaryBlue,
                          ),
                        ),
                        const SizedBox(height: AppConstants.spacingL),
                        Text(displayName, style: AppTheme.h2),
                        const SizedBox(height: AppConstants.spacingXS),
                        Text(
                          displayEmail,
                          style: AppTheme.bodyMedium,
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: AppConstants.spacingXXL),

              // Preferences Section
              Text('Preferences', style: AppTheme.h3),
              const SizedBox(height: AppConstants.spacingL),
              Consumer<SettingsProvider>(
                builder: (ctx, settings, _) => CustomCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      _SettingsOption(
                        icon: Icons.straighten,
                        title: 'Measurement Units',
                        subtitle: settings.unit == 'inches' ? 'Inches' : 'Centimeters (cm)',
                        onTap: () => _pickUnit(settings),
                      ),
                      const Divider(height: 1),
                      _SettingsOption(
                        icon: Icons.language,
                        title: 'Language',
                        subtitle: _languageLabel(settings.language),
                        onTap: () => _pickLanguage(settings),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryBlue.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(AppConstants.radiusM),
                          ),
                          child: const Icon(
                            Icons.notifications_outlined,
                            color: AppTheme.primaryBlue,
                          ),
                        ),
                        title: const Text('Notifications'),
                        subtitle: Text(settings.notifications ? 'Enabled' : 'Disabled'),
                        trailing: Switch(
                          value: settings.notifications,
                          activeColor: AppTheme.primaryBlue,
                          onChanged: (v) => settings.setNotifications(v),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppConstants.spacingXL),

              // Data Section
              Text('Data & Privacy', style: AppTheme.h3),
              const SizedBox(height: AppConstants.spacingL),
              CustomCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    _SettingsOption(
                      icon: Icons.download,
                      title: 'Export Data',
                      subtitle: 'Download your measurements',
                      onTap: () {},
                    ),
                    const Divider(height: 1),

                    // 🔥 Our New Backend URL Option
                    _SettingsOption(
                      icon: Icons.cloud_outlined,
                      title: 'Backend Base URL',
                      subtitle: backendUrl.isEmpty
                          ? "Using default (10.0.2.2)"
                          : backendUrl,
                      onTap: _editBackendUrl,
                    ),

                    const Divider(height: 1),
                    _SettingsOption(
                      icon: Icons.privacy_tip_outlined,
                      title: 'Privacy Policy',
                      subtitle: 'Read our privacy policy',
                      onTap: () {},
                    ),
                    const Divider(height: 1),
                    _SettingsOption(
                      icon: Icons.description_outlined,
                      title: 'Terms of Service',
                      subtitle: 'Read terms and conditions',
                      onTap: () {},
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppConstants.spacingXL),

              // Account Section
              Text('Account', style: AppTheme.h3),
              const SizedBox(height: AppConstants.spacingL),
              CustomCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    _SettingsOption(
                      icon: Icons.edit,
                      title: 'Edit Profile',
                      subtitle: 'Update your information',
                      onTap: () {
                        Navigator.pushNamed(context, '/profile');
                      },
                    ),
                    const Divider(height: 1),
                    _SettingsOption(
                      icon: Icons.lock_outline,
                      title: 'Change Password',
                      subtitle: 'Update your password',
                      onTap: () {},
                    ),
                    const Divider(height: 1),
                    _SettingsOption(
                      icon: Icons.delete_outline,
                      title: 'Delete Account',
                      subtitle: 'Permanently delete your account',
                      titleColor: AppTheme.error,
                      onTap: () {
                        _showDeleteDialog(context);
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppConstants.spacingXXL),

              // Sign Out Button
              SizedBox(
                width: double.infinity,
                height: 56,
                child: OutlinedButton(
                  onPressed: () async {
                    await context.read<AuthProvider>().signOut();
                    if (context.mounted) {
                      Navigator.pushNamedAndRemoveUntil(
                        context,
                        '/login',
                        (route) => false,
                      );
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.error,
                    side: const BorderSide(color: AppTheme.error, width: 2),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppConstants.radiusM,
                      ),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.logout),
                      const SizedBox(width: AppConstants.spacingS),
                      Text(
                        'Sign Out',
                        style: AppTheme.button.copyWith(
                          color: AppTheme.error,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppConstants.spacingL),
              Center(
                child: Text(
                  'Version 1.0.0',
                  style: AppTheme.bodySmall,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDeleteDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Account'),
        content: const Text(
          'Are you sure you want to delete your account? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              // TODO: Implement delete logic
            },
            child: const Text(
              'Delete',
              style: TextStyle(color: AppTheme.error),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsOption extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color? titleColor;

  const _SettingsOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.titleColor,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(
        icon,
        color: titleColor ?? AppTheme.primaryBlue,
      ),
      title: Text(
        title,
        style: AppTheme.bodyLarge.copyWith(
          color: titleColor,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: AppTheme.bodyMedium,
      ),
      trailing: const Icon(
        Icons.arrow_forward_ios,
        size: 16,
        color: AppTheme.textGray,
      ),
      onTap: onTap,
    );
  }
}
