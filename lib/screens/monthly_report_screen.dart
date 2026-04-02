import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../services/app_provider.dart';
import '../widgets/month_selector.dart';
import '../widgets/monthly_summary_card.dart';
import '../widgets/person_monthly_tile.dart';
import '../widgets/transaction_list_tile.dart';

class MonthlyReportScreen extends StatelessWidget {
  const MonthlyReportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Consumer<AppProvider>(
      builder: (context, provider, child) {
        final summaries = provider.getMonthlyPersonSummaries();
        final totalReceived = provider.getMonthlyTotalReceived();
        final totalGiven = provider.getMonthlyTotalGiven();
        final netBalance = provider.getMonthlyNetBalance();
        final filterDate = provider.selectedFilterDate;
        final hasDateFilter = filterDate != null;

        return Column(
          children: [
            // Month Selector with Delete Button
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Row(
                children: [
                  Expanded(
                    child: MonthSelector(
                      month: provider.selectedMonth,
                      year: provider.selectedYear,
                      onPreviousMonth: provider.goToPreviousMonth,
                      onNextMonth: provider.goToNextMonth,
                    ),
                  ),
                  if (summaries.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: () => _showDeleteConfirmation(context),
                      icon: const Icon(Icons.delete_forever),
                      tooltip: 'मासिक अहवाल हटवा',
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.red.withValues(alpha: 0.1),
                        foregroundColor: Colors.red,
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Date Filter Row
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => _selectFilterDate(context, provider),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: hasDateFilter
                              ? theme.colorScheme.primaryContainer
                              : theme.colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(8),
                          border: hasDateFilter
                              ? Border.all(
                                  color: theme.colorScheme.primary,
                                  width: 1.5,
                                )
                              : null,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.filter_list,
                              size: 20,
                              color: hasDateFilter
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                hasDateFilter
                                    ? DateFormat('dd MMMM yyyy')
                                        .format(filterDate)
                                    : 'तारखेनुसार फिल्टर करा',
                                style: TextStyle(
                                  color: hasDateFilter
                                      ? theme.colorScheme.primary
                                      : theme.colorScheme.onSurfaceVariant,
                                  fontWeight: hasDateFilter
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                              ),
                            ),
                            if (hasDateFilter)
                              GestureDetector(
                                onTap: () => provider.clearFilterDate(),
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.primary
                                        .withValues(alpha: 0.1),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.close,
                                    size: 16,
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Summary Card
            MonthlySummaryCard(
              totalReceived: totalReceived,
              totalGiven: totalGiven,
              netBalance: netBalance,
            ),

            // Person Breakdown Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'व्यक्तीनिहाय तपशील',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '${summaries.length} व्यक्ती',
                    style: TextStyle(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 8),

            // Person List or Empty State
            Expanded(
              child: summaries.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            hasDateFilter
                                ? Icons.event_busy
                                : Icons.calendar_today,
                            size: 60,
                            color: theme.colorScheme.onSurfaceVariant
                                .withValues(alpha: 0.5),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            hasDateFilter
                                ? 'निवडलेल्या तारखेला कोणतेही व्यवहार नाहीत'
                                : 'या महिन्यात कोणतेही व्यवहार नाहीत',
                            style: TextStyle(
                              fontSize: 16,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            hasDateFilter
                                ? 'तारीख फिल्टर साफ करण्यासाठी "×" टॅप करा'
                                : 'अहवाल पाहण्यासाठी व्यवहार जोडा',
                            style: TextStyle(
                              fontSize: 12,
                              color: theme.colorScheme.onSurfaceVariant
                                  .withValues(alpha: 0.7),
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.only(bottom: 16),
                      itemCount: summaries.length,
                      itemBuilder: (context, index) {
                        final summary = summaries[index];
                        return PersonMonthlyTile(
                          name: summary.person.name,
                          totalReceived: summary.totalReceived,
                          totalGiven: summary.totalGiven,
                          transactionCount: summary.transactionCount,
                          onTap: () => _showPersonMonthlyTransactions(
                            context,
                            summary.person.id,
                            summary.person.name,
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _selectFilterDate(
    BuildContext context,
    AppProvider provider,
  ) async {
    final initialDate = provider.selectedFilterDate ??
        DateTime(provider.selectedYear, provider.selectedMonth);
    
    final firstDate = DateTime(provider.selectedYear, provider.selectedMonth, 1);
    final lastDate = DateTime(provider.selectedYear, provider.selectedMonth + 1, 0);

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate.isBefore(firstDate) || initialDate.isAfter(lastDate)
          ? firstDate
          : initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      helpText: 'व्यवहार फिल्टर करण्यासाठी तारीख निवडा',
    );

    if (picked != null) {
      provider.setFilterDate(picked);
    }
  }

  void _showPersonMonthlyTransactions(
    BuildContext context,
    String personId,
    String personName,
  ) {
    final provider = context.read<AppProvider>();
    final transactions = provider.getMonthlyTransactionsForPerson(personId);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.6,
          minChildSize: 0.3,
          maxChildSize: 0.9,
          expand: false,
          builder: (context, scrollController) {
            return Column(
              children: [
                // Handle bar
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[400],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                // Title
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    '$personName यांचे व्यवहार',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
                const Divider(height: 1),
                // Transaction list
                Expanded(
                  child: transactions.isEmpty
                      ? const Center(
                          child: Text('या महिन्यात कोणतेही व्यवहार नाहीत'),
                        )
                      : ListView.builder(
                          controller: scrollController,
                          padding: const EdgeInsets.only(top: 8, bottom: 16),
                          itemCount: transactions.length,
                          itemBuilder: (context, index) {
                            final transaction = transactions[index];
                            return TransactionListTile(
                              amount: transaction.amount,
                              date: transaction.date,
                              note: transaction.note,
                              onEdit: () {},
                              onDelete: () {},
                            );
                          },
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showDeleteConfirmation(BuildContext context) {
    final provider = context.read<AppProvider>();
    final monthName = DateFormat('MMMM yyyy').format(
      DateTime(provider.selectedYear, provider.selectedMonth),
    );
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.warning_amber_rounded, color: Colors.red, size: 48),
        title: const Text('मासिक अहवाल हटवायचा?'),
        content: Text(
          '$monthName साठीचे सर्व व्यवहार कायमचे हटवले जातील.\n\n⚠️ ही क्रिया पूर्ववत करता येणार नाही. या महिन्याचा सर्व डेटा डेटाबेसमधून काढून टाकला जाईल.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('रद्द करा'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(context);
              await provider.deleteMonthlyReport();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('$monthName साठीचे सर्व व्यवहार कायमचे हटवले गेले.'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('कायमचे हटवा'),
          ),
        ],
      ),
    );
  }
}
