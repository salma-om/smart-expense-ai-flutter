import 'package:flutter/material.dart';

import '../data/categories.dart';
import '../models/expense.dart';

class ExpenseTile extends StatelessWidget {
  final Expense expense;

  const ExpenseTile({super.key, required this.expense});

  static const _months = [
    'janv.',
    'févr.',
    'mars',
    'avr.',
    'mai',
    'juin',
    'juil.',
    'août',
    'sept.',
    'oct.',
    'nov.',
    'déc.',
  ];

  @override
  Widget build(BuildContext context) {
    final d = expense.date;
    final shortDate = '${d.day} ${_months[d.month - 1]}';
    final amount = expense.amountMad.toStringAsFixed(2).replaceAll('.', ',');

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      leading: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: const Color(0xFFEEF0FB),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(categoryIcon(expense.category), color: Colors.indigo),
      ),
      title: Text(
        expense.description,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      subtitle: Text(
        expense.category,
        style: const TextStyle(fontSize: 12, color: Colors.indigo),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$amount MAD',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(
                shortDate,
                style: const TextStyle(fontSize: 11, color: Colors.indigo),
              ),
            ],
          ),
          const SizedBox(width: 4),
          const Icon(Icons.chevron_right, color: Colors.grey),
        ],
      ),
    );
  }
}
