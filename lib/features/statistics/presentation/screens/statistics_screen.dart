import 'package:flutter/material.dart';

import '../../../../core/widgets/placeholder_screen.dart';

class StatisticsScreen extends StatelessWidget {
  const StatisticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderScreen(
      title: 'Statistics',
      message: 'Charts and insights will be available in a later milestone.',
      icon: Icons.insights_outlined,
    );
  }
}
