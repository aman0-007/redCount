import 'package:flutter/material.dart';

class BrandHeader extends StatelessWidget {
  const BrandHeader({super.key});

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset('assets/blood_drop.png'),
          const SizedBox(height: 5),
          const Text(
            'Blood Help',
            style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
          ),
          const Text(
            'Together WE SAVE People',
            style: TextStyle(fontStyle: FontStyle.italic),
          ),
        ],
      );
}
