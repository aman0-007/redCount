import 'package:flutter/material.dart';

/// Logo and name, for the coloured pages before signing in.
class BrandHeader extends StatelessWidget {
  const BrandHeader({super.key});

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 64,
            backgroundColor: Colors.white,
            child: Image.asset('assets/blood_drop.png', height: 92),
          ),
          const SizedBox(height: 16),
          const Text(
            'Blood Help',
            style: TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.bold,
            ),
          ),
          const Text(
            'Together we save people',
            style: TextStyle(color: Colors.white, fontSize: 16),
          ),
        ],
      );
}
