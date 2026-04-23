import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../services/basket_service.dart';
import '../services/analytics_service.dart';
import 'edit_basket.dart';
import 'all_items_page.dart';
import 'package:intl/intl.dart';

class InflationBasketPage extends StatefulWidget {
  const InflationBasketPage({super.key});

  @override
  State<InflationBasketPage> createState() => _InflationBasketPageState();
}

class _InflationBasketPageState extends State<InflationBasketPage> {
  final BasketService _basketService = BasketService();
  final AnalyticsService _analyticsService = AnalyticsService();

  bool _isLoading = true;
  Map<String, dynamic>? _basketStatus;
  List<dynamic>? _basketItems;
  Map<String, dynamic>? _insights;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final results = await Future.wait([
      _basketService.getBasketStatus(),
      _basketService.getBasketItems(),
      _analyticsService.getDashboardInsights(),
    ]);

    if (mounted) {
      setState(() {
        _basketStatus = results[0] as Map<String, dynamic>?;
        _basketItems = results[1] as List<dynamic>?;
        _insights = results[2] as Map<String, dynamic>?;
        _isLoading = false;
      });
    }
  }

  String _formatDisplayDate(String? isoDate) {
    if (isoDate == null) return "Not set";
    final dt = DateTime.tryParse(isoDate);
    if (dt == null) return isoDate;
    return DateFormat('MM/dd/yy').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    final double? inflationVal = _insights?['inflationPercent'] != null
        ? double.tryParse(_insights!['inflationPercent'].toString())
        : null;

    final String startStr = _formatDisplayDate(_basketStatus?['basketStart']);
    final String endStr = _formatDisplayDate(_basketStatus?['basketEnd']);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              /// Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SvgPicture.asset('images/logo.svg', height: 60),
                  Text(
                    'My Basket',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 30),

              /// Inflation Summary Card
              Row(
                children: [
                  Expanded(
                    flex: 2,
                      child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surface,
                        border: Border.all(color: Theme.of(context).colorScheme.primary, width: 2),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Personal Inflation',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.onPrimary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _isLoading
                                ? '...'
                                : inflationVal != null
                                    ? '${inflationVal.toStringAsFixed(1)}%'
                                    : 'No data',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                              color: Theme.of(context).colorScheme.onPrimary,
                            ),
                          ),
                          Text(
                            'Based on your selected items',
                            style: TextStyle(fontSize: 10, color: Theme.of(context).colorScheme.onPrimary),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    flex: 1,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Start:", style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface, fontSize: 12)),
                        Text(startStr, style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurface)),
                        const SizedBox(height: 15),
                        Text("End:", style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface, fontSize: 12)),
                        Text(endStr, style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurface)),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 30),

              /// Items List Header
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Basket Items',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(height: 10),

              /// Table Header
              Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: Theme.of(context).colorScheme.primary, width: 2)),
                ),
                child: Row(
                  children: [
                    Expanded(flex: 3, child: Text("Item", style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface))),
                    Expanded(child: Text("Start", style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface))),
                    Expanded(child: Text("End", style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface))),
                    Expanded(
                      child: Text(
                        "Change",
                        textAlign: TextAlign.right,
                        style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface),
                      ),
                    ),
                  ],
                ),
              ),

              /// List
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _basketItems == null || _basketItems!.isEmpty
                        ? const Center(child: Text("Add items from 'All Items' to track them here."))
                        : ListView.separated(
                            itemCount: _basketItems!.length,
                            separatorBuilder: (_, index) => Divider(height: 1, color: Theme.of(context).colorScheme.primary.withAlpha(40)),
                            itemBuilder: (context, i) {
                              final item = _basketItems![i];
                              final String name = item['itemName'] ?? "Unknown"; 
                              final double? p1 = item['oldPrice'] != null ? double.tryParse(item['oldPrice'].toString()) : null;
                              final double? p2 = item['newPrice'] != null ? double.tryParse(item['newPrice'].toString()) : null;
                              final double change = (p1 != null && p2 != null && p1 > 0) ? ((p2 - p1) / p1 * 100) : 0;

                              return Padding(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                child: Row(
                                  children: [
                                    Expanded(flex: 3, child: Text(name, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Theme.of(context).colorScheme.onSurface))),
                                    Expanded(child: Text(p1 != null ? "\$${p1.toStringAsFixed(2)}" : "-", style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurface))),
                                    Expanded(child: Text(p2 != null ? "\$${p2.toStringAsFixed(2)}" : "-", style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurface))),
                                    Expanded(
                                      child: Text(
                                        p1 != null && p2 != null ? "${change >= 0 ? '+' : ''}${change.toStringAsFixed(1)}%" : "-",
                                        textAlign: TextAlign.right,
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                          color: change > 0 ? Colors.red : (change < 0 ? Colors.green : Colors.grey),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Container(
        height: 100,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            /// Back Button
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Theme.of(context).colorScheme.primary, width: 2),
                ),
                child: Icon(Icons.arrow_back, color: Theme.of(context).colorScheme.onSurface, size: 25),
              ),
            ),

            /// Add Items Button
            GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AllItemsPage()),
                ).then((_) => _loadData());
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
                decoration: BoxDecoration(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  border: Border.all(color: Theme.of(context).colorScheme.primary, width: 2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Icon(Icons.add_shopping_cart, color: Theme.of(context).colorScheme.onSurface, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      "Add Items",
                      style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ),

            /// Edit Basket Button
            GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => EditBasketPage(
                    currentStart: _basketStatus?['basketStart'],
                    currentEnd: _basketStatus?['basketEnd'],
                  )),
                ).then((_) => _loadData());
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Icon(Icons.edit, color: Theme.of(context).scaffoldBackgroundColor, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      "Edit Basket",
                      style: TextStyle(color: Theme.of(context).scaffoldBackgroundColor, fontWeight: FontWeight.bold, fontSize: 13),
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
