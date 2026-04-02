import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class PersonListTile extends StatelessWidget {
  final String name;
  final double balance;
  final DateTime? lastTransactionDate;
  final VoidCallback onTap;

  const PersonListTile({
    super.key,
    required this.name,
    required this.balance,
    this.lastTransactionDate,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isPositive = balance >= 0;
    final balanceColor = isPositive ? Colors.green : Colors.red;
    final balancePrefix = isPositive ? '+ ₹' : '- ₹';
    final displayBalance = balance.abs().toStringAsFixed(2);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      elevation: 2,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: theme.colorScheme.primaryContainer,
          child: Text(
            name.isNotEmpty ? name[0].toUpperCase() : '?',
            style: TextStyle(
              color: theme.colorScheme.onPrimaryContainer,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(
          name,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),
        subtitle: lastTransactionDate != null
            ? Text(
                'शेवटचा: ${DateFormat('dd MMM yyyy').format(lastTransactionDate!)}',
                style: TextStyle(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontSize: 12,
                ),
              )
            : null,
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '$balancePrefix$displayBalance',
              style: TextStyle(
                color: balanceColor,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            Text(
              // Positive = received, Negative = given
              isPositive ? 'येणे' : 'देणे',
              style: TextStyle(
                color: theme.colorScheme.onSurfaceVariant,
                fontSize: 11,
              ),
            ),
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}
