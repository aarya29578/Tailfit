import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../core/constants/app_constants.dart';
import '../models/user_model.dart';
import '../providers/auth_provider.dart';
import '../widgets/custom_card.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    // Load full Firestore profile on open
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AuthProvider>().loadUserProfile();
    });
  }

  void _showEditDialog(BuildContext context, UserModel user) {
    final nameCtrl = TextEditingController(text: user.name ?? '');
    final phoneCtrl = TextEditingController(text: user.phoneNumber ?? '');

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Edit Profile'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Full Name',
                  prefixIcon: Icon(Icons.person_outline),
                ),
              ),
              const SizedBox(height: AppConstants.spacingL),
              TextField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Phone Number',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.pop(ctx);
                final updated = user.copyWith(
                  name: nameCtrl.text.trim().isEmpty
                      ? null
                      : nameCtrl.text.trim(),
                  phoneNumber: phoneCtrl.text.trim().isEmpty
                      ? null
                      : phoneCtrl.text.trim(),
                );
                await context.read<AuthProvider>().updateProfile(updated);
                if (context.mounted) {
                  final err = context.read<AuthProvider>().error;
                  if (err != null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(err),
                        backgroundColor: AppTheme.error,
                      ),
                    );
                    context.read<AuthProvider>().clearError();
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Profile updated successfully'),
                        backgroundColor: AppTheme.success,
                      ),
                    );
                  }
                }
              },
              child: const Text(
                'Save',
                style: TextStyle(color: AppTheme.primaryBlue),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        actions: [
          Consumer<AuthProvider>(
            builder: (context, auth, _) {
              if (auth.isProfileLoading) return const SizedBox.shrink();
              final user = auth.user;
              if (user == null) return const SizedBox.shrink();
              return IconButton(
                icon: const Icon(Icons.edit_outlined),
                tooltip: 'Edit Profile',
                onPressed: () => _showEditDialog(context, user),
              );
            },
          ),
        ],
      ),
      body: Consumer<AuthProvider>(
        builder: (context, auth, _) {
          if (auth.isProfileLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          final user = auth.user;
          if (user == null) {
            return const Center(
              child: Text(
                'No profile data found.',
                style: TextStyle(color: AppTheme.textGray),
              ),
            );
          }

          final String displayName =
              (user.name?.isNotEmpty == true) ? user.name! : 'No name set';
          final String displayEmail = user.email;
          final String displayPhone = (user.phoneNumber?.isNotEmpty == true)
              ? user.phoneNumber!
              : 'Not provided';

          String memberSince;
          try {
            final dt = user.createdAt;
            memberSince = '${_monthName(dt.month)} ${dt.day}, ${dt.year}';
          } catch (_) {
            memberSince = 'Unknown';
          }

          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppConstants.spacingXL),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Avatar + Name
                  Center(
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
                          style: AppTheme.bodyMedium.copyWith(
                            color: AppTheme.textGray,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppConstants.spacingXXL),

                  // Profile details
                  Text('Profile Details', style: AppTheme.h3),
                  const SizedBox(height: AppConstants.spacingL),
                  CustomCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        _ProfileRow(
                          icon: Icons.person_outline,
                          label: 'Full Name',
                          value: displayName,
                        ),
                        const Divider(height: 1),
                        _ProfileRow(
                          icon: Icons.email_outlined,
                          label: 'Email',
                          value: displayEmail,
                        ),
                        const Divider(height: 1),
                        _ProfileRow(
                          icon: Icons.phone_outlined,
                          label: 'Phone',
                          value: displayPhone,
                        ),
                        const Divider(height: 1),
                        _ProfileRow(
                          icon: Icons.calendar_today_outlined,
                          label: 'Member Since',
                          value: memberSince,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppConstants.spacingXXL),

                  // Edit button
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Edit Profile'),
                      onPressed: () => _showEditDialog(context, user),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  static String _monthName(int month) {
    const months = [
      '',
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return months[month];
  }
}

class _ProfileRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _ProfileRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.spacingL,
        vertical: AppConstants.spacingM,
      ),
      child: Row(
        children: [
          Icon(icon, size: AppConstants.iconM, color: AppTheme.primaryBlue),
          const SizedBox(width: AppConstants.spacingL),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTheme.bodySmall.copyWith(
                    color: AppTheme.textGray,
                  ),
                ),
                const SizedBox(height: 2),
                Text(value, style: AppTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
