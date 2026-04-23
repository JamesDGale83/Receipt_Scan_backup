import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'camera_view.dart';
import 'all_items_page.dart';
import 'all_receipts_page.dart';
import 'budget.dart';
import '../services/budget_service.dart';
import '../services/analytics_service.dart';
import '../services/auth_service.dart';
import '../services/receipt_service.dart';
import '../services/item_service.dart';
import 'dart:async';
import 'settings_page.dart';
import 'upload_view.dart';
import 'view_receipt.dart';
import 'inflation_basket_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final BudgetService _budgetService = BudgetService();
  final AnalyticsService _analyticsService = AnalyticsService();
  final AuthService _authService = AuthService();
  final ReceiptService _receiptService = ReceiptService();
  final ItemService _itemService = ItemService();

  bool _isLoading = true;
  Map<String, dynamic>? _budgetSummary;
  Map<String, dynamic>? _dashboardInsights;

  // Latest receipt
  Map<String, dynamic>? _latestReceipt;

  // Price change alert: list of {itemName, oldPrice, newPrice, oldDate, newDate}
  List<Map<String, dynamic>>? _priceChangeAlerts;
  late final PageController _pricePageController = PageController();
  Timer? _priceScrollTimer;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
    _startPriceScrollTimer();
  }

  @override
  void dispose() {
    _pricePageController.dispose();
    _priceScrollTimer?.cancel();
    super.dispose();
  }

  void _startPriceScrollTimer() {
    _priceScrollTimer?.cancel();
    _priceScrollTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (_priceChangeAlerts != null && _priceChangeAlerts!.length > 1 && _pricePageController.hasClients) {
        final nextPage = (_pricePageController.page?.toInt() ?? 0) + 1;
        _pricePageController.animateToPage(
          nextPage % _priceChangeAlerts!.length,
          duration: const Duration(milliseconds: 800),
          curve: Curves.easeInOutCubic,
        );
      }
    });
  }

  Future<void> _loadDashboardData() async {
    setState(() => _isLoading = true);

    final results = await Future.wait([
      _budgetService.getBudgetSummary(),
      _analyticsService.getDashboardInsights(),
      _receiptService.getRecentReceipts(limit: 50),
      _itemService.getItemsByPeriod('2020-01-01', '2100-01-01'),
    ]);

    _budgetSummary = results[0] as Map<String, dynamic>?;
    _dashboardInsights = results[1] as Map<String, dynamic>?;

    // ── Latest receipt ──────────────────────────────────────────────────
    final receipts = results[2] as List<dynamic>?;
    if (receipts != null && receipts.isNotEmpty) {
      // Sort by recID descending (highest = most recent)
      final sorted = List<Map<String, dynamic>>.from(
        receipts.map((r) => r as Map<String, dynamic>),
      )..sort((a, b) => (b['recID'] as int).compareTo(a['recID'] as int));
      _latestReceipt = sorted.first;
    } else {
      _latestReceipt = null;
    }

    // ── Price change alert ───────────────────────────────────────────────
    final items = results[3] as List<dynamic>?;
    _priceChangeAlerts = _findPriceChanges(items);

    if (mounted) setState(() => _isLoading = false);
  }

  /// Looks for all item names that appear on two different receipt dates with
  /// a different price. Returns a list of changes found.
  List<Map<String, dynamic>>? _findPriceChanges(List<dynamic>? items) {
    /*if (items == null || items.isEmpty) {
      print("[DEBUG] No items available for price analysis (list is null or empty)");
      return null;
    }*/
    if (items == null) return null;

    //print("[DEBUG] Analyzing ${items.length} items for price changes...");

    // Helper to parse price string safely
    double parsePrice(dynamic p) {
      if (p == null) return 0.0;
      if (p is num) return p.toDouble();
      // Remove everything except numbers and decimal points
      final s = p.toString().replaceAll(RegExp(r'[^\d.]'), '');
      if (s.isEmpty) return 0.0;
      return double.tryParse(s) ?? 0.0;
    }

    // Group by normalised item name
    final Map<String, List<Map<String, dynamic>>> byName = {};
    for (final raw in items) {
      final item = raw as Map<String, dynamic>;
      final name = (item['itemName'] ?? '').toString().trim().toUpperCase();
      if (name.isEmpty) continue;
      byName.putIfAbsent(name, () => []).add(item);
    }

    List<Map<String, dynamic>> results = [];

    for (final entry in byName.entries) {
      final group = entry.value;
      if (group.length < 2) continue;

      // Sort by purchase_date ascending
      group.sort((a, b) {
        final da = a['purchase_date']?.toString() ?? '';
        final db = b['purchase_date']?.toString() ?? '';
        // If dates are identical, sort by ID to maintain stable newest/oldest
        if (da == db) {
          final idA = a['itemID'] ?? 0;
          final idB = b['itemID'] ?? 0;
          return idA.compareTo(idB);
        }
        return da.compareTo(db);
      });

      final newest = group.last;
      final newPrice = parsePrice(newest['itemPrice']);
      
      // We look for ANY price in the past that is different from the current one.
      // We prefer the most recent difference to reflect the "current jump".
      Map<String, dynamic>? compareTarget;
      for (int i = group.length - 2; i >= 0; i--) {
        final prevPrice = parsePrice(group[i]['itemPrice']);
        if ((prevPrice - newPrice).abs() > 0.009) {
          compareTarget = group[i];
          break;
        }
      }

      // If we found a historical price that differs:
      if (compareTarget != null) {
        final oldPrice = parsePrice(compareTarget['itemPrice']);
        final diff = newPrice - oldPrice;
        
        results.add({
          'itemName': entry.key,
          'oldPrice': oldPrice,
          'newPrice': newPrice,
          'oldDate': compareTarget['purchase_date']?.toString() ?? 'earlier',
          'newDate': newest['purchase_date']?.toString() ?? 'recently',
          'diff': diff,
        });
      }
    }

    // Sort results by absolute magnitude of change descending (biggest news first)
    results.sort((a, b) => (b['diff'] as double).abs().compareTo((a['diff'] as double).abs()));

    //print("[DEBUG] Found ${results.length} unique items with price changes.");
    return results.isNotEmpty ? results : null;
  }

  void _showMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _menuButton(context, "All Receipts"),
              _menuButton(context, "All Items"),
              _menuButton(context, "My Basket"),
              _menuButton(context, "My Budget"),
              _menuButton(context, "Settings"),
              const Divider(),
              _menuButton(context, "Sign Out", isDestructive: true),
            ],
          ),
        );
      },
    );
  }

  Widget _menuButton(BuildContext context, String title, {bool isDestructive = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: isDestructive ? Colors.red.shade800 : Theme.of(context).colorScheme.primary,
          foregroundColor: Theme.of(context).colorScheme.onPrimary,
          minimumSize: const Size(double.infinity, 50),
        ),
        onPressed: () async {
          Navigator.pop(context);
          if (title == "All Items") {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const AllItemsPage()));
          }
          if (title == "All Receipts") {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const AllReceiptsPage()));
          }
          if (title == "My Basket") {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const InflationBasketPage()))
                .then((_) => _loadDashboardData());
          }
          if (title == "My Budget") {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const BudgetPage()))
                .then((_) => _loadDashboardData());
          }
          if (title == "Settings") {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsPage()))
                .then((_) => _loadDashboardData());
          }
          if (title == "Sign Out") {
            await _authService.logout();
            if (!mounted) return;
            Navigator.pushNamedAndRemoveUntil(this.context, '/', (route) => false);
          }
        },
        child: Text(title),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double bTotal =
        double.tryParse(_budgetSummary?['budgetTotal']?.toString() ?? '0') ?? 0;
    final double bLimit =
        double.tryParse(_budgetSummary?['budgetLimit']?.toString() ?? '0') ?? 0;
    final double rawPercent = (bLimit > 0) ? (bTotal / bLimit * 100) : 0;

    final double? inflationVal = _dashboardInsights == null
        ? null
        : (_dashboardInsights!['inflationPercent'] != null
            ? double.tryParse(_dashboardInsights!['inflationPercent'].toString())
            : null);
    final double? inflationVsNat = _dashboardInsights == null
        ? null
        : (_dashboardInsights!['inflationVsNational'] != null
            ? double.tryParse(_dashboardInsights!['inflationVsNational'].toString())
            : null);
    // National average = inflationVal - inflationVsNat (only meaningful when both exist)
    final double? nationalAvg = (inflationVal != null && inflationVsNat != null)
        ? inflationVal - inflationVsNat
        : null;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 25.0, vertical: 20.0),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                /// Branding Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    SvgPicture.asset('images/logo.svg', height: 60),
                    Text(
                      'Insights',
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 30),

                /// Budget circle + Inflation column
                Row(
                  children: [
                    /// Left: Budget circle (2/3)
                    Expanded(
                      flex: 2,
                      child: GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const BudgetPage()),
                          ).then((_) => _loadDashboardData());
                        },
                        child: Container(
                          height: 200,
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surface,
                            border: Border.all(color: Theme.of(context).colorScheme.primary, width: 3),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              SizedBox(
                                width: 150,
                                height: 150,
                                child: CircularProgressIndicator(
                                  value: (rawPercent / 100).clamp(0.0, 1.0),
                                  strokeWidth: 10,
                                  backgroundColor: Theme.of(context).colorScheme.primary.withAlpha(30),
                                  color: rawPercent > 100
                                      ? Colors.red
                                      : Theme.of(context).colorScheme.primary,
                                ),
                              ),
                              Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  // "Budget" label inside the circle
                                  Text(
                                    'Budget',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: Theme.of(context).colorScheme.onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _isLoading
                                        ? '...'
                                        : _budgetSummary != null
                                            ? '\$${bTotal.toStringAsFixed(2)}'
                                            : '\$0.00',
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w900,
                                      color: Theme.of(context).colorScheme.onSurface,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  Text(
                                    _isLoading
                                        ? '0%'
                                        : '${rawPercent.toStringAsFixed(0)}%',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: Theme.of(context).colorScheme.onSurface,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(width: 15),

                    /// Right: Inflation (1/3)
                    Expanded(
                      flex: 1,
                      child: Column(
                        children: [
                          Text(
                            'Your Inflation:',
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                                color: Theme.of(context).colorScheme.onSurface),
                          ),
                          const SizedBox(height: 10),

                          // Inflation circle
                          Container(
                            padding: const EdgeInsets.all(15),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.primary.withAlpha(20),
                              shape: BoxShape.circle,
                              border: Border.all(color: Theme.of(context).colorScheme.primary, width: 2),
                            ),
                            child: Text(
                              _isLoading
                                  ? '...'
                                  : inflationVal != null
                                      ? '${inflationVal.toStringAsFixed(0)}%'
                                      : '—%',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                          ),

                          const SizedBox(height: 6),

                          // vs national arrow — only show when we have real data
                          if (!_isLoading && inflationVsNat != null)
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  inflationVsNat >= 0
                                      ? Icons.arrow_drop_up
                                      : Icons.arrow_drop_down,
                                  color: inflationVsNat >= 0 ? Colors.red : Colors.green,
                                  size: 16,
                                ),
                                Flexible(
                                  child: Text(
                                    '${inflationVsNat.abs().toStringAsFixed(1)}% vs Nat Avg',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: Theme.of(context).colorScheme.secondary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),

                          const SizedBox(height: 4),

                          // National average in orange — only show when we have real data
                          if (!_isLoading && nationalAvg != null)
                            Text(
                              'National Avg: ${nationalAvg.toStringAsFixed(1)}%',
                              style: const TextStyle(
                                fontSize: 10,
                                color: Colors.orange,
                                fontWeight: FontWeight.bold,
                              ),
                            ),

                          const SizedBox(height: 5),

                          GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const InflationBasketPage()),
                              ).then((_) => _loadDashboardData());
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.primary,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                'view more',
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.onPrimary,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 30),

                /// ── Latest Receipt Block ──────────────────────────────
                _buildLatestReceiptBlock(),

                const SizedBox(height: 20),

                /// ── Price Change Alert Block ─────────────────────────
                _buildPriceChangeBlock(),

                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: _buildCustomBottomBar(),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Latest Receipt block
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildLatestReceiptBlock() {
    if (_isLoading) {
      return _insightBlock(
        icon: Icons.receipt_long,
        title: 'Latest Receipt',
        child: Text('Loading...', style: TextStyle(color: Theme.of(context).colorScheme.onPrimary, fontSize: 14)),
      );
    }

    if (_latestReceipt == null) {
      return _insightBlock(
        icon: Icons.receipt_long,
        title: 'Latest Receipt',
        child: Text(
          'No receipts yet. Scan your first one!',
          style: TextStyle(color: Theme.of(context).colorScheme.onPrimary, fontSize: 14),
        ),
      );
    }

    final receipt = _latestReceipt!;
    final store = receipt['store_name']?.toString() ?? 'Unknown Store';
    final date = receipt['purchase_date']?.toString() ?? 'Unknown Date';
    final total = double.tryParse(receipt['total_cost']?.toString() ?? '0') ?? 0;
    final recId = receipt['recID'] as int;

    return _insightBlock(
      icon: Icons.receipt_long,
      title: 'Latest Receipt',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            store,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onPrimary,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            date != 'Unknown Date' ? date : 'Date unknown',
            style: TextStyle(color: Theme.of(context).colorScheme.onPrimary.withAlpha(200), fontSize: 12),
          ),
          const SizedBox(height: 2),
          Text(
            '\$${total.toStringAsFixed(2)}',
            style: TextStyle(color: Theme.of(context).colorScheme.onPrimary, fontSize: 13),
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ViewReceiptPage(
                    recId: recId,
                    store: store,
                    date: date,
                  ),
                ),
              );
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                'View Receipt',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Price Change Alert block
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildPriceChangeBlock() {
    if (_isLoading) {
      return _insightBlock(
        icon: Icons.attach_money,
        title: 'Price Change Alert',
        child: Text('Loading...', style: TextStyle(color: Theme.of(context).colorScheme.onPrimary, fontSize: 14)),
      );
    }

    if (_priceChangeAlerts == null || _priceChangeAlerts!.isEmpty) {
      return _insightBlock(
        icon: Icons.attach_money,
        title: 'Price Change Alert',
        child: Text(
          'No price changes found in your items.',
          style: TextStyle(color: Theme.of(context).colorScheme.onPrimary, fontSize: 14),
        ),
      );
    }

    return _insightBlock(
      icon: Icons.attach_money,
      title: 'Price Change Alert',
      onHeaderTap: _priceChangeAlerts!.length > 1 ? () {
        final next = (_pricePageController.page?.toInt() ?? 0) + 1;
        _pricePageController.animateToPage(
          next % _priceChangeAlerts!.length,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOut,
        );
      } : null,
      child: Column(
        children: [
          SizedBox(
            height: 60,
            child: PageView.builder(
              controller: _pricePageController,
              itemCount: _priceChangeAlerts!.length,
              itemBuilder: (context, i) {
                final alert = _priceChangeAlerts![i];
                final name = alert['itemName'] as String;
                final oldPrice = alert['oldPrice'] as double;
                final newPrice = alert['newPrice'] as double;
                final oldDate = alert['oldDate'] as String;
                final newDate = alert['newDate'] as String;
                final diff = newPrice - oldPrice;
                final isIncrease = diff > 0;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$oldDate → $newDate',
                      style: TextStyle(color: Theme.of(context).colorScheme.onPrimary.withAlpha(200), fontSize: 11),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Text(
                          '\$${oldPrice.toStringAsFixed(2)}',
                          style: TextStyle(color: Theme.of(context).colorScheme.onPrimary.withAlpha(200), fontSize: 13),
                        ),
                        Text(' → ', style: TextStyle(color: Theme.of(context).colorScheme.onPrimary, fontSize: 13)),
                        Text(
                          '\$${newPrice.toStringAsFixed(2)}',
                          style: TextStyle(
                            color: isIncrease ? Colors.redAccent : Colors.greenAccent,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '(${isIncrease ? '+' : ''}\$${diff.abs().toStringAsFixed(2)})',
                          style: TextStyle(
                            color: isIncrease ? Colors.redAccent : Colors.greenAccent,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
          if (_priceChangeAlerts!.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: 8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_priceChangeAlerts!.length, (index) {
                  return AnimatedBuilder(
                    animation: _pricePageController,
                    builder: (context, child) {
                      double active = (_pricePageController.hasClients && _pricePageController.page != null)
                          ? _pricePageController.page!
                          : 0;
                      double delta = (active - index).abs();
                      double opacity = (1 - delta).clamp(0.3, 1.0);
                      return Container(
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surface.withAlpha((opacity * 255).round()),
                          shape: BoxShape.circle,
                        ),
                      );
                    },
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Shared insight block shell
  // ─────────────────────────────────────────────────────────────────────────
  Widget _insightBlock({
    required IconData icon,
    required String title,
    required Widget child,
    VoidCallback? onHeaderTap,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Theme.of(context).colorScheme.onPrimary, size: 30),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: onHeaderTap,
                  child: Row(
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      if (onHeaderTap != null)
                        Padding(
                          padding: const EdgeInsets.only(left: 8.0),
                          child: Icon(Icons.arrow_forward_ios, color: Theme.of(context).colorScheme.onPrimary, size: 12),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                child,
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomBottomBar() {
    return Container(
      height: 100,
      color: Theme.of(context).scaffoldBackgroundColor,
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          /// Upload Circle
          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                PageRouteBuilder(
                  pageBuilder: (context, animation, secondaryAnimation) =>
                      const UploadView(),
                  transitionsBuilder:
                      (context, animation, secondaryAnimation, child) {
                    const begin = Offset(0.0, 1.0);
                    const end = Offset.zero;
                    const curve = Curves.easeOutCubic;
                    var tween =
                        Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
                    return SlideTransition(
                        position: animation.drive(tween), child: child);
                  },
                ),
              );
            },
            child: Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Theme.of(context).colorScheme.primary, width: 2),
              ),
              child: Icon(Icons.upload, color: Theme.of(context).colorScheme.onSurface, size: 30),
            ),
          ),

          /// Camera Square
          GestureDetector(
            onTap: () async {
              final image = await Navigator.push(
                context,
                PageRouteBuilder(
                  pageBuilder: (context, animation, secondaryAnimation) =>
                      const CameraView(),
                  transitionsBuilder:
                      (context, animation, secondaryAnimation, child) {
                    const begin = Offset(0.0, 1.0);
                    const end = Offset.zero;
                    const curve = Curves.easeOutCubic;
                    var tween =
                        Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
                    return SlideTransition(
                        position: animation.drive(tween), child: child);
                  },
                ),
              );
              if (image != null) {
                print("Image captured: $image");
              }
            },
            child: Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(Icons.camera_alt_outlined,
                  color: Theme.of(context).colorScheme.onPrimary, size: 40),
            ),
          ),

          /// Menu Circle
          GestureDetector(
            onTap: () => _showMenu(context),
            child: Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Theme.of(context).colorScheme.primary, width: 2),
              ),
              child: Icon(Icons.menu, color: Theme.of(context).colorScheme.onSurface, size: 30),
            ),
          ),
        ],
      ),
    );
  }
}
