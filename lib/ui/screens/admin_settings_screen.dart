import 'package:flutter/material.dart';

import '../../services/admin_api.dart';
import '../../theme/merchant_theme.dart';

/// PlenorHub Admin Settings screen — editable PlenorHub/merchant email templates.
/// Only shows merchant-related templates (not BigK user templates).
/// Mirrors the BigK admin AppSettingsScreen editing experience.
class AdminEmailSettingsScreen extends StatefulWidget {
  const AdminEmailSettingsScreen({super.key});

  @override
  State<AdminEmailSettingsScreen> createState() =>
      _AdminEmailSettingsScreenState();
}

class _AdminEmailSettingsScreenState extends State<AdminEmailSettingsScreen> {
  final _api = AdminApi.instance;

  bool _isLoading = true;
  bool _isSaving = false;
  String? _error;

  /// Raw settings from backend, grouped by category.
  Map<String, dynamic> _settings = {};

  /// Controllers keyed by setting key.
  final Map<String, TextEditingController> _controllers = {};

  /// Track modified keys.
  final Set<String> _modifiedKeys = {};

  /// PlenorHub-specific email template key prefixes.
  /// These are commerce/merchant-related templates managed from PlenorHub.
  static const _plenorHubPrefixes = [
    'email_merchant_invitation',
    'email_merchant_application_submitted',
    'email_merchant_application_submitted_admin',
    'email_merchant_approved',
    'email_merchant_application_rejected',
    'email_merchant_new_order',
    'email_order_placed',
    'email_order_payment_received',
    'email_order_shipped',
    'email_order_delivered',
    'email_order_status_updated',
    'email_daily_summary',
    'email_weekly_summary',
    'email_account_deletion',
    'email_staff_welcome',
    'email_staff_removed',
    'email_staff_added',
    'email_admin_welcome',
    'email_admin_removed',
    'email_admin_password_reset',
    'email_dispute',
  ];

  static const _merchantSettingKeys = [
    'merchant_invitation_expiry_hours',
  ];

  /// Check if an email setting key belongs to PlenorHub.
  bool _isPlenorHubTemplate(String key) {
    for (final prefix in _plenorHubPrefixes) {
      if (key.startsWith(prefix)) return true;
    }
    return false;
  }

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadSettings() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final settings = await _api.fetchAppSettings();

      _controllers.clear();
      for (var category in settings.values) {
        if (category is List) {
          for (var rawSetting in category) {
            final setting = rawSetting is Map
                ? Map<String, dynamic>.from(rawSetting)
                : <String, dynamic>{};
            final key = setting['key']?.toString() ?? '';
            final value = setting['value']?.toString() ?? '';
            if (key.isNotEmpty) {
              _controllers[key] = TextEditingController(text: value);
            }
          }
        }
      }

