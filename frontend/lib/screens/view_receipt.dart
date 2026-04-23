import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../services/item_service.dart';

class ViewReceiptPage extends StatefulWidget {
  final int recId;
  final String store;
  final String date;

  const ViewReceiptPage({
    super.key,
    required this.recId,
    required this.store,
    required this.date,
  });

  @override
  State<ViewReceiptPage> createState() => _ViewReceiptPageState();
}

class _ViewReceiptPageState extends State<ViewReceiptPage> {
  final ItemService _itemService = ItemService();

  // Loaded items from the API
  List<Map<String, dynamic>> _items = [];
  bool _isLoading = true;
  bool _isSubmitting = false;

  // Track pending edits: itemID -> {itemName, itemPrice}
  final Map<int, Map<String, String>> _pendingChanges = {};

  @override
  void initState() {
    super.initState();
    _loadItems();
  }

  Future<void> _loadItems() async {
    setState(() => _isLoading = true);
    final data = await _itemService.getItemsForReceipt(widget.recId);
    setState(() {
      _items = data != null
          ? data.map((e) => Map<String, dynamic>.from(e as Map)).toList()
          : [];
      _isLoading = false;
    });
  }

  void _openEditSheet(Map<String, dynamic> item) {
    final int itemId = item['itemID'] as int? ?? 0;
    final nameCtrl = TextEditingController(
      text: _pendingChanges[itemId]?['itemName'] ?? item['itemName']?.toString() ?? '',
    );
    final priceCtrl = TextEditingController(
      text: _pendingChanges[itemId]?['itemPrice'] ??
          (item['itemPrice'] != null
              ? double.tryParse(item['itemPrice'].toString())?.toStringAsFixed(2) ?? ''
              : ''),
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 24,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Edit Item',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 16),
              _field('Item Name', nameCtrl),
              const SizedBox(height: 12),
              _field('Price', priceCtrl, isNumber: true),
              const SizedBox(height: 24),

              // Use a red button for Delete
              SizedBox(
                width: double.infinity,
                child: TextButton.icon(
                  onPressed: () async {
                    // Confirm deletion
                    final confirm = await showDialog<bool>(
                        context: ctx,
                      builder: (c) => AlertDialog(
                        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                        title: Text('Delete Item?',
                            style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold)),
                        content: const Text('This will permanently remove this item from the receipt.'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
                          TextButton(
                            onPressed: () => Navigator.pop(c, true),
                            child: const Text('Delete',
                                style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                    );

                    if (confirm == true) {
                      Navigator.pop(ctx); // Close sheet
                      setState(() => _isSubmitting = true);
                      final ok = await _itemService.deleteItem(itemId);
                      if (!mounted) return;
                      setState(() {
                        if (ok) {
                          _items.removeWhere((i) => i['itemID'] == itemId);
                          _pendingChanges.remove(itemId);
                        }
                        _isSubmitting = false;
                      });
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(ok ? 'Item deleted.' : 'Failed to delete item.'),
                          backgroundColor: ok ? Theme.of(context).colorScheme.primary : Colors.red,
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  label: const Text('Delete Item',
                      style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                ),
              ),
              const Divider(height: 32),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: Theme.of(context).colorScheme.primary),
                        foregroundColor: Theme.of(context).colorScheme.onSurface,
                      ),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        final newName = nameCtrl.text.trim();
                        final newPrice = priceCtrl.text.trim();
                        if (newName.isEmpty && newPrice.isEmpty) {
                          Navigator.pop(ctx);
                          return;
                        }
                        setState(() {
                          // Record the edit
                          _pendingChanges[itemId] = {
                            'itemName': newName.isNotEmpty
                                ? newName
                                : item['itemName']?.toString() ?? '',
                            'itemPrice': newPrice.isNotEmpty
                                ? newPrice
                                : item['itemPrice']?.toString() ?? '',
                          };
                          // Reflect locally
                          final idx = _items.indexWhere((i) => i['itemID'] == itemId);
                          if (idx != -1) {
                            if (newName.isNotEmpty) _items[idx]['itemName'] = newName;
                            if (newPrice.isNotEmpty) _items[idx]['itemPrice'] = newPrice;
                          }
                        });
                        Navigator.pop(ctx);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        foregroundColor: Theme.of(context).colorScheme.onPrimary,
                      ),
                      child: const Text('Done'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  void _openAddItemSheet() {
    final nameCtrl = TextEditingController();
    final priceCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 24,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Add New Item',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 16),
              _field('Item Name', nameCtrl),
              const SizedBox(height: 12),
              _field('Price', priceCtrl, isNumber: true),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: Theme.of(context).colorScheme.primary),
                        foregroundColor: Theme.of(context).colorScheme.onSurface,
                      ),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        final name = nameCtrl.text.trim();
                        final price = priceCtrl.text.trim();
                        if (name.isEmpty || price.isEmpty) return;

                        Navigator.pop(ctx);
                        setState(() => _isSubmitting = true);

                        final newItem = await _itemService.createItem({
                          'itemName': name,
                          'itemPrice': price,
                          'recID': widget.recId,
                        });

                        if (mounted) {
                          setState(() {
                            if (newItem != null) {
                              _items.add(newItem);
                            }
                            _isSubmitting = false;
                          });
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content: Text(newItem != null ? 'Item added.' : 'Failed to add item.'),
                                backgroundColor: newItem != null ? Theme.of(context).colorScheme.primary : Colors.red,
                              ),
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        foregroundColor: Theme.of(context).colorScheme.onPrimary,
                      ),
                      child: const Text('Add Item'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _field(String label, TextEditingController ctrl, {bool isNumber = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: TextStyle(
              fontSize: 12, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface)),
        const SizedBox(height: 4),
        TextField(
          controller: ctrl,
          keyboardType: isNumber
              ? const TextInputType.numberWithOptions(decimal: true)
              : TextInputType.text,
          decoration: InputDecoration(
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Theme.of(context).colorScheme.primary),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Theme.of(context).colorScheme.primary, width: 2),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _submitChanges() async {
    if (_pendingChanges.isEmpty) return;
    setState(() => _isSubmitting = true);

    int successCount = 0;
    for (final entry in _pendingChanges.entries) {
      final ok = await _itemService.updateItem(entry.key, {
        'itemName': entry.value['itemName'],
        'itemPrice': entry.value['itemPrice'],
      });
      if (ok) successCount++;
    }

    if (mounted) {
      setState(() {
        _pendingChanges.clear();
        _isSubmitting = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$successCount item(s) updated successfully.'),
          backgroundColor: Theme.of(context).colorScheme.primary,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    double total = 0;
    for (final item in _items) {
      total += double.tryParse(item['itemPrice']?.toString() ?? '0') ?? 0;
    }

    final bool hasChanges = _pendingChanges.isNotEmpty;

    final hStyle = TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Column(
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SvgPicture.asset('images/logo.svg', height: 46),
                    Text('Receipt Details',
                      style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Theme.of(context).colorScheme.onSurface)),
                ],
              ),
              const SizedBox(height: 12),

              // Store / Date banner
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration:
                  BoxDecoration(color: Theme.of(context).colorScheme.primary, borderRadius: BorderRadius.circular(8)),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                        child: Text(widget.store,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onPrimary),
                        overflow: TextOverflow.ellipsis),
                    ),
                    const SizedBox(width: 8),
                    Text(widget.date,
                        style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onPrimary)),
                  ],
                ),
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
                    child: _isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : _items.isEmpty
                            ? InkWell(
                                onTap: _openAddItemSheet,
                                child: Center(
                                    child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.add_circle_outline,
                                        color: Theme.of(context).colorScheme.onSurface, size: 32),
                                    const SizedBox(height: 8),
                                    Text('No items. Tap to add.',
                                        style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
                                  ],
                                )),
                              )
                            : Column(
                                children: [
                                  // Column header
                                  Container(
                                    color: Theme.of(context).colorScheme.primary.withAlpha(20),
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                    child: Row(
                                      children: [
                                        Expanded(flex: 5, child: Text('Item', style: hStyle)),
                                        const SizedBox(width: 8),
                                        SizedBox(
                                            width: 72,
                                            child: Text('Price', style: hStyle, textAlign: TextAlign.right)),
                                        const SizedBox(width: 8),
                                        SizedBox(width: 44, child: Text('', style: hStyle)),
                                      ],
                                    ),
                                  ),
                                  Divider(height: 1, color: Theme.of(context).colorScheme.primary),

                                  // Rows
                                  Expanded(
                                    child: ListView.separated(
                                      itemCount: _items.length + 1,
                                        separatorBuilder: (_, index) =>
                                          Divider(height: 1, color: Theme.of(context).colorScheme.primary.withAlpha(40)),
                                      itemBuilder: (context, i) {
                                        if (i == _items.length) {
                                          return _AddItemRow(onTap: _openAddItemSheet);
                                        }

                                        final item = _items[i];
                                        final int itemId = item['itemID'] as int? ?? 0;
                                        final name = item['itemName']?.toString() ?? 'Unknown';
                                        final rawP = item['itemPrice'];
                                        final price = rawP != null
                                            ? '\$${double.tryParse(rawP.toString())?.toStringAsFixed(2) ?? rawP}'
                                            : 'N/A';
                                        final isEdited = _pendingChanges.containsKey(itemId);

                                        return Padding(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 5),
                                          child: Row(
                                            children: [
                                              Expanded(
                                                flex: 5,
                                                child: Text(
                                                  name,
                                                  style: isEdited ? _editedCell(context) : _cellStyle(context),
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              SizedBox(
                                                width: 72,
                                                child: Text(price,
                                                    style: isEdited ? _editedCell(context) : _boldCell(context),
                                                    textAlign: TextAlign.right),
                                              ),
                                              const SizedBox(width: 8),
                                              SizedBox(
                                                width: 44,
                                                child: GestureDetector(
                                                  onTap: () => _openEditSheet(item),
                                                  child: Container(
                                                    padding: const EdgeInsets.symmetric(
                                                        horizontal: 6, vertical: 4),
                                                    decoration: BoxDecoration(
                                                      color: isEdited
                                                          ? Colors.orange.shade700
                                                          : Theme.of(context).colorScheme.primary,
                                                      borderRadius: BorderRadius.circular(10),
                                                    ),
                                                    child: Text(
                                                      isEdited ? '✎' : 'Edit',
                                                      style: TextStyle(
                                                        color: Theme.of(context).colorScheme.onPrimary,
                                                        fontSize: 10,
                                                        fontWeight: FontWeight.bold,
                                                      ),
                                                      textAlign: TextAlign.center,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                                  ),

                                  // Total footer
                                  Divider(height: 1, color: Theme.of(context).colorScheme.primary),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 8),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        Text('Total: ',
                                            style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.bold,
                                                color: Theme.of(context).colorScheme.onSurface)),
                                        Text('\$${total.toStringAsFixed(2)}',
                                            style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.bold,
                                                color: Theme.of(context).colorScheme.onSurface)),
                                      ],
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

      // ── Bottom bar ─────────────────────────────────────────────────
      bottomNavigationBar: Container(
        height: 80,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Back button
            GestureDetector(
              onTap: () => Navigator.pop(context),
                child: Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Theme.of(context).colorScheme.primary, width: 2)),
                child: Icon(Icons.arrow_back, color: Theme.of(context).colorScheme.onSurface, size: 24),
              ),
            ),

            // Submit button — only visible when there are pending changes
            if (hasChanges)
              ElevatedButton.icon(
                onPressed: _isSubmitting ? null : _submitChanges,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Theme.of(context).colorScheme.onPrimary,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: _isSubmitting
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Theme.of(context).colorScheme.onPrimary))
                    : const Icon(Icons.check, size: 16),
                label: Text(
                  _isSubmitting ? 'Saving…' : 'Submit (${_pendingChanges.length})',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ── Shared Widgets ─────────────────────────────────────────────────────────

class _AddItemRow extends StatelessWidget {
  final VoidCallback onTap;
  const _AddItemRow({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_circle_outline, color: Theme.of(context).colorScheme.onSurface, size: 20),
            const SizedBox(width: 8),
            Text(
              'Add Item',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Styles ─────────────────────────────────────────────────────────────────

// header style moved to local `hStyle` inside build to use Theme
TextStyle _cellStyle(BuildContext context) => TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurface);
TextStyle _boldCell(BuildContext context) => TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface);

TextStyle _editedCell(BuildContext context) => TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.bold,
    color: Colors.orange,
    fontStyle: FontStyle.italic);