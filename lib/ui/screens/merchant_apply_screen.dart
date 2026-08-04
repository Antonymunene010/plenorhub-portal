import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../config/api_config.dart';
import '../../theme/merchant_theme.dart';
import '../../data/address_data.dart';

const _primaryBlue = Color(0xFF0EA5A4);
const _darkBlue = Color(0xFF0B3B3D);
const _surfaceBlue = Color(0xFF143340);

/// Animated multi-step merchant enrollment form for PlenorHub.
class MerchantApplyScreen extends StatefulWidget {
  const MerchantApplyScreen({super.key});

  @override
  State<MerchantApplyScreen> createState() => _MerchantApplyScreenState();
}

class _MerchantApplyScreenState extends State<MerchantApplyScreen>
    with TickerProviderStateMixin {
  // ── Step management ──
  int _currentStep = 0;
  static const int _totalSteps = 4;

  // ── Animation controllers ──

  // ── Form state ──
  final _businessNameController = TextEditingController();
  final _cityController = TextEditingController();
  final _brandDescriptionController = TextEditingController();
  final _contactNameController = TextEditingController();
  final _contactEmailController = TextEditingController();
  final _contactPhoneController = TextEditingController();
  final _websiteController = TextEditingController();

  String _selectedCountry = 'CN';
  String? _selectedState;
  Set<String> _selectedCategories = {};
  bool _acceptTerms = false;
  bool _isSubmitting = false;
  bool _isSuccess = false;
  String? _error;

  // ── Categories from API ──
  List<Map<String, dynamic>> _categories = [];
  bool _loadingCategories = true;

  // ── Particles ──
  @override
  void initState() {
    super.initState();
    final country = AddressData.getCountry(_selectedCountry);
    if (country != null && country.states.isNotEmpty) {
      _selectedState = country.states.first;
    }
    _loadCategories();
  }

  @override
  void dispose() {
    _businessNameController.dispose();
    _cityController.dispose();
    _brandDescriptionController.dispose();
    _contactNameController.dispose();
    _contactEmailController.dispose();
    _contactPhoneController.dispose();
    _websiteController.dispose();
    super.dispose();
  }

  // ── API calls ──

  Future<void> _loadCategories() async {
    try {
      final res = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/categories?include_all=true&include_children=true'),
        headers: {'Accept': 'application/json'},
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final list = (data['data'] as List<dynamic>?) ?? [];
        if (mounted) {
          setState(() {
            _categories = list
                .map((c) => c as Map<String, dynamic>)
                .where((c) =>
                    (c['name'] ?? '').toString().isNotEmpty &&
                    (c['name'] ?? '').toString() != 'All')
                .toList();
            _loadingCategories = false;
          });
        }
      }
    } catch (_) {
      if (mounted) setState(() => _loadingCategories = false);
    }
  }

  Future<void> _submitApplication() async {
    setState(() {
      _isSubmitting = true;
      _error = null;
    });

    try {
      final body = {
        'business_name': _businessNameController.text.trim(),
        'country': _selectedCountry,
        if (_selectedState != null && _selectedState!.isNotEmpty)
          'province': _selectedState,
        'city': _cityController.text.trim(),
        'categories': _selectedCategories.toList(),
        'contact_name': _contactNameController.text.trim(),
        'contact_email': _contactEmailController.text.trim(),
        'contact_phone': _contactPhoneController.text.trim(),
        if (_brandDescriptionController.text.trim().isNotEmpty)
          'brand_description': _brandDescriptionController.text.trim(),
        if (_websiteController.text.trim().isNotEmpty) ...{
          'website_url': () {
            var url = _websiteController.text.trim();
            if (!url.startsWith('http://') && !url.startsWith('https://')) {
              url = 'https://$url';
            }
            return url;
          }(),
        },
        'accept_terms': true,
      };

      final res = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/merchant-applications'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode(body),
      );

      if (res.statusCode == 201) {
        if (mounted) {
          setState(() {
            _isSuccess = true;
            _isSubmitting = false;
          });
        }
      } else {
        final err = jsonDecode(res.body);
        throw Exception(err['message'] ?? 'Submission failed');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString().replaceFirst('Exception: ', '');
          _isSubmitting = false;
        });
      }
    }
  }

  // ── Step navigation ──

  void _nextStep() {
    if (_currentStep < _totalSteps - 1) {
      // Validate current step
      if (_currentStep == 0) {
        final country = AddressData.getCountry(_selectedCountry);
        final showState = country != null && country.states.isNotEmpty && (country.formConfig.showState);
        if (_businessNameController.text.trim().isEmpty ||
            _cityController.text.trim().isEmpty ||
            (showState && (_selectedState == null || _selectedState!.isEmpty))) {
          setState(() => _error = 'Please fill in all required fields');
          return;
        }
      } else if (_currentStep == 1) {
        if (_selectedCategories.isEmpty) {
          setState(() => _error = 'Please select at least one category');
          return;
        }
      } else if (_currentStep == 2) {
        if (_contactNameController.text.trim().isEmpty ||
            _contactEmailController.text.trim().isEmpty ||
            _contactPhoneController.text.trim().isEmpty) {
          setState(() => _error = 'Please fill in all required fields');
          return;
        }
        if (!_contactEmailController.text.contains('@')) {
          setState(() => _error = 'Please enter a valid email address');
          return;
        }
      }

      setState(() {
        _error = null;
        _currentStep++;
      });
    }
  }

  void _prevStep() {
    if (_currentStep > 0) {
      setState(() {
        _error = null;
        _currentStep--;
      });
    }
  }

  // ── Build ──

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      body: Container(
        color: isDark ? MerchantColors.darkBackground : Colors.white,
        child: SafeArea(
          child: _isSuccess ? _buildSuccessView(isDark) : _buildFormView(isDark),
        ),
      ),
    );
  }

  Widget _buildFormView(bool isDark) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            children: [
              // Back button
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(Icons.arrow_back_rounded, color: isDark ? Colors.white : MerchantColors.lightTextPrimary),
                  style: IconButton.styleFrom(
                    backgroundColor: isDark ? Colors.white.withValues(alpha: 0.15) : Colors.grey.shade100,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              // Header
              _buildHeader(isDark),
              const SizedBox(height: 24),
              // Progress bar
              _buildProgressBar(isDark),
              const SizedBox(height: 28),
              // Glass card with form
              _buildGlassCard(isDark),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(bool isDark) {
    return Column(
      children: [
        Text(
          'Merchant Application',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : MerchantColors.lightTextPrimary,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Apply to sell on PlenorHub and reach thousands of customers',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            color: isDark ? Colors.white70 : MerchantColors.lightTextSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildProgressBar(bool isDark) {
    return Column(
      children: [
        // Step labels
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _stepLabel(0, 'Business', isDark),
            _stepLabel(1, 'Categories', isDark),
            _stepLabel(2, 'Contact', isDark),
            _stepLabel(3, 'Review', isDark),
          ],
        ),
        const SizedBox(height: 10),
        // Animated progress track
        LayoutBuilder(
          builder: (context, constraints) {
            final progress = (_currentStep + 1) / _totalSteps;
            return Stack(
              children: [
                Container(
                  height: 6,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white.withValues(alpha: 0.15) : Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                Container(
                  height: 6,
                  width: constraints.maxWidth * progress,
                  decoration: BoxDecoration(
                    color: _primaryBlue,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _stepLabel(int index, String label, bool isDark) {
    final isActive = _currentStep >= index;
    final isCurrent = _currentStep == index;
    return Column(
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isCurrent
                ? (isDark ? Colors.white : _primaryBlue)
                : isActive
                    ? (isDark ? Colors.white.withValues(alpha: 0.8) : _primaryBlue.withValues(alpha: 0.7))
                    : (isDark ? Colors.white.withValues(alpha: 0.15) : Colors.grey.shade200),
            boxShadow: isCurrent
                ? [
                    BoxShadow(
                      color: (isDark ? Colors.white : _primaryBlue).withValues(alpha: 0.4),
                      blurRadius: 12,
                    ),
                  ]
                : null,
          ),
          child: Center(
            child: isActive && !isCurrent
                ? Icon(Icons.check_rounded, size: 16, color: isDark ? _darkBlue : Colors.white)
                : Text(
                    '${index + 1}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: isCurrent
                          ? (isDark ? _darkBlue : Colors.white)
                          : (isDark ? Colors.white.withValues(alpha: 0.5) : Colors.grey),
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isCurrent ? FontWeight.w600 : FontWeight.normal,
            color: isCurrent
                ? (isDark ? Colors.white : MerchantColors.lightTextPrimary)
                : (isDark ? Colors.white.withValues(alpha: 0.5) : MerchantColors.lightTextSecondary),
          ),
        ),
      ],
    );
  }

  Widget _buildGlassCard(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: isDark ? _surfaceBlue : Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.08),
            blurRadius: 30,
            offset: const Offset(0, 12),
          ),
        ],
        border: isDark ? null : Border.all(color: Colors.grey.shade200),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Error banner
            if (_error != null) ...[
              _AnimatedErrorBanner(error: _error!),
              const SizedBox(height: 16),
            ],
            // Step content
            _buildStepContent(isDark),
            const SizedBox(height: 28),
            // Navigation buttons
            _buildNavButtons(isDark),
          ],
        ),
      ),
    );
  }

  Widget _buildStepContent(bool isDark) {
    switch (_currentStep) {
      case 0:
        return _buildBusinessStep(isDark);
      case 1:
        return _buildCategoriesStep(isDark);
      case 2:
        return _buildContactStep(isDark);
      case 3:
        return _buildReviewStep(isDark);
      default:
        return const SizedBox.shrink();
    }
  }

  // ── Step 1: Business Info ──
  Widget _buildBusinessStep(bool isDark) {
    final country = AddressData.getCountry(_selectedCountry);
    final showState = country != null && country.states.isNotEmpty && (country.formConfig.showState);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(Icons.business_rounded, 'Business Information', isDark),
        const SizedBox(height: 20),
        _glassTextField(
          controller: _businessNameController,
          label: 'Business Name *',
          hint: 'e.g. Acme Trading Co.',
          icon: Icons.store_rounded,
          isDark: isDark,
        ),
        const SizedBox(height: 16),
        _buildCountryDropdown(isDark),
        if (showState) ...[
          const SizedBox(height: 16),
          _buildStateDropdown(isDark, country),
        ],
        const SizedBox(height: 16),
        _glassTextField(
          controller: _cityController,
          label: 'City *',
          hint: 'e.g. Shanghai',
          icon: Icons.location_city_rounded,
          isDark: isDark,
        ),
        const SizedBox(height: 16),
        _glassTextField(
          controller: _brandDescriptionController,
          label: 'Brand Description (optional)',
          hint: 'Tell us about your brand...',
          icon: Icons.description_rounded,
          maxLines: 3,
          isDark: isDark,
        ),
      ],
    );
  }

  // ── Step 2: Categories ──
  Widget _buildCategoriesStep(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(Icons.category_rounded, 'Product Categories', isDark),
        const SizedBox(height: 8),
        Text(
          'Select the categories that best describe your products',
          style: TextStyle(fontSize: 13, color: isDark ? Colors.white.withValues(alpha: 0.6) : MerchantColors.lightTextSecondary),
        ),
        const SizedBox(height: 20),
        if (_loadingCategories)
          Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: CircularProgressIndicator(color: isDark ? Colors.white : _primaryBlue),
            ),
          )
        else if (_categories.isEmpty)
          Center(
            child: Text(
              'No categories available',
              style: TextStyle(color: isDark ? Colors.white.withValues(alpha: 0.5) : Colors.black45),
            ),
          )
        else
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: _categories.map((c) {
              final name = (c['name'] ?? '').toString();
              final icon = c['icon'] as String?;
              final isSelected = _selectedCategories.contains(name);
              return _AnimatedCategoryChip(
                name: name,
                icon: icon,
                isSelected: isSelected,
                isDark: isDark,
                onTap: () => setState(() {
                  if (isSelected) {
                    _selectedCategories.remove(name);
                  } else {
                    _selectedCategories.add(name);
                  }
                }),
              );
            }).toList(),
          ),
        if (_selectedCategories.isNotEmpty) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: _primaryBlue.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _primaryBlue.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: _primaryBlue, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${_selectedCategories.length} categor${_selectedCategories.length == 1 ? 'y' : 'ies'} selected',
                    style: const TextStyle(
                      color: _primaryBlue,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  // ── Step 3: Contact Info ──
  Widget _buildContactStep(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(Icons.contact_mail_rounded, 'Contact Information', isDark),
        const SizedBox(height: 20),
        _glassTextField(
          controller: _contactNameController,
          label: 'Contact Name *',
          hint: 'Full name',
          icon: Icons.person_rounded,
          isDark: isDark,
        ),
        const SizedBox(height: 16),
        _glassTextField(
          controller: _contactEmailController,
          label: 'Contact Email *',
          hint: 'you@company.com',
          icon: Icons.email_rounded,
          keyboardType: TextInputType.emailAddress,
          isDark: isDark,
        ),
        const SizedBox(height: 16),
        _glassTextField(
          controller: _contactPhoneController,
          label: 'Contact Phone *',
          hint: '+1 234 567 8900',
          icon: Icons.phone_rounded,
          keyboardType: TextInputType.phone,
          isDark: isDark,
        ),
        const SizedBox(height: 16),
        _glassTextField(
          controller: _websiteController,
          label: 'Website (optional)',
          hint: 'https://yourstore.com',
          icon: Icons.language_rounded,
          keyboardType: TextInputType.url,
          isDark: isDark,
        ),
      ],
    );
  }

  // ── Step 4: Review & Submit ──
  Widget _buildReviewStep(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(Icons.fact_check_rounded, 'Review & Submit', isDark),
        const SizedBox(height: 20),
        _reviewItem('Business Name', _businessNameController.text, isDark),
        _reviewItem('Country', _formatCountry(_selectedCountry), isDark),
        if (_selectedState != null && _selectedState!.isNotEmpty)
          _reviewItem(
            AddressData.getCountry(_selectedCountry)?.formConfig.stateLabel ?? 'State/Province',
            _selectedState!,
            isDark,
          ),
        _reviewItem('City', _cityController.text, isDark),
        _reviewItem('Categories', _selectedCategories.join(', '), isDark),
        _reviewItem('Contact Name', _contactNameController.text, isDark),
        _reviewItem('Contact Email', _contactEmailController.text, isDark),
        _reviewItem('Contact Phone', _contactPhoneController.text, isDark),
        if (_websiteController.text.trim().isNotEmpty)
          _reviewItem('Website', _websiteController.text, isDark),
        if (_brandDescriptionController.text.trim().isNotEmpty)
          _reviewItem('Description', _brandDescriptionController.text, isDark),
        const SizedBox(height: 20),
        // Terms checkbox
        InkWell(
          onTap: () => setState(() => _acceptTerms = !_acceptTerms),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _acceptTerms
                  ? _primaryBlue.withValues(alpha: 0.1)
                  : (isDark ? Colors.white.withValues(alpha: 0.05) : Colors.grey.shade50),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _acceptTerms
                    ? _primaryBlue.withValues(alpha: 0.4)
                    : (isDark ? Colors.white.withValues(alpha: 0.1) : Colors.grey.shade300),
              ),
            ),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                    color: _acceptTerms
                        ? _primaryBlue
                        : Colors.transparent,
                    border: Border.all(
                      color: _acceptTerms
                          ? _primaryBlue
                          : (isDark ? Colors.white.withValues(alpha: 0.3) : Colors.grey.shade400),
                      width: 2,
                    ),
                  ),
                  child: _acceptTerms
                      ? const Icon(Icons.check_rounded, size: 16, color: Colors.white)
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark ? Colors.white.withValues(alpha: 0.8) : MerchantColors.lightTextPrimary,
                      ),
                      children: const [
                        TextSpan(text: 'I agree to the '),
                        TextSpan(
                          text: 'Terms of Service',
                          style: TextStyle(
                            color: _primaryBlue,
                            decoration: TextDecoration.underline,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        TextSpan(text: ' and Merchant Agreement'),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _reviewItem(String label, String value, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: isDark ? Colors.white.withValues(alpha: 0.5) : MerchantColors.lightTextSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 13,
                color: isDark ? Colors.white : MerchantColors.lightTextPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Navigation buttons ──
  Widget _buildNavButtons(bool isDark) {
    final isLastStep = _currentStep == _totalSteps - 1;
    return Row(
      children: [
        if (_currentStep > 0)
          Expanded(
            child: _GlassButton(
              label: 'Back',
              icon: Icons.arrow_back_rounded,
              onTap: _prevStep,
              isPrimary: false,
              isDark: isDark,
            ),
          ),
        if (_currentStep > 0) const SizedBox(width: 12),
        Expanded(
          flex: 2,
          child: isLastStep
              ? _GlassButton(
                  label: _isSubmitting ? 'Submitting...' : 'Submit Application',
                  icon: _isSubmitting ? null : Icons.send_rounded,
                  onTap: _isSubmitting
                      ? null
                      : () {
                          if (!_acceptTerms) {
                            setState(() => _error = 'Please accept the Terms of Service');
                            return;
                          }
                          _submitApplication();
                        },
                  isPrimary: true,
                  isLoading: _isSubmitting,
                  isDark: isDark,
                )
              : _GlassButton(
                  label: 'Continue',
                  icon: Icons.arrow_forward_rounded,
                  onTap: _nextStep,
                  isPrimary: true,
                  isDark: isDark,
                ),
        ),
      ],
    );
  }

  // ── Success view ──
  Widget _buildSuccessView(bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _primaryBlue,
                  border: Border.all(
                    color: _primaryBlue.withValues(alpha: 0.5),
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _primaryBlue.withValues(alpha: 0.3),
                      blurRadius: 30,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.check_rounded,
                  size: 56,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 32),
              Column(
                children: [
                  Text(
                    'Application Submitted!',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : MerchantColors.lightTextPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Thank you for applying to become a PlenorHub merchant. '
                    'Our team will review your application and get back to you via email within 1-3 business days.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: isDark ? Colors.white70 : MerchantColors.lightTextSecondary,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    margin: const EdgeInsets.only(top: 16),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.email_rounded, size: 18, color: isDark ? Colors.white70 : MerchantColors.lightTextSecondary),
                        const SizedBox(width: 8),
                        Text(
                          _contactEmailController.text,
                          style: TextStyle(
                            color: isDark ? Colors.white.withValues(alpha: 0.9) : MerchantColors.lightTextPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  _GlassButton(
                    label: 'Back to Sign In',
                    icon: Icons.login_rounded,
                    onTap: () => Navigator.pop(context),
                    isPrimary: true,
                    isDark: isDark,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Shared widgets ──

  Widget _sectionTitle(IconData icon, String title, bool isDark) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: _primaryBlue.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: _primaryBlue, size: 20),
        ),
        const SizedBox(width: 12),
        Text(
          title,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : MerchantColors.lightTextPrimary,
          ),
        ),
      ],
    );
  }

  Widget _glassTextField({
    required TextEditingController controller,
    required String label,
    String? hint,
    IconData? icon,
    int maxLines = 1,
    TextInputType? keyboardType,
    bool isDark = true,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: isDark ? Colors.white.withValues(alpha: 0.7) : MerchantColors.lightTextSecondary,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: keyboardType,
          style: TextStyle(color: isDark ? Colors.white : MerchantColors.lightTextPrimary),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: isDark ? Colors.white.withValues(alpha: 0.3) : Colors.grey.shade400),
            prefixIcon: icon != null
                ? Icon(icon, color: isDark ? Colors.white.withValues(alpha: 0.4) : Colors.grey.shade500, size: 20)
                : null,
            filled: true,
            fillColor: isDark ? Colors.white.withValues(alpha: 0.07) : Colors.grey.shade50,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _primaryBlue, width: 2),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
        ),
      ],
    );
  }

  Widget _buildCountryDropdown(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Country *',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: isDark ? Colors.white.withValues(alpha: 0.7) : MerchantColors.lightTextSecondary,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: isDark ? Colors.white.withValues(alpha: 0.07) : Colors.grey.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.grey.shade300),
          ),
          child: DropdownButton<String>(
            value: _selectedCountry,
            isExpanded: true,
            underline: const SizedBox(),
            dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
            icon: Icon(Icons.keyboard_arrow_down, color: isDark ? Colors.white.withValues(alpha: 0.5) : Colors.grey),
            style: TextStyle(color: isDark ? Colors.white : MerchantColors.lightTextPrimary),
            items: AddressData.countries
                .map((c) => DropdownMenuItem(
                      value: c.code,
                      child: Text('${c.flag}  ${c.name}'),
                    ))
                .toList(),
            onChanged: (v) {
              if (v != null) {
                setState(() {
                  _selectedCountry = v;
                  final country = AddressData.getCountry(v);
                  if (country != null && country.states.isNotEmpty) {
                    _selectedState = country.states.first;
                  } else {
                    _selectedState = null;
                  }
                });
              }
            },
          ),
        ),
      ],
    );
  }

  Widget _buildStateDropdown(bool isDark, CountryData country) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${country.formConfig.stateLabel} *',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: isDark ? Colors.white.withValues(alpha: 0.7) : MerchantColors.lightTextSecondary,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: isDark ? Colors.white.withValues(alpha: 0.07) : Colors.grey.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.grey.shade300),
          ),
          child: DropdownButton<String>(
            value: _selectedState,
            isExpanded: true,
            underline: const SizedBox(),
            dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
            icon: Icon(Icons.keyboard_arrow_down, color: isDark ? Colors.white.withValues(alpha: 0.5) : Colors.grey),
            style: TextStyle(color: isDark ? Colors.white : MerchantColors.lightTextPrimary),
            items: country.states
                .map((s) => DropdownMenuItem(
                      value: s,
                      child: Text(s),
                    ))
                .toList(),
            onChanged: (v) => setState(() => _selectedState = v),
          ),
        ),
      ],
    );
  }

  String _formatCountry(String code) {
    final country = AddressData.getCountry(code);
    return country?.name ?? code;
  }
}

