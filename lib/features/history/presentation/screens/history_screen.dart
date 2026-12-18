import 'package:flutter/material.dart';

import '../../../../core/widgets/placeholder_screen.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderScreen(
      title: 'History',
      message: 'Your habit history will be available in a later milestone.',
      icon: Icons.calendar_month_outlined,
    );
  }
}
