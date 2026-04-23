import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../services/receipt_service.dart';
import 'view_receipt.dart';

class AllReceiptsPage extends StatelessWidget {
  const AllReceiptsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final ReceiptService receiptService = ReceiptService();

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
                    'All Receipts',
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Theme.of(context).colorScheme.onSurface),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // ── Table with rounded border ────────────────────────────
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
                        // Header row
                        Container(
                          color: Theme.of(context).colorScheme.primary.withAlpha(20),
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                          child: Row(
                            children: [
                              Expanded(flex: 4, child: Text('Store', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface))),
                              const SizedBox(width: 6),
                              Expanded(flex: 3, child: Text('Date', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface))),
                              const SizedBox(width: 6),
                              SizedBox(width: 64, child: Text('Total', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface), textAlign: TextAlign.right)),
                              const SizedBox(width: 6),
                              const SizedBox(width: 52, child: Text('', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
                            ],
                          ),
                        ),
                        Divider(height: 1, color: Theme.of(context).colorScheme.primary),
                        // Data
                        Expanded(
                          child: FutureBuilder<List<dynamic>?>(
                            future: receiptService.getRecentReceipts(),
                            builder: (context, snapshot) {
                              if (snapshot.connectionState == ConnectionState.waiting) {
                                return const Center(child: CircularProgressIndicator());
                              }
                              if (!snapshot.hasData || snapshot.data == null) {
                                return const Center(child: Text('Failed to load receipts.'));
                              }
                              if (snapshot.data!.isEmpty) {
                                return const Center(child: Text('No receipts found.'));
                              }

                              final receipts = List<Map<String, dynamic>>.from(
                                snapshot.data!.whereType<Map>().map((e) => e as Map<String, dynamic>),
                              )..sort((a, b) => (b['recID'] as int? ?? 0).compareTo(a['recID'] as int? ?? 0));

                              return ListView.separated(
                                itemCount: receipts.length,
                                separatorBuilder: (_, index) => Divider(height: 1, color: Theme.of(context).colorScheme.primary.withAlpha(40)),
                                itemBuilder: (context, i) {
                                  final r = receipts[i];
                                  final store = r['store_name']?.toString() ?? 'Unknown';
                                  final date = r['purchase_date']?.toString() ?? '—';
                                  final rawTotal = r['total_cost'];
                                  final total = rawTotal != null
                                      ? '\$${double.tryParse(rawTotal.toString())?.toStringAsFixed(2) ?? rawTotal}'
                                      : 'N/A';
                                  final recId = r['recID'] is int
                                      ? r['recID'] as int
                                      : int.tryParse(r['recID']?.toString() ?? '');

                                  return Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                                    child: Row(
                                      children: [
                                        Expanded(flex: 4, child: Text(store, style: _boldCell(context), overflow: TextOverflow.ellipsis)),
                                        const SizedBox(width: 6),
                                        Expanded(flex: 3, child: Text(date, style: _subCell(context), overflow: TextOverflow.ellipsis)),
                                        const SizedBox(width: 6),
                                        SizedBox(width: 64, child: Text(total, style: _boldCell(context), textAlign: TextAlign.right)),
                                        const SizedBox(width: 6),
                                        SizedBox(
                                          width: 52,
                                          child: recId != null
                                              ? _ActionButton(
                                                  label: 'View',
                                                  onTap: () => Navigator.push(
                                                    context,
                                                    MaterialPageRoute(
                                                      builder: (_) => ViewReceiptPage(recId: recId, store: store, date: date),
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

TextStyle _boldCell(BuildContext context) => TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface);
TextStyle _subCell(BuildContext context) => TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurface.withAlpha(150));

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
              style: TextStyle(color: Theme.of(context).scaffoldBackgroundColor, fontSize: 10, fontWeight: FontWeight.bold),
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