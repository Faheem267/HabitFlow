import 'package:flutter/material.dart';

import '../../../../core/widgets/placeholder_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderScreen(
      title: 'Settings',
      message:
          'Personalization options will be available in a later milestone.',
      icon: Icons.settings_outlined,
    );
  }
}
