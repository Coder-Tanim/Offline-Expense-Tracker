import 'package:flutter/material.dart';

/// Export Screen - export receipts to CSV, PDF, or JSON
class ExportScreen extends StatelessWidget {
  const ExportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Export Report'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Date range selection
            const Text(
              'Select Date Range',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {},
                    icon: const Icon(Icons.calendar_today),
                    label: const Text('Start Date'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {},
                    icon: const Icon(Icons.calendar_today),
                    label: const Text('End Date'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),
            
            // Format selection
            const Text(
              'Select Format',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            
            _buildFormatOption(
              icon: Icons.insert_drive_file,
              title: 'CSV',
              description: 'Comma-separated values for spreadsheets',
              onTap: () {},
            ),
            const Divider(),
            
            _buildFormatOption(
              icon: Icons.picture_as_pdf,
              title: 'PDF',
              description: 'Formatted report document',
              onTap: () {},
            ),
            const Divider(),
            
            _buildFormatOption(
              icon: Icons.data_object,
              title: 'JSON',
              description: 'Full data backup in JSON format',
              onTap: () {},
            ),
            
            const Spacer(),
            
            // Tax report option
            SwitchListTile(
              title: const Text('Tax Report Mode'),
              subtitle: const Text('Include tax breakdown by year'),
              value: false,
              onChanged: (value) {},
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFormatOption({
    required IconData icon,
    required String title,
    required String description,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, size: 32),
      title: Text(title),
      subtitle: Text(description),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}
