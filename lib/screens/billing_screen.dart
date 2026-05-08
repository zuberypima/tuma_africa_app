import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../services/auth_service.dart';
import '../services/api_service.dart';
import 'package:intl/intl.dart';

class BillingScreen extends StatefulWidget {
  const BillingScreen({super.key});

  @override
  State<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends State<BillingScreen> {
  Map<String, dynamic>? _profile;
  List<dynamic> _realTransactions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    setState(() => _isLoading = true);
    final results = await Future.wait([
      AuthService.getProfile(),
      ApiService.getTransactions(),
    ]);
    
    if (mounted) {
      setState(() {
        _profile = results[0] as Map<String, dynamic>?;
        _realTransactions = results[1] as List<dynamic>;
        _isLoading = false;
      });
    }
  }

  final _plans = [
    {
      'name': 'Basic Plan',
      'price': 'TSh 25',
      'period': '/SMS',
      'credits': '100 - 5,000 Volume',
      'color': 0xFF0EA5E9,
      'features': ['Standard delivery', 'Basic reporting', 'Contact groups'],
    },
    {
      'name': 'Popular Plan',
      'price': 'TSh 22',
      'period': '/SMS',
      'credits': '5,001 - 10,000 Volume',
      'color': 0xFF1A56DB,
      'features': ['Priority delivery', 'Analytics dashboard', 'Scheduled campaigns'],
      'badge': 'Popular',
    },
    {
      'name': 'Ultimate Plan',
      'price': 'TSh 20',
      'period': '/SMS',
      'credits': '10,001+ Volume',
      'color': 0xFF7C3AED,
      'features': ['Instant delivery', 'Dedicated support', 'API & Webhooks'],
    },
  ];

  @override
  Widget build(BuildContext context) {
    final balance = _profile?['credit_balance']?.toString() ?? '0';
    final currentPlan = _profile?['subscription_plan'] ?? 'FREE';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Billing & Plans'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _fetchData,
          child: _isLoading 
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Credit Balance Card
                _buildBalanceCard(context, balance, currentPlan),
                const SizedBox(height: 32),

                // Plans Section
                Text('Choose Your Plan',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text('Upgrade or downgrade anytime.',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                const SizedBox(height: 16),
                ..._plans.map((plan) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _PlanCard(
                        plan: plan,
                        isCurrent: plan['name'].toString().toUpperCase() == currentPlan.toString().toUpperCase(),
                        onTap: () {
                          if (plan['name'].toString().toUpperCase() != currentPlan.toString().toUpperCase()) {
                            _showUpgradeDialog(context, plan['name'] as String, plan['price'] as String);
                          }
                        },
                      ),
                    )),

                const SizedBox(height: 32),

                // Transaction History
                Text('Transaction History',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: _realTransactions.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(32.0),
                          child: Center(child: Text('No transactions found')),
                        )
                      : ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _realTransactions.length,
                          separatorBuilder: (_, __) => const Divider(height: 1, indent: 16, endIndent: 16),
                          itemBuilder: (context, index) {
                            final tx = _realTransactions[index];
                            final isTopUp = tx['type'] == 'TOPUP';
                            
                            DateTime? date;
                            if (tx['created_at'] != null) {
                              date = DateTime.tryParse(tx['created_at']);
                            }

                            return ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                              leading: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: isTopUp
                                      ? AppColors.success.withValues(alpha: 0.1)
                                      : AppColors.primary.withValues(alpha: 0.08),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  isTopUp ? Icons.add : Icons.receipt_long_outlined,
                                  color: isTopUp ? AppColors.success : AppColors.primary,
                                  size: 18,
                                ),
                              ),
                              title: Text(tx['description'] ?? (isTopUp ? 'Wallet Top-up' : 'SMS Deduction'),
                                  style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
                              subtitle: Text(
                                  date != null ? DateFormat('MMM dd, yyyy HH:mm').format(date) : 'Recently',
                                  style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                              trailing: Text(
                                '${isTopUp ? '+' : '-'}${tx['amount']}',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: isTopUp ? AppColors.success : AppColors.textPrimary,
                                  fontSize: 14,
                                ),
                              ),
                            );
                          },
                        ),
                ),
                const SizedBox(height: 48),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBalanceCard(BuildContext context, String balance, String plan) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary, const Color(0xFF0F3591)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Available Credits',
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 13)),
                  const SizedBox(height: 4),
                   const Text('2,450', // Still static for UI design
                      style: TextStyle(
                          color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold)),
                  Text('$balance TSh remaining',
                      style: const TextStyle(color: Colors.white70, fontSize: 12)),
                  const SizedBox(height: 4),
                  if (_profile?['sms_price'] != null)
                    Text('Current rate: ${_profile!['sms_price']} TSh / SMS',
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 11, fontStyle: FontStyle.italic)),
                ],
              ),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.account_balance_wallet_outlined,
                    color: Colors.white, size: 28),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: 2450 / 5000,
              backgroundColor: Colors.white.withValues(alpha: 0.2),
              color: Colors.white,
              minHeight: 6,
            ),
          ),
          const SizedBox(height: 6),
          Text('2,450 of 5,000 credits used',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 11)),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _showTopUpDialog(context),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Top Up Credits'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.primary,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showTopUpDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(24, 20, 24, 40 + MediaQuery.of(ctx).viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text('Top Up Credits',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text('Enter the amount you wish to top up.',
                style: TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: 24),
            _CustomAmountInput(onPay: (amount) {
              Navigator.pop(ctx);
              _processPayment(amount);
            }),
          ],
        ),
      ),
    );
  }

  Future<void> _processPayment(int amount) async {
    final userPhone = _profile?['phone_number'] ?? '';
    setState(() => _isLoading = true);
    final result = await ApiService.topUpWallet(
      amount: amount,
      phone: userPhone,
    );
    setState(() => _isLoading = false);

    if (!mounted) return;
    if (result != null && result['message'] != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result['message']),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to initiate top-up'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _showUpgradeDialog(BuildContext context, String planName, String price) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Switch to $planName', style: const TextStyle(fontWeight: FontWeight.bold)),
        content: Text('You will be charged $price/month starting from your next billing cycle.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Switched to $planName plan!'),
                  backgroundColor: AppColors.success,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              );
            },
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }
}

