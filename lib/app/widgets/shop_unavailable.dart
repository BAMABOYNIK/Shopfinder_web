import 'package:flutter/material.dart';

class ShopUnavailable extends StatelessWidget {
  const ShopUnavailable({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Shop unavailable')),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Your shop details are unavailable. Return to the dashboard '
            'and reopen your shop.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
