import 'package:flutter/material.dart';

import '../theme.dart';

class Section extends StatelessWidget {
  final String title;
  const Section(this.title, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8, top: 4),
        child: Text(title,
            style: const TextStyle(
                color: AppColors.subtext,
                fontWeight: FontWeight.w600,
                fontSize: 13)),
      );
}