/// Animated category chip with scale + glow on select.
class _AnimatedCategoryChip extends StatelessWidget {
  const _AnimatedCategoryChip({
    required this.name,
    this.icon,
    required this.isSelected,
    required this.onTap,
    this.isDark = true,
  });
  final String name;
  final String? icon;
  final bool isSelected;
  final VoidCallback onTap;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? _primaryBlue.withValues(alpha: 0.25)
              : isDark
                  ? Colors.white.withValues(alpha: 0.06)
                  : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isSelected
                ? _primaryBlue
                : isDark
                    ? Colors.white.withValues(alpha: 0.12)
                    : Colors.grey.shade300,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: _primaryBlue.withValues(alpha: 0.25),
                    blurRadius: 12,
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isSelected)
              const Padding(
                padding: EdgeInsets.only(right: 6),
                child: Icon(Icons.check_circle_rounded, size: 16, color: _primaryBlue),
              ),
            Text(
              name,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected
                    ? _primaryBlue
                    : isDark
                        ? Colors.white.withValues(alpha: 0.7)
                        : Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Glass-style button with gradient fill.
class _GlassButton extends StatefulWidget {
  const _GlassButton({
    required this.label,
    this.icon,
    this.onTap,
    this.isPrimary = true,
    this.isLoading = false,
    this.isDark = true,
  });
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool isPrimary;
  final bool isLoading;
  final bool isDark;

  @override
  State<_GlassButton> createState() => _GlassButtonState();
}

class _GlassButtonState extends State<_GlassButton> {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        height: 50,
        decoration: BoxDecoration(
          color: widget.isPrimary
              ? _primaryBlue
              : (widget.isDark ? Colors.white.withValues(alpha: 0.1) : Colors.grey.shade100),
          borderRadius: BorderRadius.circular(14),
          border: widget.isPrimary
              ? null
              : Border.all(color: widget.isDark ? Colors.white.withValues(alpha: 0.2) : Colors.grey.shade300),
          boxShadow: widget.isPrimary
              ? [
                  BoxShadow(
                    color: _primaryBlue.withValues(alpha: 0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Center(
          child: widget.isLoading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (widget.icon != null && !widget.isPrimary) ...[
                      Icon(widget.icon, color: widget.isDark ? Colors.white : MerchantColors.lightTextPrimary, size: 18),
                      const SizedBox(width: 8),
                    ],
                    Text(
                      widget.label,
                      style: TextStyle(
                        color: widget.isPrimary ? Colors.white : (widget.isDark ? Colors.white : MerchantColors.lightTextPrimary),
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    if (widget.icon != null && widget.isPrimary) ...[
                      const SizedBox(width: 8),
                      Icon(widget.icon, color: Colors.white, size: 18),
                    ],
                  ],
                ),
        ),
      ),
    );
  }
}

/// Animated error banner with slide-in.
class _AnimatedErrorBanner extends StatelessWidget {
  const _AnimatedErrorBanner({required this.error});
  final String error;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _primaryBlue.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _primaryBlue.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: _primaryBlue, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              error,
              style: const TextStyle(color: _primaryBlue, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
