import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../services/basket_service.dart';
import '../services/receipt_service.dart';
import 'package:intl/intl.dart';

class EditBasketPage extends StatefulWidget {
  final String? currentStart;
  final String? currentEnd;

  const EditBasketPage({super.key, this.currentStart, this.currentEnd});

  @override
  State<EditBasketPage> createState() => _EditBasketPageState();
}

class _EditBasketPageState extends State<EditBasketPage> {
  late final TextEditingController _startController;
  late final TextEditingController _endController;

  DateTime? _startDate;
  DateTime? _endDate;
  DateTime? _minDataDate;
  DateTime? _maxDataDate;
  List<dynamic>? _recentReceipts;

  final BasketService _basketService = BasketService();
  final ReceiptService _receiptService = ReceiptService();
  bool _isSaving = false;
  bool _isLoadingRange = true;

  @override
  void initState() {
    super.initState();
    _startController = TextEditingController(text: _formatDisplayDate(widget.currentStart));
    _endController = TextEditingController(text: _formatDisplayDate(widget.currentEnd));
    
    if (widget.currentStart != null) _startDate = DateTime.tryParse(widget.currentStart!);
    if (widget.currentEnd != null) _endDate = DateTime.tryParse(widget.currentEnd!);

    _fetchData();
  }

  Future<void> _fetchData() async {
    final results = await Future.wait([
      _receiptService.getReceiptDateRange(),
      _receiptService.getRecentReceipts(limit: 20),
    ]);

    final range = results[0] as Map<String, dynamic>?;
    final receipts = results[1] as List<dynamic>?;

    if (mounted) {
      setState(() {
        if (range != null) {
          if (range['minDate'] != null) _minDataDate = DateTime.tryParse(range['minDate']);
          if (range['maxDate'] != null) _maxDataDate = DateTime.tryParse(range['maxDate']);
        }
        _recentReceipts = receipts;
        _isLoadingRange = false;
      });
    }
  }

  String _formatDisplayDate(String? isoDate) {
    if (isoDate == null) return "";
    final dt = DateTime.tryParse(isoDate);
    if (dt == null) return isoDate;
    return DateFormat('MM/dd/yy').format(dt);
  }

  Future<void> _pickDate(bool isStart) async {
    DateTime? picked = await showDatePicker(
      context: context,
      initialDate: (isStart ? _startDate : _endDate) ?? _maxDataDate ?? DateTime.now(),
      firstDate: _minDataDate ?? DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (picked != null) {
      _applyDateSelection(isStart, picked);
    }
  }

  void _applyDateSelection(bool isStart, DateTime date) {
    setState(() {
      if (isStart) {
        _startDate = date;
        _startController.text = DateFormat('MM/dd/yy').format(date);
      } else {
        _endDate = date;
        _endController.text = DateFormat('MM/dd/yy').format(date);
      }
    });
  }

  Future<void> _saveBasket() async {
    if (_startDate == null || _endDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select both start and end dates.')),
      );
      return;
    }

    setState(() => _isSaving = true);

    final String formattedStart = DateFormat('yyyy-MM-dd').format(_startDate!);
    final String formattedEnd = DateFormat('yyyy-MM-dd').format(_endDate!);

    final success = await _basketService.updateBasketPeriod(formattedStart, formattedEnd);

    setState(() => _isSaving = false);

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Basket period updated successfully!')),
      );
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to update basket period. Ensure dates are valid.')),
      );
    }
  }

  void _showQuickSelectDialog(DateTime date) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        title: Text(
          "Set Date: ${DateFormat('MM/dd/yy').format(date)}",
          style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold),
        ),
        actions: [
          TextButton(
            onPressed: () {
              _applyDateSelection(true, date);
              Navigator.pop(context);
            },
            child: Text("Set as Start", style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
          ),
          TextButton(
            onPressed: () {
              _applyDateSelection(false, date);
              Navigator.pop(context);
            },
            child: Text("Set as End", style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
          ),
        ],
      ),
    );
  }

  Widget _tableRow(String label, Widget field) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Theme.of(context).colorScheme.primary)),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 1,
            child: Text(
              label,
              style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface),
            ),
          ),
          Expanded(flex: 2, child: field),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    String rangeText = "Loading available data...";
    if (!_isLoadingRange) {
      if (_minDataDate != null && _maxDataDate != null) {
        rangeText = "Total history: ${DateFormat('MMM yyyy').format(_minDataDate!)} - ${DateFormat('MMM yyyy').format(_maxDataDate!)}";
      } else {
        rangeText = "No receipt data found. Upload some receipts first!";
      }
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SvgPicture.asset('images/logo.svg', height: 60),
                  Text(
                    "Edit Basket",
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w900,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              /// Available Data Hint Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary.withAlpha(20),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Theme.of(context).colorScheme.primary.withAlpha(40)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Theme.of(context).colorScheme.onSurface, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        rangeText,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 15),

              _tableRow(
                "Period Start",
                TextField(
                  controller: _startController,
                  readOnly: true,
                  onTap: () => _pickDate(true),
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                  decoration: InputDecoration(
                    enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Theme.of(context).colorScheme.primary.withAlpha(50))),
                    focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Theme.of(context).colorScheme.primary, width: 2)),
                    border: const OutlineInputBorder(),
                    suffixIcon: Icon(Icons.calendar_today, color: Theme.of(context).colorScheme.onSurface),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                ),
              ),

              _tableRow(
                "Period End",
                TextField(
                  controller: _endController,
                  readOnly: true,
                  onTap: () => _pickDate(false),
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                  decoration: InputDecoration(
                    enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Theme.of(context).colorScheme.primary.withAlpha(50))),
                    focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Theme.of(context).colorScheme.primary, width: 2)),
                    border: const OutlineInputBorder(),
                    suffixIcon: Icon(Icons.calendar_today, color: Theme.of(context).colorScheme.onSurface),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                ),
              ),

              const SizedBox(height: 25),

              Text(
                "Receipt History",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              Text(
                "Tap a receipt to quickly set its date as your start or end point.",
                style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurface),
              ),
              const SizedBox(height: 10),

              Expanded(
                child: _isLoadingRange
                  ? const Center(child: CircularProgressIndicator())
                  : _recentReceipts == null || _recentReceipts!.isEmpty
                    ? const Center(child: Text("No history available."))
                    : ListView.separated(
                        itemCount: _recentReceipts!.length,
                        separatorBuilder: (_, index) => Divider(height: 1, color: Theme.of(context).colorScheme.primary),
                        itemBuilder: (context, i) {
                          final r = _recentReceipts![i];
                          final dateStr = r['purchase_date'] ?? 'No date';
                          final dt = DateTime.tryParse(dateStr);
                          final displayDate = dt != null ? DateFormat('MMMM d, yyyy').format(dt) : dateStr;
                          final store = r['store_name'] ?? 'Unknown Store';

                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(displayDate, style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface, fontSize: 13)),
                            subtitle: Text(store, style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 11)),
                            trailing: Icon(Icons.touch_app, size: 16, color: Theme.of(context).colorScheme.onSurface),
                            onTap: dt != null ? () => _showQuickSelectDialog(dt) : null,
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
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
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
            GestureDetector(
              onTap: _isSaving ? null : _saveBasket,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: _isSaving 
                  ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Theme.of(context).scaffoldBackgroundColor, strokeWidth: 2))
                  : Text(
                      "Save",
                      style: TextStyle(color: Theme.of(context).scaffoldBackgroundColor, fontWeight: FontWeight.bold, fontSize: 18),
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
