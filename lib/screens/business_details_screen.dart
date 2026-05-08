import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class BusinessDetailsScreen extends StatefulWidget {
  const BusinessDetailsScreen({super.key});

  @override
  State<BusinessDetailsScreen> createState() => _BusinessDetailsScreenState();
}

class _BusinessDetailsScreenState extends State<BusinessDetailsScreen> {
  final _formKey = GlobalKey<FormState>();
  
  // Mock initial data
  final _companyNameController = TextEditingController(text: 'Tuma Africa Ltd');
  final _regNumberController = TextEditingController(text: 'REG-2024-8892');
  final _industryController = TextEditingController(text: 'Technology / Fintech');
  final _websiteController = TextEditingController(text: 'https://tuma.africa');
  final _addressController = TextEditingController(text: '123 Savanna Way, Nairobi, Kenya');

  @override
  void dispose() {
    _companyNameController.dispose();
    _regNumberController.dispose();
    _industryController.dispose();
    _websiteController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Business Details'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(),
                const SizedBox(height: 32),
                
                _buildTextField(
                  label: 'Company Name',
                  controller: _companyNameController,
                  icon: Icons.business,
                  validator: (v) => v!.isEmpty ? 'Enter company name' : null,
                ),
                const SizedBox(height: 20),
                
                _buildTextField(
                  label: 'Registration Number',
                  controller: _regNumberController,
                  icon: Icons.app_registration,
                  validator: (v) => v!.isEmpty ? 'Enter registration number' : null,
                ),
                const SizedBox(height: 20),
                
                _buildTextField(
                  label: 'Industry',
                  controller: _industryController,
                  icon: Icons.category_outlined,
                ),
                const SizedBox(height: 20),
                
                _buildTextField(
                  label: 'Website',
                  controller: _websiteController,
                  icon: Icons.language,
                  keyboardType: TextInputType.url,
                ),
                const SizedBox(height: 20),
                
                _buildTextField(
                  label: 'Physical Address',
                  controller: _addressController,
                  icon: Icons.location_on_outlined,
                  maxLines: 3,
                ),
                
                const SizedBox(height: 40),
                
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      if (_formKey.currentState!.validate()) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: const Text('Business details updated!'),
                            backgroundColor: AppColors.success,
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        );
                        Navigator.pop(context);
                      }
                    },
                    child: const Text('Save Changes'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.storefront, color: AppColors.primary, size: 32),
        ),
        const SizedBox(width: 16),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Company Profile',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              Text(
                'Information used for invoicing and sender IDs.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          validator: validator,
          keyboardType: keyboardType,
          maxLines: maxLines,
          decoration: InputDecoration(
            prefixIcon: Icon(icon, size: 20),
            hintText: 'Enter $label',
          ),
        ),
      ],
    );
  }
}