      if (mounted) {
        setState(() {
          _settings = settings;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString().replaceFirst('Exception: ', '');
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _saveSetting(String key) async {
    final value = _controllers[key]?.text ?? '';
    setState(() => _isSaving = true);

    try {
      await _api.updateAppSetting(key, value);
      _modifiedKeys.remove(key);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Setting saved'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Failed to save: ${e.toString().replaceFirst("Exception: ", "")}'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor:
          isDark ? MerchantColors.darkBackground : const Color(0xFFF5F5F7),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
            child: Row(
              children: [
                Icon(Icons.email_outlined,
                    size: 28,
                    color: isDark ? Colors.white : MerchantColors.primaryTeal),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Merchant Settings',
                          style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: isDark ? Colors.white : Colors.black87)),
                      const SizedBox(height: 2),
                      Text(
                          'Manage merchant invitation expiry and PlenorHub email templates',
                          style: TextStyle(
                              fontSize: 13,
                              color:
                                  isDark ? Colors.white60 : Colors.black54)),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _isLoading ? null : _loadSettings,
                  icon: Icon(Icons.refresh,
                      color: isDark ? Colors.white70 : Colors.black54),
                  tooltip: 'Reload templates',
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(child: _buildBody(isDark)),
        ],
      ),
    );
  }

  Widget _buildBody(bool isDark) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 48, color: Colors.red.shade300),
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(fontSize: 14)),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _loadSettings,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    final emailSettings = _settings['email'];
    final merchantSettings = _settings['merchant'];
    final emailList = emailSettings is List ? emailSettings : const [];
    final merchantList = merchantSettings is List ? merchantSettings : const [];

    if (emailList.isEmpty && merchantList.isEmpty) {
      return const Center(
          child: Text('No settings found', style: TextStyle(fontSize: 14)));
    }

    return _buildEmailTab(emailList, merchantList, isDark);
  }

  /// Build email templates tab — only PlenorHub templates.
  Widget _buildEmailTab(List categorySettings, List merchantSettings, bool isDark) {
    final Map<String, List<Map<String, dynamic>>> groupedTemplates = {};
    final merchantConfig = <Map<String, dynamic>>[];

    for (var setting in merchantSettings) {
      final settingMap = setting is Map
          ? Map<String, dynamic>.from(setting)
          : <String, dynamic>{};
      final key = settingMap['key']?.toString() ?? '';
      if (key.isEmpty || !_merchantSettingKeys.contains(key)) continue;
      merchantConfig.add(settingMap);
    }

    for (var setting in categorySettings) {
      final settingMap = setting is Map
          ? Map<String, dynamic>.from(setting)
          : <String, dynamic>{};
      final key = settingMap['key']?.toString() ?? '';
      if (key.isEmpty) continue;

      if (!_isPlenorHubTemplate(key)) continue;

      final templateName = _templateGroupKey(key);

      groupedTemplates.putIfAbsent(templateName, () => []);
      groupedTemplates[templateName]!.add(settingMap);
    }

    if (groupedTemplates.isEmpty && merchantConfig.isEmpty) {
      return const Center(
          child: Text('No PlenorHub settings found',
              style: TextStyle(fontSize: 14)));
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section title (not a card)
          Text(
            'Email Templates',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white : Colors.black87,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'These settings control merchant invitation expiry and the PlenorHub emails sent to merchants.',
            style: TextStyle(
              fontSize: 13,
              color: isDark ? Colors.white60 : Colors.black54,
            ),
          ),
          if (merchantConfig.isNotEmpty) ...[
            const SizedBox(height: 20),
            _buildMerchantSettingsCard(merchantConfig, isDark),
          ],
          const SizedBox(height: 20),
          for (var entry in groupedTemplates.entries)
            _buildEmailTemplateCard(
              entry.key,
              [...entry.value]..sort((a, b) => _fieldSortOrder(a['key']?.toString() ?? '').compareTo(_fieldSortOrder(b['key']?.toString() ?? ''))),
              isDark,
            ),
        ],
      ),
    );
  }

  Widget _buildMerchantSettingsCard(
      List<Map<String, dynamic>> settings, bool isDark) {
    return Card(
      color: isDark ? MerchantColors.darkCard : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: isDark ? 0 : 1,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: MerchantColors.primaryTeal.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.timer_outlined,
                      color: MerchantColors.primaryTeal, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Merchant Invitation Settings',
                    style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                        color: isDark ? Colors.white : Colors.black87),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Changes apply to new merchant invitations and resends. Existing invites keep their current expiry time.',
              style: TextStyle(
                  fontSize: 12,
                  color: isDark ? Colors.white60 : Colors.black54),
            ),
            const SizedBox(height: 16),
            for (final setting in settings) _buildSettingFieldEditor(setting, isDark),
          ],
        ),
      ),
    );
  }

  /// Build a single email template card with subject and body fields.
  Widget _buildEmailTemplateCard(
      String templateName, List<Map<String, dynamic>> settings, bool isDark) {
    final displayName = templateName == 'email_dispute'
        ? 'Dispute Updates'
        : templateName
            .replaceFirst('email_', '')
            .split('_')
            .map((w) =>
                w.isNotEmpty ? '${w[0].toUpperCase()}${w.substring(1)}' : '')
            .join(' ');

    return Card(
      color: isDark ? MerchantColors.darkCard : Colors.white,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: isDark ? 0 : 1,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: MerchantColors.primaryTeal.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(_getTemplateIcon(templateName),
                color: MerchantColors.primaryTeal, size: 24),
          ),
          title: Text(displayName,
              style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                  color: isDark ? Colors.white : Colors.black87)),
          subtitle: Text(
            '${settings.length} field${settings.length > 1 ? 's' : ''}',
            style: TextStyle(
                fontSize: 12,
                color: isDark ? Colors.white54 : Colors.black45),
          ),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Divider(),
                  const SizedBox(height: 8),
                  for (var setting in settings)
                    _buildEmailFieldEditor(setting, isDark),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingFieldEditor(Map<String, dynamic> setting, bool isDark) {
    final key = setting['key']?.toString() ?? '';
    final label = setting['label']?.toString() ?? key;
    final type = setting['type']?.toString() ?? 'text';
    final isModified = _modifiedKeys.contains(key);
    final controller = _controllers[key];

    if (controller == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(label,
                    style: TextStyle(
                        fontWeight: FontWeight.w500,
                        fontSize: 13,
                        color: isDark ? Colors.white70 : Colors.black87)),
              ),
              if (isModified) _buildSaveButton(key),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: controller,
            keyboardType: type == 'number'
                ? const TextInputType.numberWithOptions(decimal: false)
                : TextInputType.text,
            style: TextStyle(
                fontSize: 14,
                color: isDark ? Colors.white : Colors.black87),
            decoration: InputDecoration(
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              filled: true,
              fillColor: isDark
                  ? MerchantColors.darkBackground
                  : const Color(0xFFF5F7FA),
              helperText: key == 'merchant_invitation_expiry_hours'
                  ? 'Used for new merchant invites and resends. Enter a whole number between 1 and 720.'
                  : null,
              hintText: type == 'number' ? 'Enter a number' : 'Enter value',
              hintStyle: TextStyle(
                  color: isDark ? Colors.white24 : Colors.black26),
            ),
            onChanged: (_) => setState(() => _modifiedKeys.add(key)),
          ),
        ],
      ),
    );
  }

  /// Build a single email field editor (subject or body) — with formatting toolbar.
  Widget _buildEmailFieldEditor(Map<String, dynamic> setting, bool isDark) {
    final key = setting['key']?.toString() ?? '';
    final label = setting['label']?.toString() ?? key;
    final isModified = _modifiedKeys.contains(key);
    final isSubject = key.contains('subject');

    final controller = _controllers[key];
    if (controller == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Label + save button row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    isSubject ? Icons.subject : Icons.article_outlined,
                    size: 16,
                    color: isDark ? Colors.white54 : Colors.black45,
                  ),
                  const SizedBox(width: 8),
                  Text(label,
                      style: TextStyle(
                          fontWeight: FontWeight.w500,
                          fontSize: 13,
                          color: isDark ? Colors.white70 : Colors.black87)),
                ],
              ),
              if (isModified) _buildSaveButton(key),
            ],
          ),
          const SizedBox(height: 8),

          // Formatting toolbar for body fields
          if (!isSubject)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: isDark
                    ? MerchantColors.darkBackground
                    : const Color(0xFFF0F2F5),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(8)),
                border: Border.all(
                    color: isDark ? Colors.white12 : Colors.grey.shade300),
              ),
              child: Row(
                children: [
                  _buildFormatButton(Icons.format_bold, 'Bold (**text**)',
                      () => _insertMarkdown(key, '**', '**'), isDark),
                  _buildFormatButton(Icons.format_italic, 'Italic (*text*)',
                      () => _insertMarkdown(key, '*', '*'), isDark),
                  const SizedBox(width: 8),
                  Container(
                      width: 1,
                      height: 20,
                      color: isDark ? Colors.white24 : Colors.grey.shade300),
                  const SizedBox(width: 8),
                  _buildFormatButton(Icons.format_list_bulleted,
                      'Bullet point', () => _insertBullet(key), isDark),
                  _buildFormatButton(Icons.format_list_numbered,
                      'Numbered list', () => _insertNumberedList(key), isDark),
                  const Spacer(),
                  Text('Markdown',
                      style: TextStyle(
                          fontSize: 11,
                          color:
                              isDark ? Colors.white38 : Colors.grey.shade500)),
                ],
              ),
            ),

          // Text field
          TextField(
            controller: controller,
            maxLines: isSubject ? 1 : 6,
            style: TextStyle(
                fontSize: 14,
                color: isDark ? Colors.white : Colors.black87),
            decoration: InputDecoration(
              border: OutlineInputBorder(
                borderRadius: isSubject
                    ? BorderRadius.circular(8)
                    : const BorderRadius.vertical(
                        bottom: Radius.circular(8)),
              ),
              contentPadding: EdgeInsets.symmetric(
                  horizontal: 12, vertical: isSubject ? 12 : 16),
              filled: true,
              fillColor: isDark
                  ? MerchantColors.darkBackground
                  : const Color(0xFFF5F7FA),
              hintText:
                  isSubject ? 'Enter subject line' : 'Enter email body text',
              hintStyle: TextStyle(
                  color: isDark ? Colors.white24 : Colors.black26),
            ),
            onChanged: (_) => setState(() => _modifiedKeys.add(key)),
          ),
        ],
      ),
    );
  }

  Widget _buildSaveButton(String key) {
    return TextButton.icon(
      onPressed: _isSaving ? null : () => _saveSetting(key),
      icon: _isSaving
          ? const SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(strokeWidth: 2))
          : const Icon(Icons.save, size: 16),
      label: Text(_isSaving ? 'Saving…' : 'Save',
          style: const TextStyle(fontSize: 13)),
      style: TextButton.styleFrom(
        foregroundColor: MerchantColors.primaryTeal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      ),
    );
  }

  Widget _buildFormatButton(
      IconData icon, String tooltip, VoidCallback onPressed, bool isDark) {
    return IconButton(
      icon: Icon(icon, size: 18),
      tooltip: tooltip,
      onPressed: onPressed,
      color: isDark ? Colors.white60 : Colors.grey.shade700,
      padding: const EdgeInsets.all(4),
      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
    );
  }

  void _insertMarkdown(String key, String prefix, String suffix) {
    final controller = _controllers[key];
    if (controller == null) return;
    final text = controller.text;
    final selection = controller.selection;
    if (!selection.isValid) return;

    final selectedText = text.substring(selection.start, selection.end);
    final newText = '$prefix${selectedText.isEmpty ? 'text' : selectedText}$suffix';
    controller.text =
        text.replaceRange(selection.start, selection.end, newText);
    controller.selection = TextSelection.collapsed(
        offset: selection.start + newText.length);
    setState(() => _modifiedKeys.add(key));
  }

  void _insertBullet(String key) {
    final controller = _controllers[key];
    if (controller == null) return;
    final text = controller.text;
    final pos = controller.selection.baseOffset.clamp(0, text.length);
    final insert = text.isEmpty || text[pos - 1] == '\n' ? '• ' : '\n• ';
    controller.text = text.replaceRange(pos, pos, insert);
    controller.selection =
        TextSelection.collapsed(offset: pos + insert.length);
    setState(() => _modifiedKeys.add(key));
  }

  void _insertNumberedList(String key) {
    final controller = _controllers[key];
    if (controller == null) return;
    final text = controller.text;
    final pos = controller.selection.baseOffset.clamp(0, text.length);
    final insert = text.isEmpty || text[pos - 1] == '\n' ? '1. ' : '\n1. ';
    controller.text = text.replaceRange(pos, pos, insert);
    controller.selection =
        TextSelection.collapsed(offset: pos + insert.length);
    setState(() => _modifiedKeys.add(key));
  }

  String _templateGroupKey(String key) {
    if (key.startsWith('email_dispute')) {
      return 'email_dispute';
    }

    const suffixes = [
      '_soft_merchant_detail',
      '_soft_user_detail',
      '_top_products_title',
      '_total_orders_label',
      '_cancelled_notice',
      '_delivered_label',
      '_pending_label',
      '_revenue_label',
      '_button_text',
      '_sold_suffix',
      '_salutation',
      '_soft_body',
      '_hard_body',
      '_subtitle',
      '_subject',
      '_footer',
      '_notice',
      '_message',
      '_outro',
      '_intro',
      '_label',
      '_title',
      '_body',
    ];

    for (final suffix in suffixes) {
      if (key.endsWith(suffix)) {
        return key.substring(0, key.length - suffix.length);
      }
    }

    return key;
  }

  int _fieldSortOrder(String key) {
    if (key.startsWith('email_dispute')) {
      const disputeOrder = [
        'email_dispute_status_subject',
        'email_dispute_status_greeting',
        'email_dispute_buyer_refunded_body',
        'email_dispute_buyer_rejected_body',
        'email_dispute_buyer_escalated_body',
        'email_dispute_buyer_cancelled_body',
        'email_dispute_buyer_default_body',
        'email_dispute_merchant_refunded_body',
        'email_dispute_merchant_rejected_body',
        'email_dispute_merchant_escalated_body',
        'email_dispute_merchant_cancelled_body',
        'email_dispute_merchant_default_body',
      ];
      final idx = disputeOrder.indexOf(key);
      return idx != -1 ? idx : 999;
    }

    const orderedSuffixes = [
      '_subject',
      '_title',
      '_subtitle',
      '_intro',
      '_body',
      '_soft_body',
      '_soft_merchant_detail',
      '_soft_user_detail',
      '_hard_body',
      '_message',
      '_total_orders_label',
      '_revenue_label',
      '_pending_label',
      '_delivered_label',
      '_cancelled_notice',
      '_label',
      '_notice',
      '_top_products_title',
      '_sold_suffix',
      '_button_text',
      '_outro',
      '_footer',
      '_salutation',
    ];

    for (var index = 0; index < orderedSuffixes.length; index++) {
      if (key.endsWith(orderedSuffixes[index])) {
        return index;
      }
    }

    return orderedSuffixes.length;
  }

  IconData _getTemplateIcon(String templateName) {
    if (templateName.contains('invitation')) return Icons.mail_outline;
    if (templateName.contains('approved')) return Icons.check_circle_outline;
    if (templateName.contains('rejected')) return Icons.cancel_outlined;
    if (templateName.contains('application') ||
        templateName.contains('submitted')) return Icons.description_outlined;
    if (templateName.contains('order_placed')) {
      return Icons.shopping_cart_outlined;
    }
    if (templateName.contains('shipped')) return Icons.local_shipping_outlined;
    if (templateName.contains('delivered')) return Icons.inventory_outlined;
    if (templateName.contains('order')) return Icons.update_outlined;
    if (templateName.contains('staff_welcome')) return Icons.badge_outlined;
    if (templateName.contains('staff_removed')) {
      return Icons.person_remove_outlined;
    }
    if (templateName.contains('admin_welcome')) {
      return Icons.admin_panel_settings_outlined;
    }
    if (templateName.contains('admin_removed')) {
      return Icons.person_remove_outlined;
    }
    if (templateName.contains('admin_password_reset')) {
      return Icons.lock_reset_outlined;
    }
    return Icons.email_outlined;
  }
}
