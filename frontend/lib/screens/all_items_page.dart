import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../services/item_service.dart';
import 'item_history.dart';

class AllItemsPage extends StatefulWidget {
  const AllItemsPage({super.key});

  @override
  State<AllItemsPage> createState() => _AllItemsPageState();
}

class _AllItemsPageState extends State<AllItemsPage> {
  final ItemService _itemService = ItemService();
  List<dynamic>? _items;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadItems();
  }

  Future<void> _loadItems() async {
    setState(() => _isLoading = true);
    final data = await _itemService.getItemsByPeriod('2020-01-01', '2100-01-01');
    if (mounted) {
      if (data != null) {
        // Group by name for the unique items list
        final Map<String, Map<String, dynamic>> unique = {};
        for (final item in data) {
          final name = item['itemName']?.toString() ?? 'Unknown';
          final recId = item['recID'] as int? ?? 0;
          final bool itemInBasket = item['inBasket'] ?? false;
          
          if (!unique.containsKey(name)) {
            unique[name] = Map<String, dynamic>.from(item as Map);
          } else {
            // Keep the most recent receipt ID for display/ID purposes
            if (recId > (unique[name]!['recID'] as int? ?? 0)) {
              // Update all fields except inBasket (preserve existing True)
              final bool existingInBasket = unique[name]!['inBasket'] ?? false;
              unique[name] = Map<String, dynamic>.from(item as Map);
              if (existingInBasket) unique[name]!['inBasket'] = true;
            }
            // If THIS instance is in basket, ensure the group is marked
            if (itemInBasket) {
              unique[name]!['inBasket'] = true;
            }
          }
        }
        _items = unique.values.toList()
          ..sort((a, b) => (a['itemName'] ?? '').toString().compareTo((b['itemName'] ?? '').toString()));
      }
      setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleBasket(int i) async {
    final item = _items![i];
    final int itemId = item['itemID'];
    final bool currentStatus = item['inBasket'] ?? false;
    final bool nextStatus = !currentStatus;

    // Optimistic UI update
    setState(() {
      _items![i]['inBasket'] = nextStatus;
    });

    final success = await _itemService.toggleBasket(itemId, nextStatus);
    if (!success && mounted) {
      // Rollback if failed
      setState(() {
        _items![i]['inBasket'] = currentStatus;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to update basket status'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SvgPicture.asset('images/logo.svg', height: 46),
                  Text(
                    'All Items',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // ── Table with rounded border ─────────────────────────
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: Theme.of(context).colorScheme.primary, width: 2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Column(
                      children: [
                        // Header
                        Container(
                          color: Theme.of(context).colorScheme.primary.withAlpha(20),
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                          child: Row(
                            children: [
                              SizedBox(width: 38, child: Text('Bkt', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface), textAlign: TextAlign.center)),
                              const SizedBox(width: 6),
                              Expanded(flex: 5, child: Text('Name', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface))),
                              const SizedBox(width: 6),
                              SizedBox(width: 62, child: Text('Price', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface), textAlign: TextAlign.right)),
                              const SizedBox(width: 6),
                              SizedBox(width: 64, child: Text('', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface))),
                            ],
                          ),
                        ),
                        Divider(height: 1, color: Theme.of(context).colorScheme.primary),
                        // Data
                        Expanded(
                          child: _isLoading
                              ? const Center(child: CircularProgressIndicator())
                              : _items == null || _items!.isEmpty
                                  ? const Center(child: Text('No items found.'))
                                  : ListView.separated(
                                      itemCount: _items!.length,
                                      separatorBuilder: (_, index) => Divider(height: 1, color: Theme.of(context).colorScheme.primary.withAlpha(40)),
                                      itemBuilder: (context, i) {
                                        final item = _items![i];
                                        final name = item['itemName']?.toString() ?? 'Unknown';
                                        final rawPrice = item['itemPrice'];
                                        final price = rawPrice != null
                                            ? '\$${double.tryParse(rawPrice.toString())?.toStringAsFixed(2) ?? rawPrice}'
                                            : 'N/A';
                                        final bool inBasket = item['inBasket'] ?? false;

                                        return Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                          child: Row(
                                            children: [
                                              // Basket Toggle
                                              SizedBox(
                                                width: 38,
                                                child: GestureDetector(
                                                  onTap: () => _toggleBasket(i),
                                                  child: Icon(
                                                    inBasket ? Icons.shopping_basket : Icons.shopping_basket_outlined,
                                                    color: inBasket ? Colors.orange : Theme.of(context).colorScheme.onSurface.withAlpha(80),
                                                    size: 20,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              Expanded(flex: 5, child: Text(name, style: _cellStyle(context), overflow: TextOverflow.ellipsis)),
                                              const SizedBox(width: 6),
                                              SizedBox(width: 62, child: Text(price, style: _boldCell(context), textAlign: TextAlign.right)),
                                              const SizedBox(width: 6),
                                              SizedBox(
                                                width: 64,
                                                child: _ActionButton(
                                                  label: 'History',
                                                  onTap: () => Navigator.push(
                                                    context,
                                                    MaterialPageRoute(builder: (_) => ItemHistoryPage(itemName: name, store: 'All Stores')),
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
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _BackBar(),
    );
  }
}

// ─── shared styles / sub-widgets ────────────────────────────────────────────

TextStyle _cellStyle(BuildContext context) => TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurface);
TextStyle _boldCell(BuildContext context) => TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface);

class _ActionButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _ActionButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primary,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(label, style: TextStyle(color: Theme.of(context).scaffoldBackgroundColor, fontSize: 10, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
      ),
    );
  }
}

class _BackBar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 80,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Align(
        alignment: Alignment.centerLeft,
        child: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Theme.of(context).colorScheme.primary, width: 2),
            ),
            child: Icon(Icons.arrow_back, color: Theme.of(context).colorScheme.onSurface, size: 24),
          ),
        ),
      ),
    );
  }
}