import 'package:flutter/material.dart';

/// Categories Management Screen
class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Categories'),
        actions: [
          IconButton(
            onPressed: () {
              // Add new category
            },
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: ListView.builder(
        itemCount: 9, // Default categories
        itemBuilder: (context, index) {
          return _buildCategoryTile(
            name: _categoryNames[index],
            color: _categoryColors[index],
            icon: _categoryIcons[index],
            isDefault: true,
          );
        },
      ),
    );
  }

  Widget _buildCategoryTile({
    required String name,
    required String color,
    required String icon,
    required bool isDefault,
  }) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: Color(int.parse(color.replaceAll('#', '0x'))),
        child: Icon(
          _getIconData(icon),
          color: Colors.white,
          size: 20,
        ),
      ),
      title: Text(name),
      trailing: isDefault
          ? const Chip(
              label: Text('Default', style: TextStyle(fontSize: 10)),
              padding: EdgeInsets.zero,
              visualDensity: VisualDensity.compact,
            )
          : IconButton(
              onPressed: () {},
              icon: const Icon(Icons.delete_outline),
            ),
      onTap: () {
        // Edit category
      },
    );
  }

  IconData _getIconData(String iconName) {
    // Map icon names to actual IconData
    switch (iconName) {
      case 'restaurant':
        return Icons.restaurant;
      case 'car':
        return Icons.directions_car;
      case 'shopping_bag':
        return Icons.shopping_bag;
      case 'movie':
        return Icons.movie;
      case 'bolt':
        return Icons.bolt;
      case 'medical_services':
        return Icons.medical_services;
      case 'flight':
        return Icons.flight;
      case 'description':
        return Icons.description;
      case 'more_horiz':
        return Icons.more_horiz;
      default:
        return Icons.category;
    }
  }

  static const List<String> _categoryNames = [
    'Food & Dining',
    'Transportation',
    'Shopping',
    'Entertainment',
    'Utilities',
    'Healthcare',
    'Travel',
    'Office Supplies',
    'Miscellaneous',
  ];

  static const List<String> _categoryColors = [
    '#FF6B6B',
    '#4ECDC4',
    '#45B7D1',
    '#96CEB4',
    '#FFEAA7',
    '#DDA0DD',
    '#F8B500',
    '#B19CD9',
    '#9CA3AF',
  ];

  static const List<String> _categoryIcons = [
    'restaurant',
    'car',
    'shopping_bag',
    'movie',
    'bolt',
    'medical_services',
    'flight',
    'description',
    'more_horiz',
  ];
}
