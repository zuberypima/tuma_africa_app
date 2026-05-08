import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../services/api_service.dart';
import 'campaign_detail_screen.dart';

class CreateCampaignScreen extends StatefulWidget {
  final String? initialName;
  final String? initialMessage;
  final List<int>? initialGroups;
  final List<String>? initialManualRecipients;
  final int? existingCampaignId;

  const CreateCampaignScreen({
    super.key,
    this.initialName,
    this.initialMessage,
    this.initialGroups,
    this.initialManualRecipients,
    this.existingCampaignId,
  });

  @override
  State<CreateCampaignScreen> createState() => _CreateCampaignScreenState();
}

class _CreateCampaignScreenState extends State<CreateCampaignScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _messageController;
  final _manualNumbersController = TextEditingController();

  int _currentStep = 0; // 0: Details, 1: Recipients
  String _campaignType = 'Bulk SMS';
  int? _selectedSenderId;
  final List<int> _selectedGroups = [];
  bool _scheduleEnabled = false;
  DateTime? _scheduledDate;
  TimeOfDay? _scheduledTime;
  int _charCount = 0;
  static const int _smsLimit = 160;

  List<dynamic> _senderIds = [];
  List<dynamic> _groups = [];
  bool _isLoading = true;
  int? _savedCampaignId; // Store the ID after first save

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _messageController = TextEditingController(text: widget.initialMessage);
    _charCount = _messageController.text.length;
    
    if (widget.initialGroups != null) {
      _selectedGroups.addAll(widget.initialGroups!);
    }
    if (widget.initialManualRecipients != null) {
      _manualNumbersController.text = widget.initialManualRecipients!.join(', ');
    }
    
    _fetchInitialData();
    _messageController.addListener(() {
      setState(() => _charCount = _messageController.text.length);
    });
  }

  Future<void> _fetchInitialData() async {
    final results = await Future.wait([
      ApiService.getSenderIds(),
      ApiService.getContactGroups(),
    ]);

    if (mounted) {
      setState(() {
        _senderIds = results[0];
        
        // Inject a default sender ID if none exist
        if (_senderIds.isEmpty) {
          _senderIds.add({
            'id': null, // Using null so the backend falls back to the default
            'name': 'Default Sender',
            'is_verified': true,
          });
        }
        
        _groups = results[1];
        _isLoading = false;
        if (_senderIds.isNotEmpty) {
          // Default to the first verified sender ID if possible
          final verified = _senderIds.where((s) => s['is_verified'] == true);
          _selectedSenderId = verified.isNotEmpty ? verified.first['id'] : _senderIds.first['id'];
        }
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _messageController.dispose();
    _manualNumbersController.dispose();
    super.dispose();
  }

  void _nextStep() {
    if (_formKey.currentState!.validate()) {
      setState(() => _currentStep = 1);
    }
  }

  void _previousStep() {
    setState(() => _currentStep = 0);
  }

  Future<void> _handleSubmit({bool isDraft = false}) async {
    final manualNumbers = _manualNumbersController.text
        .split(RegExp(r'[,\n]'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    if (_selectedGroups.isEmpty && manualNumbers.isEmpty && !isDraft) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a group or enter manual numbers')),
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

    final data = {
      'name': _nameController.text,
      'message': _messageController.text,
      'sender_id': _selectedSenderId,
      'recipient_groups': _selectedGroups,
      'manual_recipients': manualNumbers,
      'scheduled_at': scheduledAt,
      'status': isDraft ? 'DRAFT' : (scheduledAt != null ? 'SCHEDULED' : 'PENDING'),
    };

    Map<String, dynamic>? result;
    if (_savedCampaignId != null) {
      // Update existing campaign
      result = await ApiService.updateCampaign(_savedCampaignId!, data);
    } else if (widget.existingCampaignId != null && _nameController.text == widget.initialName) {
      // Reusing an existing campaign and the name hasn't changed -> update existing record
      result = await ApiService.updateCampaign(widget.existingCampaignId!, data);
      if (result != null && !result.containsKey('error')) {
        _savedCampaignId = widget.existingCampaignId;
      }
    } else {
      // Create new campaign
      result = await ApiService.createCampaign(data);
    }

    if (mounted) {
      setState(() {
        _isLoading = false;
        if (result != null) {
          _savedCampaignId = result['id'] as int?;
        }
      });
      
      if (result != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isDraft ? 'Campaign saved!' : 'Campaign sending!'),
            backgroundColor: AppColors.success,
          ),
        );
        if (isDraft && _savedCampaignId != null) {
          // Go to detail screen so user can review then send
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => CampaignDetailScreen(
                campaignId: _savedCampaignId!,
                campaignName: _nameController.text,
              ),
            ),
          );
        } else if (!isDraft) {
          Navigator.pop(context);
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to process campaign. Please check your balance.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_currentStep == 0 ? 'Create Campaign' : 'Select Recipients'),
        leading: IconButton(
          icon: Icon(_currentStep == 0 ? Icons.close : Icons.arrow_back_ios_new, size: 18),
          onPressed: () {
            if (_currentStep == 1) {
              _previousStep();
            } else {
              Navigator.pop(context);
            }
          },
        ),
        actions: [
          if (_currentStep == 0)
            TextButton(
              onPressed: () => _handleSubmit(isDraft: true),
              child: const Text('Save Draft'),
            ),
        ],
      ),
      body: SafeArea(
        child: _isLoading 
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                _buildProgressIndicator(),
                Expanded(
                  child: _currentStep == 0 ? _buildStep1() : _buildStep2(),
                ),
              ],
            ),
      ),
      bottomNavigationBar: _isLoading ? null : _buildBottomBar(),
    );
  }

  Widget _buildProgressIndicator() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Row(
        children: [
          _buildProgressDot(0, 'Details'),
          Expanded(child: Container(height: 2, color: _currentStep >= 1 ? AppColors.primary : AppColors.border)),
          _buildProgressDot(1, 'Recipients'),
        ],
      ),
    );
  }

  Widget _buildProgressDot(int step, String label) {
    final isActive = _currentStep >= step;
    return Column(
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: isActive ? AppColors.primary : AppColors.surface,
            shape: BoxShape.circle,
            border: Border.all(color: isActive ? AppColors.primary : AppColors.border, width: 2),
          ),
          child: Center(
            child: isActive 
              ? const Icon(Icons.check, size: 14, color: Colors.white)
              : Text('${step + 1}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
          ),
        ),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(fontSize: 10, color: isActive ? AppColors.primary : AppColors.textSecondary, fontWeight: isActive ? FontWeight.bold : FontWeight.normal)),
      ],
    );
  }

  Widget _buildStep1() {
    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SectionLabel(label: 'Campaign Type'),
            const SizedBox(height: 12),
            _buildTypeSelector(),
            const SizedBox(height: 24),

            const _SectionLabel(label: 'Sender ID'),
            const SizedBox(height: 12),
            _buildSenderIdDropdown(),
            const SizedBox(height: 24),

            const _SectionLabel(label: 'Campaign Name'),
            const SizedBox(height: 12),
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                hintText: 'e.g. Flash Sale Promo',
                prefixIcon: Icon(Icons.label_outline),
              ),
              validator: (v) => (v == null || v.isEmpty) ? 'Please enter a campaign name' : null,
            ),
            const SizedBox(height: 24),

            const _SectionLabel(label: 'Message'),
            const SizedBox(height: 12),
            _buildMessageField(),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildStep2() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionLabel(label: 'Select Target Groups'),
          const SizedBox(height: 16),
          _buildGroupSelector(),
          const SizedBox(height: 32),

          const _SectionLabel(label: 'Or Enter Numbers Manually'),
          const SizedBox(height: 12),
          TextFormField(
            controller: _manualNumbersController,
            maxLines: 3,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              hintText: '+255712345678, +255788123456...',
              helperText: 'Enter numbers separated by commas or new lines',
              prefixIcon: Padding(
                padding: EdgeInsets.only(bottom: 40),
                child: Icon(Icons.phone_outlined),
              ),
            ),
          ),
          const SizedBox(height: 32),

          _buildScheduleSection(),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, -5)),
        ],
      ),
      child: Row(
        children: [
          if (_currentStep == 1) ...[
            Expanded(
              child: OutlinedButton(
                onPressed: () => _handleSubmit(isDraft: true),
                child: const Text('Draft'),
              ),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            flex: 2,
            child: ElevatedButton(
              onPressed: () {
                if (_currentStep == 0) {
                  _nextStep();
                } else {
                  _handleSubmit(isDraft: false);
                }
              },
              child: Text(
                _currentStep == 0 
                  ? 'Next: Choose Recipients' 
                  : (_scheduleEnabled ? 'Schedule Campaign' : 'Send Now')
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypeSelector() {
    final types = [
      {'label': 'Bulk SMS', 'icon': Icons.send},
      {'label': 'Reminder', 'icon': Icons.schedule},
    ];

    return Row(
      children: types.map((t) {
        final isSelected = _campaignType == t['label'];
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: t['label'] == 'Bulk SMS' ? 12 : 0),
            child: GestureDetector(
              onTap: () => setState(() => _campaignType = t['label'] as String),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary : AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isSelected ? AppColors.primary : AppColors.border,
                    width: isSelected ? 1.5 : 1,
                  ),
                ),
                child: Column(
                  children: [
                    Icon(
                      t['icon'] as IconData,
                      color: isSelected ? Colors.white : AppColors.textSecondary,
                      size: 24,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      t['label'] as String,
                      style: TextStyle(
                        color: isSelected ? Colors.white : AppColors.textSecondary,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildSenderIdDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int?>(
          value: _selectedSenderId,
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down, color: AppColors.textSecondary),
          items: _senderIds.map((s) {
            return DropdownMenuItem<int?>(
              value: s['id'] as int?,
              child: Text('${s['name']} ${s['is_verified'] ? '✅' : '⏳'}'),
            );
          }).toList(),
          onChanged: (val) {
            setState(() => _selectedSenderId = val);
          },
          hint: const Text('Select Sender ID'),
        ),
      ),
    );
  }

  Widget _buildGroupSelector() {
    if (_groups.isEmpty) {
      return Center(
        child: Column(
          children: [
            Icon(Icons.group_off_outlined, size: 48, color: AppColors.textSecondary.withValues(alpha: 0.3)),
            const SizedBox(height: 12),
            const Text('No contact groups found', style: TextStyle(color: AppColors.textSecondary)),
          ],
        ),
      );
    }
    return Column(
      children: _groups.map((g) {
        final isSelected = _selectedGroups.contains(g['id']);
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary.withValues(alpha: 0.05) : AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: isSelected ? AppColors.primary : AppColors.border, width: isSelected ? 1.5 : 1),
          ),
          child: CheckboxListTile(
            title: Text(g['name'], style: TextStyle(fontWeight: isSelected ? FontWeight.bold : FontWeight.normal, color: isSelected ? AppColors.primary : AppColors.textPrimary)),
            subtitle: Text('${g['contact_count'] ?? 0} recipients', style: TextStyle(fontSize: 12, color: isSelected ? AppColors.primary.withValues(alpha: 0.7) : AppColors.textSecondary)),
            value: isSelected,
            activeColor: AppColors.primary,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            onChanged: (selected) {
              setState(() {
                if (selected == true) {
                  _selectedGroups.add(g['id']);
                } else {
                  _selectedGroups.remove(g['id']);
                }
              });
            },
          ),
        );
      }).toList(),
    );
  }

  Widget _buildMessageField() {
    final smsParts = (_charCount / _smsLimit).ceil().clamp(1, 99);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: _messageController,
          maxLines: 5,
          decoration: const InputDecoration(
            hintText: 'Type your SMS message here...',
            alignLabelWithHint: true,
          ),
          validator: (v) => (v == null || v.isEmpty) ? 'Please enter a message' : null,
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '$smsParts SMS part${smsParts > 1 ? 's' : ''}',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            Text(
              '$_charCount / $_smsLimit',
              style: TextStyle(
                fontSize: 12,
                color: _charCount > _smsLimit ? AppColors.error : AppColors.textSecondary,
                fontWeight: _charCount > _smsLimit ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildScheduleSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.calendar_today, color: AppColors.primary, size: 18),
                  ),
                  const SizedBox(width: 12),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Schedule', style: TextStyle(fontWeight: FontWeight.w600)),
                      Text(
                        'Send at a specific time',
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
              Switch(
                value: _scheduleEnabled,
                onChanged: (v) => setState(() => _scheduleEnabled = v),
                activeThumbColor: AppColors.primary,
                activeTrackColor: AppColors.primary.withValues(alpha: 0.4),
              ),
            ],
          ),
          if (_scheduleEnabled) ...[
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _SchedulePicker(
                    label: _scheduledDate != null
                        ? '${_scheduledDate!.day}/${_scheduledDate!.month}/${_scheduledDate!.year}'
                        : 'Select Date',
                    icon: Icons.calendar_month_outlined,
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: DateTime.now(),
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                        builder: (ctx, child) => Theme(
                          data: Theme.of(ctx).copyWith(
                            colorScheme: ColorScheme.light(primary: AppColors.primary),
                          ),
                          child: child!,
                        ),
                      );
                      if (picked != null) setState(() => _scheduledDate = picked);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _SchedulePicker(
                    label: _scheduledTime != null ? _scheduledTime!.format(context) : 'Select Time',
                    icon: Icons.access_time_outlined,
                    onTap: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay.now(),
                        builder: (ctx, child) => Theme(
                          data: Theme.of(ctx).copyWith(
                            colorScheme: ColorScheme.light(primary: AppColors.primary),
                          ),
                          child: child!,
                        ),
                      );
                      if (picked != null) setState(() => _scheduledTime = picked);
                    },
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
    );
  }
}

class _SchedulePicker extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _SchedulePicker({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primary, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: label.contains('Select') ? AppColors.textSecondary : AppColors.textPrimary,
                  fontSize: 13,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
