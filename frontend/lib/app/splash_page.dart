import 'package:flutter/material.dart';

import '../features/auth/presentation/brand_header.dart';

class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: BrandHeader()));
}
