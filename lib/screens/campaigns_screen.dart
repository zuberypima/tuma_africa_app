import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'create_campaign_screen.dart';
import 'campaign_detail_screen.dart';
import '../services/api_service.dart';
import 'package:intl/intl.dart';

class CampaignsScreen extends StatefulWidget {
  const CampaignsScreen({super.key});

  @override
  State<CampaignsScreen> createState() => _CampaignsScreenState();
}

class _CampaignsScreenState extends State<CampaignsScreen> {
  String _selectedFilter = 'All';
  List<dynamic> _campaigns = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchCampaigns();
  }

  Future<void> _fetchCampaigns() async {
    setState(() => _isLoading = true);
    final campaigns = await ApiService.getCampaigns();
    if (mounted) {
      setState(() {
        _campaigns = campaigns;
        _isLoading = false;
      });
    }
  }

  List<dynamic> get _filtered {
    if (_selectedFilter == 'All') return _campaigns;
    String status = _selectedFilter.toUpperCase();
    if (_selectedFilter == 'Active') {
      return _campaigns.where((c) => 
        c['status'] == 'SENDING' || 
        c['status'] == 'SCHEDULED' || 
        c['status'] == 'PENDING'
      ).toList();
    }
    return _campaigns.where((c) => c['status'] == status).toList();
  }

  @override
  Widget build(BuildContext context) {
    final total = _campaigns.length;
    final active = _campaigns.where((c) => c['status'] == 'SENDING' || c['status'] == 'SCHEDULED').length;
    final completed = _campaigns.where((c) => c['status'] == 'COMPLETED').length;
    final draft = _campaigns.where((c) => c['status'] == 'DRAFT').length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Campaigns'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CreateCampaignScreen()),
                ).then((_) => _fetchCampaigns());
              },
              icon: const Icon(Icons.add, size: 18),
              label: const Text('New'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _fetchCampaigns,
          child: _isLoading 
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildStatsRow(context, total, active, completed, draft),
                    const SizedBox(height: 28),
                    _buildFilterRow(),
                    const SizedBox(height: 20),
                    if (_filtered.isEmpty)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 40),
                          child: Text(
                            'No campaigns found',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        ),
                      )
                    else ...[
                      Text(
                        '${_filtered.length} Campaign${_filtered.length != 1 ? 's' : ''}',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 16),
                      ..._filtered.map((campaign) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _CampaignCard(
                              campaign: campaign,
                              onUpdate: _fetchCampaigns,
                            ),
                          )),
                    ],
                  ],
                ),
              ),
        ),
      ),
    );
  }

  Widget _buildStatsRow(BuildContext context, int total, int active, int completed, int draft) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final itemWidth = (constraints.maxWidth - 36) / 4;
        return Row(
          children: [
            SizedBox(width: itemWidth, child: _MiniStat(label: 'Total', value: '$total', color: AppColors.primary)),
            const SizedBox(width: 12),
            SizedBox(width: itemWidth, child: _MiniStat(label: 'Active', value: '$active', color: AppColors.success)),
            const SizedBox(width: 12),
            SizedBox(width: itemWidth, child: _MiniStat(label: 'Done', value: '$completed', color: AppColors.info)),
            const SizedBox(width: 12),
            SizedBox(width: itemWidth, child: _MiniStat(label: 'Draft', value: '$draft', color: AppColors.warning)),
          ],
        );
      },
    );
  }

  Widget _buildFilterRow() {
    const filters = ['All', 'Active', 'Completed', 'Draft', 'Failed'];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: filters.map((f) {
          final isSelected = _selectedFilter == f;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => setState(() => _selectedFilter = f),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary : AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected ? AppColors.primary : AppColors.border,
                  ),
                ),
                child: Text(
                  f,
                  style: TextStyle(
                    color: isSelected ? Colors.white : AppColors.textSecondary,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MiniStat({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.15)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _CampaignCard extends StatelessWidget {
  final Map<String, dynamic> campaign;
  final VoidCallback onUpdate;

  const _CampaignCard({
    required this.campaign,
    required this.onUpdate,
  });

  @override
  Widget build(BuildContext context) {
    final status = campaign['status'] as String;
    final recipients = campaign['total_recipients'] ?? 0;
    final createdAt = DateTime.parse(campaign['created_at']);
    final dateStr = DateFormat('MMM d, yyyy').format(createdAt);

    Color statusColor;
    IconData statusIcon;
    String statusLabel;

    switch (status) {
      case 'SENDING':
      case 'SCHEDULED':
      case 'PENDING':
        statusColor = AppColors.success;
        statusIcon = Icons.play_circle_outline;
        statusLabel = status == 'SENDING' ? 'Sending' : (status == 'SCHEDULED' ? 'Scheduled' : 'Pending');
        break;
      case 'COMPLETED':
        statusColor = AppColors.info;
        statusIcon = Icons.check_circle_outline;
        statusLabel = 'Completed';
        break;
      case 'DRAFT':
        statusColor = AppColors.warning;
        statusIcon = Icons.edit_outlined;
        statusLabel = 'Draft';
        break;
      case 'FAILED':
        statusColor = AppColors.error;
        statusIcon = Icons.error_outline;
        statusLabel = 'Failed';
        break;
      default:
        statusColor = AppColors.textSecondary;
        statusIcon = Icons.circle_outlined;
        statusLabel = status;
    }

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => CampaignDetailScreen(
              campaignId: campaign['id'] as int,
              campaignName: campaign['name'] as String,
            ),
          ),
        ).then((_) => onUpdate());
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.025),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.campaign_outlined,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      campaign['name'] as String,
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      status == 'SCHEDULED' && campaign['scheduled_at'] != null
                        ? 'Scheduled: ${DateFormat('dd MMM, HH:mm').format(DateTime.parse(campaign['scheduled_at']).toLocal())}'
                        : dateStr,
                      style: TextStyle(
                        color: status == 'SCHEDULED' ? AppColors.primary : AppColors.textSecondary,
                        fontSize: 12,
                        fontWeight: status == 'SCHEDULED' ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(statusIcon, color: statusColor, size: 12),
                    const SizedBox(width: 4),
                    Text(
                      statusLabel,
                      style: TextStyle(
                        color: statusColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  _InfoPill(label: 'Recipients', value: _formatNum(recipients)),
                  const SizedBox(width: 16),
                  _InfoPill(label: 'Cost', value: 'TSh ${campaign['total_cost']}'),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  children: [
                    Text(
                      'View',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                    SizedBox(width: 4),
                    Icon(Icons.arrow_forward_ios, size: 10, color: AppColors.primary),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    ),  // end GestureDetector child Container
    );  // end GestureDetector
  }

  String _formatNum(int n) {
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}k';
    return '$n';
  }
}

class _InfoPill extends StatelessWidget {
  final String label;
  final String value;
  const _InfoPill({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 13,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
