import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../theme/app_colors.dart';
import '../services/auth_service.dart';
import 'main_layout.dart';
import 'templates_screen.dart';
import 'campaign_detail_screen.dart';
import 'quick_sms_screen.dart';
import 'billing_screen.dart';
import '../services/api_service.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  Map<String, dynamic>? _profile;
  List<dynamic> _recentCampaigns = [];
  List<dynamic> _allCampaigns = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchDashboardData();
  }

  Future<void> _fetchDashboardData() async {
    setState(() => _isLoading = true);
    final results = await Future.wait([
      AuthService.getProfile(),
      ApiService.getCampaigns(),
    ]);

    if (mounted) {
      final allCampaigns = results[1] as List<dynamic>;
      setState(() {
        _profile = results[0] as Map<String, dynamic>?;
        _allCampaigns = allCampaigns;
        _recentCampaigns = allCampaigns.take(3).toList();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final balance = _profile?['credit_balance']?.toString() ?? '0.00';
    final phone = _profile?['phone_number'] ?? 'Loading...';
    final plan = _profile?['subscription_plan'] ?? 'FREE';

    // Compute stats from all campaigns
    final runningCount = _allCampaigns.where((c) =>
        c['status'] == 'SENDING' ||
        c['status'] == 'PENDING' ||
        c['status'] == 'SCHEDULED').length;

    final now = DateTime.now();
    final thisMonthSent = _allCampaigns
        .where((c) {
          if (c['status'] != 'COMPLETED') return false;
          final createdAt = DateTime.tryParse(c['created_at'] ?? '') ?? DateTime(2000);
          return createdAt.year == now.year && createdAt.month == now.month;
        })
        .fold<int>(0, (sum, c) => sum + (c['total_recipients'] as int? ?? 0));

    return Scaffold(
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : Stack(
            children: [
          // Background Top Section
          Container(
            height: 200,
            decoration: BoxDecoration(
              color: AppColors.surface,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            padding: const EdgeInsets.only(top: 60, left: 24, right: 24),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                        child: const Icon(Icons.person, color: AppColors.primary),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Welcome back!',
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                            ),
                            Text(
                              phone,
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.bold,
                                  ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.notifications_none, color: AppColors.primary),
                    onPressed: () {},
                  ),
                ),
              ],
            ),
          ),
          
          // Foreground Scrollable Content
          SafeArea(
            child: RefreshIndicator(
              onRefresh: _fetchDashboardData,
              child: Padding(
                padding: const EdgeInsets.only(top: 70),
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Column(
                    children: [
                      // Main White Card containing Grid and Quick Access
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 20,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildStatsGrid(context, balance, plan, runningCount, thisMonthSent),
                              const SizedBox(height: 32),
                              Text(
                                'Quick access',
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                              ),
                              const SizedBox(height: 16),
                              _buildQuickAccessGrid(context, ref),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      
                      // Recent Activities
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Recent Activities',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                            const SizedBox(height: 16),
                            _buildRecentActivities(),
                            const SizedBox(height: 32),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsGrid(BuildContext context, String balance, String plan, int runningCount, int thisMonthSent) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 500;
        final crossAxisCount = isWide ? 4 : 2;
        final spacing = 16.0;
        final itemWidth = (constraints.maxWidth - (crossAxisCount - 1) * spacing) / crossAxisCount;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            SizedBox(
              width: itemWidth,
              child: _StatCard(
                title: 'SMS Balance',
                value: balance,
                subtitle: 'Credits',
                icon: Icons.account_balance_wallet,
                color: AppColors.info,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const BillingScreen()),
                ),
              ),
            ),
            SizedBox(
              width: itemWidth,
              child: _StatCard(
                title: 'Plan Type',
                value: plan,
                subtitle: 'Active',
                icon: Icons.star_border_rounded,
                color: AppColors.warning,
              ),
            ),
            SizedBox(
              width: itemWidth,
              child: _StatCard(
                title: 'Sent',
                value: thisMonthSent.toString(),
                subtitle: 'This Month',
                icon: Icons.send,
                color: AppColors.success,
              ),
            ),
            SizedBox(
              width: itemWidth,
              child: _StatCard(
                title: 'Running',
                value: runningCount.toString(),
                subtitle: 'Campaigns',
                icon: Icons.campaign,
                color: AppColors.secondary,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildQuickAccessGrid(BuildContext context, WidgetRef ref) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 500;
        final crossAxisCount = isWide ? 4 : 2;
        final spacing = 12.0;
        final itemWidth = (constraints.maxWidth - (crossAxisCount - 1) * spacing) / crossAxisCount;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            SizedBox(
              width: itemWidth,
              child: _QuickAccessButton(
                title: 'Quick SMS',
                icon: Icons.flash_on,
                color: AppColors.primary,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const QuickSmsScreen()),
                ),
              ),
            ),
            SizedBox(
              width: itemWidth,
              child: _QuickAccessButton(
                title: 'Templates',
                icon: Icons.description_outlined,
                color: Colors.orange,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const TemplatesScreen()),
                ),
              ),
            ),
            SizedBox(
              width: itemWidth,
              child: _QuickAccessButton(
                title: 'Buy Credits',
                icon: Icons.shopping_cart,
                color: AppColors.info,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const BillingScreen()),
                ),
              ),
            ),
            SizedBox(
              width: itemWidth,
              child: _QuickAccessButton(
                title: 'History',
                icon: Icons.history,
                color: Colors.purple,
                onTap: () => ref.read(navigationIndexProvider.notifier).setIndex(1),
              ),
            ),
            SizedBox(
              width: itemWidth,
              child: _QuickAccessButton(
                title: 'Import',
                icon: Icons.contact_phone_outlined,
                color: Colors.indigo,
                onTap: () => ref.read(navigationIndexProvider.notifier).setIndex(2),
              ),
            ),
            SizedBox(
              width: itemWidth,
              child: _QuickAccessButton(
                title: 'Reports',
                icon: Icons.bar_chart,
                color: AppColors.warning,
                onTap: () => ref.read(navigationIndexProvider.notifier).setIndex(3),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildRecentActivities() {
    if (_recentCampaigns.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Icon(Icons.history, size: 40, color: AppColors.border.withValues(alpha: 0.5)),
            const SizedBox(height: 12),
            Text(
              'No recent activities',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ],
        ),
      );
    }

    return Column(
      children: _recentCampaigns.map((campaign) {
        final status = campaign['status'] as String;
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.campaign_outlined, color: AppColors.primary, size: 20),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      campaign['name'],
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      status,
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
                    ),
                  ],
                ),
              ),
                  TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CampaignDetailScreen(
                            campaignId: campaign['id'] as int,
                            campaignName: campaign['name'] as String,
                          ),
                        ),
                      ).then((_) => _fetchDashboardData());
                    },
                    child: const Text('View'),
                  ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  const _StatCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        value,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.bold,
                            ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickAccessButton extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _QuickAccessButton({
    required this.title,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 8),
            Text(
              title,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.bold,
                  ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
