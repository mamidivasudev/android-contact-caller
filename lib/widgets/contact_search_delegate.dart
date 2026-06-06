import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/contact_data.dart';

class ContactSearchDelegate extends SearchDelegate<String> {
  final List<ContactData> contacts;
  ContactSearchDelegate(this.contacts);

  @override
  List<Widget>? buildActions(BuildContext context) => [
    IconButton(icon: const Icon(Icons.clear), onPressed: () => query = '')
  ];

  @override
  Widget? buildLeading(BuildContext context) =>
      IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => close(context, ''));

  @override
  Widget buildResults(BuildContext context) {
    final results = contacts
        .where((c) =>
    c.name.toLowerCase().contains(query.toLowerCase()) || c.phone.contains(query))
        .toList();
    return _buildList(results, context);
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    final suggestions = contacts
        .where((c) =>
    c.name.toLowerCase().contains(query.toLowerCase()) || c.phone.contains(query))
        .toList();
    return _buildList(suggestions, context);
  }

  Widget _buildList(List<ContactData> items, BuildContext context) {
    Widget _buildCopyRow(String label, String value) {
      return Row(
        children: [
          Expanded(
            child: Text(
              '$label: $value',
              style: TextStyle(fontSize: 14),
            ),
          ),
          IconButton(
            icon: Icon(Icons.copy, size: 18, color: Colors.grey[700]),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: value));
            },
          ),
        ],
      );
    }

    return ListView.builder(
      itemCount: items.length,
      itemBuilder: (ctx, i) => ListTile(
        title: Text(items[i].name),
        subtitle: Text(items[i].phone),
        onTap: () {
          close(context, '');
          Future.delayed(const Duration(milliseconds: 50), () {
            showDialog(
              context: ctx,
              builder: (context) {
                return AlertDialog(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  title: Row(
                    children: [
                      Icon(Icons.person, color: Colors.blue),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          items[i].name,
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildCopyRow('Phone', items[i].phone),
                      SizedBox(height: 8),
                      _buildCopyRow('ID', items[i].registeredId ?? ''),
                      SizedBox(height: 8),
                      _buildCopyRow('Password', items[i].registeredPassword ?? ''),
                    ],
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Close'),
                    ),
                  ],
                );
              },
            );
          });
        },
      ),
    );
  }
}
