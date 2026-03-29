
import 'package:flutter/material.dart';

class ShopPage extends StatelessWidget {
  const ShopPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Shop')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          _ShopCard(
            title: 'Premium Rooms',
            subtitle: 'Access exclusive rooms',
          ),
          _ShopCard(
            title: 'Upgrade Plan',
            subtitle: 'Unlock extra features',
          ),
          _ShopCard(
            title: 'Buy Coins',
            subtitle: 'Coming soon',
          ),
        ],
      ),
    );
  }
}

class _ShopCard extends StatelessWidget {
  final String title;
  final String subtitle;
  const _ShopCard({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: () {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('$title (coming soon)')),
          );
        },
      ),
    );
  }
}