class _CustomAmountInput extends StatefulWidget {
  final Function(int) onPay;
  const _CustomAmountInput({required this.onPay});

  @override
  State<_CustomAmountInput> createState() => _CustomAmountInputState();
}

class _CustomAmountInputState extends State<_CustomAmountInput> {
  final _controller = TextEditingController();
  int _amount = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    double calculateCredits(int tsh) {
      if (tsh <= 0) return 0;
      // Solve for Volume based on TSh and tiered rates
      // Tier 1: Up to 5,000 SMS @ 25 TSh = 125,000 TSh
      // Tier 2: 5,001 to 10,000 SMS @ 22 TSh = 110,011 to 220,000 TSh
      // Tier 3: 10,001+ SMS @ 20 TSh = 200,020+ TSh
      
      // Note: There are overlaps/incentives to pay more. 
      // We'll use the most favorable rate for the user based on the amount.
      if (tsh >= 200000) return tsh / 20;
      if (tsh >= 110000) return tsh / 22;
      return tsh / 25;
    }

    final credits = calculateCredits(_amount);
    final isValid = _amount >= 1000;

    return Column(
      children: [
        TextField(
          controller: _controller,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            hintText: 'e.g. 15,000',
            suffixText: 'TSh',
            prefixIcon: const Icon(Icons.account_balance_wallet_outlined),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onChanged: (val) {
            setState(() {
              _amount = int.tryParse(val.replaceAll(',', '')) ?? 0;
            });
          },
        ),
        if (_amount > 0) ...[
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Estimated Credits:', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
              Text('${credits.floor()} Credits', 
                  style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary)),
            ],
          ),
        ],
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: isValid ? () => widget.onPay(_amount) : null,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Top Up Custom Amount', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }
}

class _PlanCard extends StatelessWidget {
  final Map<String, dynamic> plan;
  final bool isCurrent;
  final VoidCallback onTap;

  const _PlanCard({required this.plan, required this.isCurrent, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = Color(plan['color'] as int);
    final features = plan['features'] as List<String>;
    final badge = plan['badge'] as String?;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isCurrent ? color.withValues(alpha: 0.05) : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isCurrent ? color : AppColors.border,
            width: isCurrent ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Text(plan['name'] as String,
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16, color: color)),
                    if (badge != null) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(badge,
                            style: const TextStyle(
                                color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ],
                ),
                RichText(
                  text: TextSpan(
                    children: [
                      TextSpan(
                        text: plan['price'] as String,
                        style: TextStyle(
                            color: color, fontWeight: FontWeight.bold, fontSize: 20),
                      ),
                      TextSpan(
                        text: plan['period'] as String,
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(plan['credits'] as String,
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
            const SizedBox(height: 12),
            ...features.map((f) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Icon(Icons.check_circle, color: color, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(f,
                            style: const TextStyle(fontSize: 13),
                            overflow: TextOverflow.ellipsis),
                      ),
                    ],
                  ),
                )),
            if (!isCurrent) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: onTap,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: color,
                    side: BorderSide(color: color),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  child: Text('Switch to ${plan['name']}',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
