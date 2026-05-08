import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../services/api_service.dart';
import 'create_campaign_screen.dart';

class TemplatesScreen extends StatefulWidget {
  const TemplatesScreen({super.key});

  @override
  State<TemplatesScreen> createState() => _TemplatesScreenState();
}

class _TemplatesScreenState extends State<TemplatesScreen> {
  List<dynamic> _templates = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchTemplates();
  }

  Future<void> _fetchTemplates() async {
    setState(() => _isLoading = true);
    final templates = await ApiService.getTemplates();
    if (mounted) {
      setState(() {
        _templates = templates;
        _isLoading = false;
      });
    }
  }

  void _showAddTemplateDialog() {
    final nameController = TextEditingController();
    final messageController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Template'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Template Name'),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: messageController,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'SMS Message'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (nameController.text.isEmpty || messageController.text.isEmpty) return;
              final result = await ApiService.createTemplate({
                'name': nameController.text,
                'message': messageController.text,
              });
              if (result != null && ctx.mounted) {
                _fetchTemplates();
                Navigator.pop(ctx);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Campaign Templates'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _showAddTemplateDialog,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _templates.isEmpty
              ? _buildEmptyState()
              : RefreshIndicator(
                  onRefresh: _fetchTemplates,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(24),
                    itemCount: _templates.length,
                    itemBuilder: (ctx, i) {
                      final t = _templates[i];
                      return _TemplateCard(
                        template: t,
                        onUse: () {
                          // Navigate to create campaign with this template
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => CreateCampaignScreen(
                                initialName: t['name'],
                                initialMessage: t['message'],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.description_outlined, size: 64, color: AppColors.textSecondary.withValues(alpha: 0.3)),
          const SizedBox(height: 16),
          const Text('No templates saved yet'),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _showAddTemplateDialog,
            child: const Text('Create Your First Template'),
          ),
        ],
      ),
    );
  }
}

class _TemplateCard extends StatelessWidget {
  final Map<String, dynamic> template;
  final VoidCallback onUse;

  const _TemplateCard({required this.template, required this.onUse});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(template['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              IconButton(
                icon: const Icon(Icons.send, color: AppColors.primary, size: 20),
                onPressed: onUse,
                tooltip: 'Use Template',
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            template['message'],
            style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Icon(Icons.history, size: 14, color: AppColors.textSecondary),
              const SizedBox(width: 4),
              Text('Reusable Template', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
              const Spacer(),
              TextButton(
                onPressed: onUse,
                child: const Text('Use to Create Campaign'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
