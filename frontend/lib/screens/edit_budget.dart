import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../services/budget_service.dart';

class EditBudgetPage extends StatefulWidget {
  final String? currentLimit;
  final String? currentStart;
  final String? currentEnd;

  const EditBudgetPage({super.key, this.currentLimit, this.currentStart, this.currentEnd});

  @override
  State<EditBudgetPage> createState() => _EditBudgetPageState();
}

class _EditBudgetPageState extends State<EditBudgetPage> {

  late final TextEditingController _budgetController;
  late final TextEditingController _startController;
  late final TextEditingController _endController;

  DateTime? _startDate;
  DateTime? _endDate;
  final BudgetService _budgetService = BudgetService();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _budgetController = TextEditingController(text: widget.currentLimit != null ? "\$${widget.currentLimit}" : "");
    _startController = TextEditingController(text: widget.currentStart ?? "");
    _endController = TextEditingController(text: widget.currentEnd ?? "");
  }

  Future<void> _pickDate(TextEditingController controller, bool isStart) async {
    DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (picked != null) {
      setState(() {
        if (isStart) {
          _startDate = picked;
        } else {
          _endDate = picked;
        }
        
        controller.text =
            "${picked.month.toString().padLeft(2, '0')}/"
            "${picked.day.toString().padLeft(2, '0')}/"
            "${picked.year.toString().substring(2)}";
      });
    }
  }

  Future<void> _saveBudget() async {
    String budgetStr = _budgetController.text.trim().replaceAll('\$', '');
    double? limit = double.tryParse(budgetStr);
    
    if (limit == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Invalid budget amount.')));
      return;
    }

    setState(() => _isSaving = true);

    bool limitSuccess = await _budgetService.setBudgetLimit(limit);
    
    bool periodSuccess = true;
    if (_startDate != null && _endDate != null) {
      String formattedStart = "${_startDate!.year}-${_startDate!.month.toString().padLeft(2, '0')}-${_startDate!.day.toString().padLeft(2, '0')}";
      String formattedEnd = "${_endDate!.year}-${_endDate!.month.toString().padLeft(2, '0')}-${_endDate!.day.toString().padLeft(2, '0')}";
      periodSuccess = await _budgetService.updateBudgetPeriod(formattedStart, formattedEnd);
    }

    setState(() => _isSaving = false);
    
    if (!mounted) return;

    if (limitSuccess && periodSuccess) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Budget updated successfully!')));
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to update budget.')));
    }
  }

  Widget _tableRow(String label, Widget field) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Theme.of(context).colorScheme.primary),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 1,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(flex: 2, child: field),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              /// Header Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SvgPicture.asset('images/logo.svg', height: 60),
                  Text(
                    "Edit Budget",
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w900,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 30),

              /// TABLE
              _tableRow(
                "Budget Amount",
                TextField(
                  controller: _budgetController,
                  decoration: InputDecoration(
                    enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Theme.of(context).colorScheme.primary.withAlpha(50))),
                    focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Theme.of(context).colorScheme.primary, width: 2)),
                    border: const OutlineInputBorder(),
                  ),
                ),
              ),

              _tableRow(
                "Period Start",
                TextField(
                  controller: _startController,
                  readOnly: true,
                  onTap: () => _pickDate(_startController, true),
                  decoration: InputDecoration(
                    enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Theme.of(context).colorScheme.primary.withAlpha(50))),
                    focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Theme.of(context).colorScheme.primary, width: 2)),
                    border: const OutlineInputBorder(),
                    suffixIcon: Icon(Icons.calendar_today, color: Theme.of(context).colorScheme.onSurface),
                  ),
                ),
              ),

              _tableRow(
                "Period End",
                TextField(
                  controller: _endController,
                  readOnly: true,
                  onTap: () => _pickDate(_endController, false),
                  decoration: InputDecoration(
                    enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Theme.of(context).colorScheme.primary.withAlpha(50))),
                    focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Theme.of(context).colorScheme.primary, width: 2)),
                    border: const OutlineInputBorder(),
                    suffixIcon: Icon(Icons.calendar_today, color: Theme.of(context).colorScheme.onSurface),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      /// Bottom buttons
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

            /// Save Button
            GestureDetector(
              onTap: _isSaving ? null : _saveBudget,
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