import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'campaigns_screen.dart';
import '../services/api_service.dart';
import 'package:intl/intl.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  String _selectedFilter = 'Last 7 Days';
  List<dynamic> _campaigns = [];
  bool _isLoading = true;
  int _totalSent = 0;
  double _deliveredRate = 0;
  double _failedRate = 0;

  @override
  void initState() {
    super.initState();
    _fetchReports();
  }

  Future<void> _fetchReports() async {
    setState(() => _isLoading = true);
    final campaigns = await ApiService.getCampaigns();
    
    if (mounted) {
      int sent = 0;
      int completed = 0;
      int failed = 0;

      for (var c in campaigns) {
        final recipients = c['total_recipients'] ?? 0;
        sent += recipients as int;
        if (c['status'] == 'COMPLETED') completed += recipients;
        if (c['status'] == 'FAILED') failed += recipients;
      }

      setState(() {
        _campaigns = campaigns;
        _totalSent = sent;
        _deliveredRate = sent > 0 ? (completed / sent) * 100 : 0;
        _failedRate = sent > 0 ? (failed / sent) * 100 : 0;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports'),
        actions: [
          IconButton(
            icon: const Icon(Icons.file_download_outlined),
            onPressed: () {},
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _fetchReports,
          child: _isLoading 
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Date Filter
                    _buildDateFilter(),
                    const SizedBox(height: 24),
      
                    // Delivery Overview Grid
                    _buildDeliveryOverview(),
                    const SizedBox(height: 32),
      
                    // Mocked Chart Section
                    Text(
                      'Volume Overview',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 16),
                    _buildMockChart(context),
                    const SizedBox(height: 32),
      
                    // Campaign Performance List
                    Text(
                      'Campaign Performance',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 16),
                    if (_campaigns.isEmpty)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.only(top: 40),
                          child: Text('No campaign data available'),
                        ),
                      )
                    else
                      _buildCampaignList(),
                  ],
                ),
              ),
        ),
      ),
    );
  }

  Widget _buildDateFilter() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: [
          _FilterChip(
            label: 'Today',
            isSelected: _selectedFilter == 'Today',
            onTap: () => setState(() => _selectedFilter = 'Today'),
          ),
          const SizedBox(width: 8),
          _FilterChip(
            label: 'Last 7 Days',
            isSelected: _selectedFilter == 'Last 7 Days',
            onTap: () => setState(() => _selectedFilter = 'Last 7 Days'),
          ),
          const SizedBox(width: 8),
          _FilterChip(
            label: 'This Month',
            isSelected: _selectedFilter == 'This Month',
            onTap: () => setState(() => _selectedFilter = 'This Month'),
          ),
          const SizedBox(width: 8),
          _FilterChip(
            label: 'Custom',
            isSelected: _selectedFilter == 'Custom',
            onTap: () => setState(() => _selectedFilter = 'Custom'),
          ),
        ],
      ),
    );
  }

  Widget _buildDeliveryOverview() {
    return Row(
      children: [
        Expanded(
          child: _OverviewCard(
            title: 'Total Sent',
            value: _totalSent > 1000 ? '${(_totalSent/1000).toStringAsFixed(1)}k' : '$_totalSent',
            color: AppColors.primary,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _OverviewCard(
            title: 'Delivered',
            value: '${_deliveredRate.toStringAsFixed(0)}%',
            color: AppColors.success,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _OverviewCard(
            title: 'Failed',
            value: '${_failedRate.toStringAsFixed(0)}%',
            color: AppColors.error,
          ),
        ),
      ],
    );
  }

  Widget _buildMockChart(BuildContext context) {
    final chartData = [0.4, 0.7, 0.5, 0.9, 0.6, 0.8, 1.0];
    final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return Container(
      height: 220,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(chartData.length, (index) {
          return Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Container(
                width: 24,
                height: 150 * chartData[index],
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: index == 6 ? 1.0 : 0.4),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(6),
                    topRight: Radius.circular(6),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                days[index],
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: index == 6 ? FontWeight.bold : FontWeight.normal,
                      color: index == 6 ? AppColors.textPrimary : AppColors.textSecondary,
                    ),
              ),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildCampaignList() {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _campaigns.length > 5 ? 5 : _campaigns.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final campaign = _campaigns[index];
        final name = campaign['title'] ?? 'Untitled Campaign';
        final sent = campaign['total_recipients']?.toString() ?? '0';
        final status = campaign['status'] ?? 'UNKNOWN';
        
        DateTime? createdAt;
        if (campaign['created_at'] != null) {
          createdAt = DateTime.parse(campaign['created_at']);
        }
        final dateStr = createdAt != null ? DateFormat('MMM d').format(createdAt) : 'Unknown';

        return InkWell(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CampaignsScreen()),
          ),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border, width: 1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      dateStr,
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _InfoCol(label: 'Sent', value: sent),
                    _InfoCol(
                      label: 'Status',
                      value: status,
                      valueColor: status == 'COMPLETED' ? AppColors.success : AppColors.warning,
                    ),
                    Icon(Icons.chevron_right, color: AppColors.textSecondary, size: 18),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : AppColors.textPrimary,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

class _OverviewCard extends StatelessWidget {
  final String title;
  final String value;
  final Color color;

  const _OverviewCard({
    required this.title,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.2), width: 1),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: color.withValues(alpha: 0.8),
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}

class _InfoCol extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _InfoCol({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: valueColor ?? AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
