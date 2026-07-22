import 'package:flutter/material.dart';

/// Placeholder widget for receipt list
class ReceiptListWidget extends StatelessWidget {
  final int limit;

  const ReceiptListWidget({super.key, this.limit = 10});

  @override
  Widget build(BuildContext context) {
    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          return ListTile(
            title: Text('Receipt ${index + 1}'),
            subtitle: const Text('\$0.00 • Date'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              // Navigate to detail
            },
          );
        },
        childCount: limit,
      ),
    );
  }
}
