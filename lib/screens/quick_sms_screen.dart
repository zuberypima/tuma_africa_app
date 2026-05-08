import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../services/api_service.dart';
import 'campaign_detail_screen.dart';
import 'package:intl/intl.dart';

class QuickSmsScreen extends StatefulWidget {
  const QuickSmsScreen({super.key});

  @override
  State<QuickSmsScreen> createState() => _QuickSmsScreenState();
}

class _QuickSmsScreenState extends State<QuickSmsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _toController = TextEditingController();
  final _messageController = TextEditingController();

  int? _selectedSenderId;
  List<dynamic> _senderIds = [];
  bool _isLoading = false;
  int _charCount = 0;
  static const int _smsLimit = 160;

  // Scheduling state
  bool _scheduleEnabled = false;
  DateTime? _scheduledDate;
  TimeOfDay? _scheduledTime;

  @override
  void initState() {
    super.initState();
    _fetchSenderIds();
    _messageController.addListener(() {
      setState(() => _charCount = _messageController.text.length);
    });
  }

  Future<void> _fetchSenderIds() async {
    final ids = await ApiService.getSenderIds();
    if (mounted) {
      setState(() {
        _senderIds = ids;
        if (_senderIds.isNotEmpty) {
          final verified = _senderIds.where((s) => s['is_verified'] == true);
          _selectedSenderId = verified.isNotEmpty ? verified.first['id'] : _senderIds.first['id'];
        }
      });
    }
  }

  @override
  void dispose() {
    _toController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _handleSend() async {
    if (!_formKey.currentState!.validate()) return;

    final recipients = _toController.text
        .split(RegExp(r'[,\n]'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    if (recipients.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter at least one recipient')),
      );
      return;
    }

    setState(() => _isLoading = true);

    String? scheduledAt;
    if (_scheduleEnabled && _scheduledDate != null && _scheduledTime != null) {
      final dt = DateTime(
        _scheduledDate!.year,
        _scheduledDate!.month,
        _scheduledDate!.day,
        _scheduledTime!.hour,
        _scheduledTime!.minute,
      );
      scheduledAt = dt.toUtc().toIso8601String();
    }

    // Send as campaign (SCHEDULED or PENDING)
    final data = {
      'name': 'Quick SMS - ${DateFormat('dd MMM, HH:mm').format(DateTime.now())}',
      'message': _messageController.text,
      'sender_id': _selectedSenderId,
      'recipient_groups': [],
      'manual_recipients': recipients,
      if (scheduledAt != null) 'scheduled_at': scheduledAt,
      'status': scheduledAt != null ? 'SCHEDULED' : 'PENDING',
    };

    final result = await ApiService.createCampaign(data);
    setState(() => _isLoading = false);

    if (!mounted) return;

      if (result != null) {
        final campaignId = result['id'] as int?;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(scheduledAt != null 
                ? 'SMS scheduled for ${DateFormat('MMM dd, HH:mm').format(DateTime.parse(scheduledAt).toLocal())}' 
                : 'SMS sent successfully!'),
            backgroundColor: AppColors.success,
            duration: const Duration(seconds: 6),
          action: campaignId != null
              ? SnackBarAction(
                  label: 'Save as Campaign',
                  textColor: Colors.white,
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CampaignDetailScreen(
                          campaignId: campaignId,
                          campaignName: result['name'] as String? ?? 'Quick SMS',
                        ),
                      ),
                    );
                  },
                )
              : null,
        ),
      );
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to send. Please check your balance.'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final smsParts = (_charCount / _smsLimit).ceil().clamp(1, 99);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Quick SMS'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Direct Messaging',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                    const SizedBox(height: 8),
                    Text('Send a message instantly to any number.',
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 14)),
                    const SizedBox(height: 32),

                    const _Label(text: 'Sender ID'),
                    const SizedBox(height: 8),
                    _buildSenderIdDropdown(),
                    const SizedBox(height: 24),

                    const _Label(text: 'Recipients'),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _toController,
                      maxLines: 2,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        hintText: '+255712345678, +255788123456...',
                        helperText: 'Separate numbers with commas or new lines',
                      ),
                      validator: (v) =>
                          (v == null || v.isEmpty) ? 'Enter at least one number' : null,
                    ),
                    const SizedBox(height: 24),

                    const _Label(text: 'Message'),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _messageController,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        hintText: 'Type your message...',
                      ),
                      validator: (v) =>
                          (v == null || v.isEmpty) ? 'Message cannot be empty' : null,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('$smsParts SMS part${smsParts > 1 ? 's' : ''}',
                            style: const TextStyle(fontSize: 12)),
                        Text('$_charCount / $_smsLimit',
                            style: TextStyle(
                                fontSize: 12,
                                color: _charCount > _smsLimit
                                    ? AppColors.error
                                    : AppColors.textSecondary)),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Schedule Toggle
                    _buildScheduleSection(),
                    const SizedBox(height: 48),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _handleSend,
                        icon: Icon(_scheduleEnabled ? Icons.schedule : Icons.flash_on, size: 18),
                        label: Text(_scheduleEnabled ? 'Schedule Message' : 'Send Now'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          backgroundColor: AppColors.success,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildScheduleSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const _Label(text: 'Schedule Delivery'),
            Switch.adaptive(
              value: _scheduleEnabled,
              activeTrackColor: AppColors.primary.withValues(alpha: 0.5),
              activeThumbColor: AppColors.primary,
              onChanged: (val) => setState(() => _scheduleEnabled = val),
            ),
          ],
        ),
        if (_scheduleEnabled) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: _scheduledDate ?? DateTime.now(),
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (d != null) setState(() => _scheduledDate = d);
                  },
                  icon: const Icon(Icons.calendar_today, size: 16),
                  label: Text(_scheduledDate == null
                      ? 'Select Date'
                      : DateFormat('MMM dd, yyyy').format(_scheduledDate!)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final t = await showTimePicker(
                      context: context,
                      initialTime: _scheduledTime ?? TimeOfDay.now(),
                    );
                    if (t != null) setState(() => _scheduledTime = t);
                  },
                  icon: const Icon(Icons.access_time, size: 16),
                  label: Text(_scheduledTime == null
                      ? 'Select Time'
                      : _scheduledTime!.format(context)),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildSenderIdDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: _selectedSenderId,
          isExpanded: true,
          hint: const Text('Select Sender ID'),
          items: _senderIds.map((s) {
            return DropdownMenuItem<int>(
              value: s['id'],
              child: Row(
                children: [
                  Text(s['name'], style: const TextStyle(fontWeight: FontWeight.w500)),
                  if (s['is_verified'] == true) ...[
                    const SizedBox(width: 6),
                    const Icon(Icons.verified, color: AppColors.success, size: 14),
                  ],
                ],
              ),
            );
          }).toList(),
          onChanged: (val) => setState(() => _selectedSenderId = val),
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  final String text;
  const _Label({required this.text});

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.bold,
        color: AppColors.textSecondary,
        letterSpacing: 1.1,
      ),
    );
  }
}
