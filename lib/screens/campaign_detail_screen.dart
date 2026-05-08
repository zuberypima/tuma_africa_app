import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/app_colors.dart';
import '../services/api_service.dart';
import 'create_campaign_screen.dart';

class CampaignDetailScreen extends StatefulWidget {
  final int campaignId;
  final String campaignName;

  const CampaignDetailScreen({
    super.key,
    required this.campaignId,
    required this.campaignName,
  });

  @override
  State<CampaignDetailScreen> createState() => _CampaignDetailScreenState();
}

class _CampaignDetailScreenState extends State<CampaignDetailScreen> {
  Map<String, dynamic>? _campaign;
  bool _isLoading = true;
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _fetchCampaign();
  }

  Future<void> _fetchCampaign() async {
    setState(() => _isLoading = true);
    final data = await ApiService.getCampaign(widget.campaignId);
    if (mounted) {
      setState(() {
        _campaign = data;
        _isLoading = false;
      });
    }
  }

  Future<void> _sendNow() async {
    if (_campaign == null) return;
    setState(() => _isSending = true);

    final manualRecipients = (_campaign!['manual_recipients'] as List?)
        ?.map((e) => e.toString())
        .toList() ?? [];
    final groups = (_campaign!['recipient_groups'] as List?)
        ?.map((e) => e is int ? e : (e as Map)['id'] as int)
        .toList() ?? [];

    final result = await ApiService.updateCampaign(widget.campaignId, {
      'status': 'PENDING',
      'scheduled_at': null,
      'manual_recipients': manualRecipients,
      'recipient_groups': groups,
    });

    if (mounted) {
      setState(() => _isSending = false);
      if (result != null && !result.containsKey('error')) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Campaign is now sending!'),
            backgroundColor: AppColors.success,
          ),
        );
        _fetchCampaign(); // refresh to show updated status
      } else {
        final errorMsg = result?['error'] ?? 'Failed to send. Check your balance and recipients.';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMsg),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  void _reuseCampaign() {
    if (_campaign == null) return;
    final c = _campaign!;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CreateCampaignScreen(
          initialName: c['name'],
          initialMessage: c['message'],
          initialGroups: (c['recipient_groups'] as List?)?.map((e) {
            if (e is int) return e;
            if (e is Map) return e['id'] as int;
            return 0;
          }).where((id) => id != 0).toList(),
          initialManualRecipients: (c['manual_recipients'] as List?)?.map((e) => e.toString()).toList(),
          existingCampaignId: c['id'],
        ),
      ),
    ).then((_) => _fetchCampaign());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.campaignName, overflow: TextOverflow.ellipsis),
        actions: [
          if (_campaign != null)
            TextButton.icon(
              onPressed: _reuseCampaign,
              icon: const Icon(Icons.replay_outlined, size: 18),
              label: const Text('Reuse'),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _campaign == null
              ? _buildError()
              : _buildContent(),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  Widget _buildError() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline, size: 48, color: AppColors.error),
          const SizedBox(height: 12),
          const Text('Could not load campaign details.'),
          const SizedBox(height: 16),
          ElevatedButton(onPressed: _fetchCampaign, child: const Text('Retry')),
        ],
      ),
    );
  }

  Widget _buildContent() {
    final c = _campaign!;
    final status = c['status'] as String;
    final createdAt = DateTime.tryParse(c['created_at'] ?? '');
    final scheduledAt = c['scheduled_at'] != null ? DateTime.tryParse(c['scheduled_at']) : null;
    final manualRecipients = (c['manual_recipients'] as List?)?.cast<String>() ?? [];
    final groups = (c['recipient_groups'] as List?) ?? [];

    return RefreshIndicator(
      onRefresh: _fetchCampaign,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status + header card
            _buildHeaderCard(c, status, createdAt),
            const SizedBox(height: 20),

            // Message
            _buildSection(
              icon: Icons.message_outlined,
              title: 'Message',
              child: Text(
                c['message'] ?? '',
                style: const TextStyle(fontSize: 14, height: 1.6, color: AppColors.textPrimary),
              ),
            ),
            const SizedBox(height: 16),

            // Stats row
            _buildStatsRow(c),
            const SizedBox(height: 16),

            // Recipients
            if (groups.isNotEmpty || manualRecipients.isNotEmpty)
              _buildSection(
                icon: Icons.people_outline,
                title: 'Recipients',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (groups.isNotEmpty) ...[
                      Text('${groups.length} group${groups.length > 1 ? 's' : ''} selected',
                          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                      const SizedBox(height: 4),
                    ],
                    if (manualRecipients.isNotEmpty)
                      Text('${manualRecipients.length} manual number${manualRecipients.length > 1 ? 's' : ''}',
                          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                    if (manualRecipients.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: manualRecipients.take(10).map((n) => _Chip(label: n)).toList()
                          ..addAll(manualRecipients.length > 10
                              ? [_Chip(label: '+${manualRecipients.length - 10} more', faded: true)]
                              : []),
                      ),
                    ],
                  ],
                ),
              ),
            const SizedBox(height: 16),

            // Schedule
            if (scheduledAt != null)
              _buildSection(
                icon: Icons.calendar_today_outlined,
                title: 'Scheduled For',
                child: Text(
                  DateFormat('EEEE, dd MMM yyyy — HH:mm').format(scheduledAt.toLocal()),
                  style: const TextStyle(fontSize: 14, color: AppColors.textPrimary, fontWeight: FontWeight.w600),
                ),
              ),

            const SizedBox(height: 80), // space for bottom bar
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderCard(Map<String, dynamic> c, String status, DateTime? createdAt) {
    final statusInfo = _statusInfo(status);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 12, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.campaign_outlined, color: AppColors.primary, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c['name'] ?? '',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary),
                    ),
                    if (createdAt != null)
                      Text(
                        'Created ${DateFormat('dd MMM yyyy, HH:mm').format(createdAt.toLocal())}',
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: statusInfo['color'].withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(statusInfo['icon'] as IconData, color: statusInfo['color'] as Color, size: 12),
                    const SizedBox(width: 4),
                    Text(
                      statusInfo['label'] as String,
                      style: TextStyle(color: statusInfo['color'] as Color, fontWeight: FontWeight.bold, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow(Map<String, dynamic> c) {
    return Row(
      children: [
        Expanded(child: _StatTile(
          icon: Icons.people,
          label: 'Recipients',
          value: '${c['total_recipients'] ?? 0}',
          color: AppColors.info,
        )),
        const SizedBox(width: 12),
        Expanded(child: _StatTile(
          icon: Icons.account_balance_wallet_outlined,
          label: 'Total Cost',
          value: 'TSh ${c['total_cost'] ?? '0.00'}',
          color: AppColors.warning,
        )),
      ],
    );
  }

  Widget _buildSection({required IconData icon, required String title, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textPrimary)),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget? _buildBottomBar() {
    if (_campaign == null || _isLoading) return null;
    final status = _campaign!['status'] as String;

    return Container(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
      decoration: BoxDecoration(
        color: AppColors.surface,
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 12, offset: const Offset(0, -4))],
      ),
      child: SizedBox(
        width: double.infinity,
        child: (status == 'DRAFT' || status == 'SCHEDULED')
            ? ElevatedButton.icon(
                onPressed: _isSending ? null : _sendNow,
                icon: _isSending
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.flash_on, size: 18),
                label: Text(_isSending ? (status == 'DRAFT' ? 'Sending...' : 'Sending Now...') : 'Send Now'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: AppColors.success,
                ),
              )
            : ElevatedButton.icon(
                onPressed: _reuseCampaign,
                icon: const Icon(Icons.replay_outlined, size: 18),
                label: const Text('Reuse Campaign'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: AppColors.primary,
                ),
              ),
      ),
    );
  }

  Map<String, dynamic> _statusInfo(String status) {
    switch (status) {
      case 'DRAFT':
        return {'label': 'Draft', 'icon': Icons.edit_outlined, 'color': AppColors.warning};
      case 'PENDING':
        return {'label': 'Pending', 'icon': Icons.hourglass_top_outlined, 'color': AppColors.info};
      case 'SENDING':
        return {'label': 'Sending', 'icon': Icons.play_circle_outline, 'color': AppColors.success};
      case 'SCHEDULED':
        return {'label': 'Scheduled', 'icon': Icons.schedule, 'color': AppColors.primary};
      case 'COMPLETED':
        return {'label': 'Completed', 'icon': Icons.check_circle_outline, 'color': AppColors.success};
      case 'FAILED':
        return {'label': 'Failed', 'icon': Icons.error_outline, 'color': AppColors.error};
      default:
        return {'label': status, 'icon': Icons.circle_outlined, 'color': AppColors.textSecondary};
    }
  }
}

class _StatTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatTile({required this.icon, required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.15)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                const SizedBox(height: 2),
                Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textPrimary), overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final bool faded;
  const _Chip({required this.label, this.faded = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: faded ? AppColors.border : AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          color: faded ? AppColors.textSecondary : AppColors.primary,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
