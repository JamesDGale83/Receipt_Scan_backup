import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../services/budget_service.dart';
import '../services/receipt_service.dart';
import 'edit_budget.dart';
import 'view_receipt.dart';

class BudgetPage extends StatefulWidget {
  const BudgetPage({super.key});

  @override
  State<BudgetPage> createState() => _BudgetPageState();
}

class _BudgetPageState extends State<BudgetPage> {
  final BudgetService _budgetService = BudgetService();
  final ReceiptService _receiptService = ReceiptService();
  
  bool _isLoading = true;
  Map<String, dynamic>? _budgetSummary;
  List<dynamic>? _recentReceipts;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    
    _budgetSummary = await _budgetService.getBudgetSummary();
    _recentReceipts = await _receiptService.getRecentReceipts(limit: 5);

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final double bTotal = double.tryParse(_budgetSummary?['budgetTotal']?.toString() ?? '0') ?? 0;
    final double bLimit = double.tryParse(_budgetSummary?['budgetLimit']?.toString() ?? '1') ?? 1;
    final double rawPercent = (bLimit > 0) ? (bTotal / bLimit * 100) : 0;
    final String bLimitStr = bLimit.toStringAsFixed(2);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              /// Row with icon + title
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SvgPicture.asset('images/logo.svg', height: 60),
                  Text(
                    'Budget',
                    style: TextStyle(
                      fontSize: 32, 
                      fontWeight: FontWeight.w900,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 30),

            /// Spending Period + Dates
            Row(
              children: [
                /// Left (same container as home page)
                Expanded(
                  flex: 2,
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Theme.of(context).scaffoldBackgroundColor,
                      border: Border.all(color: Theme.of(context).colorScheme.primary, width: 2),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Spending Period',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _isLoading 
                              ? '...' 
                              : '\$${bTotal.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                        Text(
                          _isLoading || _budgetSummary == null
                              ? 'x% of \$x'
                              : '${rawPercent.toStringAsFixed(1)}% of \$$bLimitStr',
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(width: 15),

                /// Right side (dates)
                Expanded(
                  flex: 1,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Start:",
                        style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface, fontSize: 12),
                      ),
                      Text(_budgetSummary?['budgetStart'] ?? "N/A", style: const TextStyle(fontSize: 12)),
                      const SizedBox(height: 15),
                      Text(
                        "End:",
                        style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface, fontSize: 12),
                      ),
                      Text(_budgetSummary?['budgetEnd'] ?? "N/A", style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 30),

            /// Recent Receipts Header
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Recent Receipts',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
            const SizedBox(height: 10),

            /// TABLE HEADER
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: Theme.of(context).colorScheme.primary, width: 2)),
              ),
              child: Row(
                children: [
                  Expanded(flex: 2, child: Text("Store", style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface))),
                  Expanded(child: Text("Total", style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface))),
                  Expanded(child: Text("Action", style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface))),
                ],
              ),
            ),

            /// TABLE ROWS (Dynamic)
            if (_isLoading)
              const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator())),
            if (!_isLoading && _recentReceipts != null)
              Expanded(
                child: ListView(
                  children: _recentReceipts!.map((receipt) {
                    final String storeName = receipt['store_name'] ?? 'Unknown';
                    final String date = receipt['purchase_date'] ?? 'Unknown';
                    final String total = receipt['total_cost'] != null ? '\$${double.tryParse(receipt['total_cost'].toString())?.toStringAsFixed(2) ?? receipt['total_cost']}' : 'N/A';
                    final int recId = receipt['recID'];

                    return Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        border: Border(bottom: BorderSide(color: Theme.of(context).colorScheme.primary.withAlpha(30), width: 1)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(storeName, style: const TextStyle(fontWeight: FontWeight.bold)),
                                Text(date, style: const TextStyle(fontSize: 10, color: Colors.grey)),
                              ],
                            ),
                          ),
                          Expanded(child: Text(total, style: const TextStyle(fontWeight: FontWeight.bold))),
                          Expanded(
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Theme.of(context).colorScheme.primary,
                                foregroundColor: Theme.of(context).scaffoldBackgroundColor,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                                padding: const EdgeInsets.symmetric(horizontal: 5),
                              ),
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => ViewReceiptPage(
                                      recId: recId,
                                      store: storeName,
                                      date: date,
                                    ),
                                  ),
                                );
                              },
                              child: const Text("View", style: TextStyle(fontSize: 10)),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
      ),
      /// Bottom navigation bar
      bottomNavigationBar: Container(
        height: 100,
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            /// Back Button
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Theme.of(context).colorScheme.primary, width: 2),
                ),
                child: Icon(Icons.arrow_back, color: Theme.of(context).colorScheme.onSurface, size: 30),
              ),
            ),

            /// Edit Budget Button
            GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => EditBudgetPage(
                    currentLimit: bLimitStr,
                    currentStart: _budgetSummary?['budgetStart'],
                    currentEnd: _budgetSummary?['budgetEnd'],
                  )),
                ).then((_) => _loadData());
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Icon(Icons.edit, color: Theme.of(context).scaffoldBackgroundColor, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      "Edit Budget",
                      style: TextStyle(color: Theme.of(context).scaffoldBackgroundColor, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}