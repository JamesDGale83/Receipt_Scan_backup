import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../services/item_service.dart';
import 'view_receipt.dart';

class ItemHistoryPage extends StatelessWidget {
  final String itemName;
  final String store;

  const ItemHistoryPage({super.key, required this.itemName, required this.store});

  @override
  Widget build(BuildContext context) {
    final ItemService itemService = ItemService();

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
                    Text('Item History',
                      style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Theme.of(context).colorScheme.onSurface)),
                ],
              ),
              const SizedBox(height: 12),

              // Item banner
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(color: Theme.of(context).colorScheme.primary, borderRadius: BorderRadius.circular(8)),
                child: Text(itemName,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onPrimary)),
              ),
              const SizedBox(height: 12),

              // ── Table with rounded border ──────────────────────────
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
                              Expanded(flex: 3, child: Text('Date', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface))),
                              const SizedBox(width: 8),
                              SizedBox(width: 72, child: Text('Price', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface), textAlign: TextAlign.right)),
                              const SizedBox(width: 8),
                              SizedBox(width: 64, child: Text('', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface))),
                            ],
                          ),
                        ),
                        Divider(height: 1, color: Theme.of(context).colorScheme.primary),
                        // Data
                        Expanded(
                          child: FutureBuilder<List<dynamic>?>(
                            future: itemService.getItemsByPeriod('2020-01-01', '2100-01-01'),
                            builder: (context, snapshot) {
                              if (snapshot.connectionState == ConnectionState.waiting) {
                                return const Center(child: CircularProgressIndicator());
                              }
                              if (!snapshot.hasData || snapshot.data == null) {
                                return const Center(child: Text('Failed to load history.'));
                              }

                              final history = snapshot.data!
                                  .where((item) => item['itemName'] == itemName)
                                  .toList()
                                ..sort((a, b) {
                                  final da = a['purchase_date']?.toString() ?? '';
                                  final db = b['purchase_date']?.toString() ?? '';
                                  return db.compareTo(da);
                                });

                              if (history.isEmpty) {
                                return const Center(child: Text('No history found for this item.'));
                              }

                              return ListView.separated(
                                itemCount: history.length,
                                  separatorBuilder: (_, index) =>
                                    Divider(height: 1, color: Theme.of(context).colorScheme.primary.withAlpha(40)),
                                itemBuilder: (context, i) {
                                  final row = history[i];
                                  final date = row['purchase_date']?.toString() ?? '—';
                                  final rawPrice = row['itemPrice'];
                                  final price = rawPrice != null
                                      ? '\$${double.tryParse(rawPrice.toString())?.toStringAsFixed(2) ?? rawPrice}'
                                      : 'N/A';
                                  final recId = int.tryParse(row['recID']?.toString() ?? '');

                                  return Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                                    child: Row(
                                      children: [
                                        Expanded(flex: 3, child: Text(date, style: _cellStyle(context), overflow: TextOverflow.ellipsis)),
                                        const SizedBox(width: 8),
                                        SizedBox(width: 72, child: Text(price, style: _boldCell(context), textAlign: TextAlign.right)),
                                        const SizedBox(width: 8),
                                        SizedBox(
                                          width: 64,
                                          child: recId != null && recId > 0
                                              ? _ActionButton(
                                                  label: 'Receipt',
                                                  onTap: () => Navigator.push(
                                                    context,
                                                    MaterialPageRoute(
                                                      builder: (_) => ViewReceiptPage(
                                                        recId: recId,
                                                        store: row['store_name']?.toString() ?? 'Unknown',
                                                        date: date,
                                                      ),
                                                    ),
                                                  ),
                                                )
                                              : const SizedBox(),
                                        ),
                                      ],
                                    ),
                                  );
                                },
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

const TextStyle _cellStyleOld = TextStyle(fontSize: 12, color: Colors.black87); // unused
TextStyle _cellStyle(BuildContext context) => TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurface);
TextStyle _boldCell(BuildContext context) => TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface);

class _ActionButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _ActionButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(color: Theme.of(context).colorScheme.primary, borderRadius: BorderRadius.circular(12)),
            child: Text(label,
              style: TextStyle(color: Theme.of(context).colorScheme.onPrimary, fontSize: 10, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center),
        ),
      );
}

class _BackBar extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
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
                  shape: BoxShape.circle, border: Border.all(color: Theme.of(context).colorScheme.primary, width: 2)),
              child: Icon(Icons.arrow_back, color: Theme.of(context).colorScheme.onSurface, size: 24),
            ),
          ),
        ),
      );
}