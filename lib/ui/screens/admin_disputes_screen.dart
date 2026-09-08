import 'package:flutter/material.dart';
import 'package:universal_html/html.dart' as html;

import '../../services/admin_api.dart';
import '../../services/merchant_auth_service.dart';
import '../../theme/merchant_theme.dart';

class AdminDisputesScreen extends StatefulWidget {
  const AdminDisputesScreen({super.key});

  @override
  State<AdminDisputesScreen> createState() => _AdminDisputesScreenState();
}

class _AdminDisputesScreenState extends State<AdminDisputesScreen> {
  final _api = AdminApi.instance;

  bool _isLoading = true;
  String? _error;
  List<Map<String, dynamic>> _disputes = [];
  int? _expandedDisputeId;

  String _statusFilter = 'escalated'; // 'all', 'escalated', 'resolved_refunded', 'resolved_rejected'

  @override
  void initState() {
    super.initState();
    _loadDisputes();
  }

  Future<void> _loadDisputes() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final disputes = await _api.fetchDisputes(
        status: _statusFilter != 'all' ? _statusFilter : null,
      );
      setState(() {
        _disputes = disputes;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _arbitrateDispute(int disputeId, String decision, String notes) async {
    try {
      await _api.arbitrateDispute(disputeId, decision: decision, notes: notes);
      _loadDisputes();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(decision == 'refund' 
                ? 'Arbitration complete: Buyer refunded.' 
                : 'Arbitration complete: Claim rejected (case closed).'),
            backgroundColor: MerchantColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Arbitration failed: $e'), backgroundColor: MerchantColors.error),
        );
      }
    }
  }

  void _showArbitrationDialog(int disputeId, String decision) {
    final noteController = TextEditingController();
    bool isSubmitting = false;

    final title = decision == 'refund' ? 'Resolve in favor of Buyer (Refund)' : 'Resolve in favor of Merchant (Reject Claim)';
    final description = decision == 'refund'
        ? 'This will process a full refund to the buyer’s wallet and close this case. Enter your arbitration notes below.'
        : 'This will deny the buyer’s refund request and close this case. Enter your arbitration notes below.';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            title: Text(title),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(description, style: const TextStyle(fontSize: 13)),
                const SizedBox(height: 12),
                TextField(
                  controller: noteController,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Arbitration Notes *',
                    hintText: 'Enter notes detailing your decision',
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: decision == 'refund' ? MerchantColors.success : MerchantColors.error,
                ),
                onPressed: isSubmitting
                    ? null
                    : () async {
                        final note = noteController.text.trim();
                        if (note.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Arbitration notes are required'), backgroundColor: MerchantColors.error),
                          );
                          return;
                        }
                        setDialogState(() => isSubmitting = true);
                        await _arbitrateDispute(disputeId, decision, note);
                        if (mounted) Navigator.pop(ctx);
                      },
                child: isSubmitting
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Execute Decision'),
              ),
            ],
          );
        },
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'pending_merchant':
        return Colors.amber;
      case 'merchant_responded':
        return Colors.blue;
      case 'escalated':
        return Colors.orange;
      case 'resolved_refunded':
        return MerchantColors.success;
      case 'resolved_rejected':
        return MerchantColors.error;
      case 'cancelled':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }

  double? _safeDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  int? _safeInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bool isMobile = MediaQuery.of(context).size.width < 600;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Arbitration Queue',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : MerchantColors.lightTextPrimary,
                      ),
                    ),
                    const Text(
                      'Arbitrate escalated order disputes on the platform.',
                      style: TextStyle(fontSize: 13, color: Colors.grey),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: _loadDisputes,
                icon: const Icon(Icons.refresh),
                tooltip: 'Refresh',
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Filter Row
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildFilterChip('All Disputes', 'all', isDark),
                const SizedBox(width: 8),
                _buildFilterChip('Awaiting Arbitration', 'escalated', isDark, color: Colors.orange),
                const SizedBox(width: 8),
                _buildFilterChip('Refunded', 'resolved_refunded', isDark, color: MerchantColors.success),
                const SizedBox(width: 8),
                _buildFilterChip('Claims Denied', 'resolved_rejected', isDark, color: MerchantColors.error),
              ],
            ),
          ),
          const SizedBox(height: 24),

          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.error_outline, size: 48, color: MerchantColors.error),
                            const SizedBox(height: 16),
                            Text(_error!, style: TextStyle(color: MerchantColors.error)),
                            const SizedBox(height: 16),
                            ElevatedButton(onPressed: _loadDisputes, child: const Text('Retry')),
                          ],
                        ),
                      )
                    : _disputes.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.gavel_outlined, size: 64, color: isDark ? Colors.white24 : Colors.black12),
                                const SizedBox(height: 16),
                                Text(
                                  'No escalated disputes in this queue.',
                                  style: TextStyle(color: isDark ? Colors.white54 : MerchantColors.lightTextSecondary),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            itemCount: _disputes.length,
                            itemBuilder: (context, index) {
                              final d = _disputes[index];
                              return _buildDisputeCard(d, isDark, isMobile);
                            },
                          ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String value, bool isDark, {Color? color}) {
    final isSelected = _statusFilter == value;
    final activeColor = color ?? MerchantColors.primaryTeal;
    
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        if (selected) {
          setState(() => _statusFilter = value);
          _loadDisputes();
        }
      },
      selectedColor: activeColor.withOpacity(0.2),
      side: BorderSide.none,
      labelStyle: TextStyle(
        color: isSelected 
            ? activeColor 
            : (isDark ? Colors.white70 : Colors.black87),
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
    );
  }

  Widget _buildDisputeCard(Map<String, dynamic> dispute, bool isDark, bool isMobile) {
    final id = _safeInt(dispute['id']) ?? 0;
    final isExpanded = _expandedDisputeId == id;
    final status = dispute['status']?.toString() ?? 'escalated';
    final statusColor = _getStatusColor(status);
    final total = _safeDouble(dispute['requested_amount']) ?? 0.0;
    final merchantName = dispute['merchant_name'] ?? 'Merchant';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark ? MerchantColors.darkSurface : Colors.white,
        borderRadius: const BorderRadius.only(
          topRight: Radius.circular(16),
          bottomRight: Radius.circular(16),
          topLeft: Radius.circular(4),
          bottomLeft: Radius.circular(4),
        ),
        border: Border(
          left: BorderSide(
            color: MerchantColors.primaryTeal.withOpacity(isExpanded ? 0.8 : 0.3),
            width: 4.0,
          ),
        ),
        boxShadow: isExpanded
            ? [
                BoxShadow(
                  color: MerchantColors.primaryTeal.withOpacity(0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () async {
              if (!isExpanded) {
                // Load details + messages
                try {
                  final details = await _api.fetchDisputeDetail(id);
                  setState(() {
                    _disputes[_disputes.indexWhere((item) => item['id'] == id)] = details;
                    _expandedDisputeId = id;
                  });
                } catch (e) {
                  debugPrint('Error loading dispute details: $e');
                }
              } else {
                setState(() => _expandedDisputeId = null);
              }
            },
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: isMobile ? CrossAxisAlignment.start : CrossAxisAlignment.center,
                children: [
                  Icon(
                    isExpanded ? Icons.expand_less : Icons.expand_more,
                    color: isDark ? Colors.white54 : MerchantColors.lightTextSecondary,
                  ),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(Icons.gavel, color: statusColor, size: 24),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: isMobile
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Order #${dispute['order_number'] ?? dispute['order']?['order_number'] ?? 'N/A'}',
                                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'KCC ${total.toStringAsFixed(2)}',
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Merchant: $merchantName | Reason: ${dispute['reason_label'] ?? dispute['reason'] ?? 'Claimed'}',
                                      style: TextStyle(
                                        color: isDark ? Colors.white54 : MerchantColors.lightTextSecondary,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: statusColor.withOpacity(0.15),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      (dispute['status_label'] ?? status).toUpperCase(),
                                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: statusColor),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          )
                        : Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Order #${dispute['order_number'] ?? dispute['order']?['order_number'] ?? 'N/A'}',
                                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Merchant: $merchantName | Reason: ${dispute['reason_label'] ?? dispute['reason'] ?? 'Claimed'}',
                                      style: TextStyle(color: isDark ? Colors.white54 : MerchantColors.lightTextSecondary, fontSize: 13),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    'KCC ${total.toStringAsFixed(2)}',
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                  ),
                                  const SizedBox(height: 4),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: statusColor.withOpacity(0.15),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      (dispute['status_label'] ?? status).toUpperCase(),
                                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: statusColor),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                  ),
                ],
              ),
            ),
          ),
          if (isExpanded) _buildExpandedDisputeDetails(dispute, isDark, status),
        ],
      ),
    );
  }

  Widget _buildExpandedDisputeDetails(Map<String, dynamic> dispute, bool isDark, String status) {
    final id = _safeInt(dispute['id']) ?? 0;
    final explanation = dispute['explanation']?.toString() ?? 'No explanation provided.';
    final evidenceUrls = dispute['evidence_urls'] as List? ?? [];
    final messages = dispute['messages'] as List? ?? [];

    final canArbitrate = status == 'escalated' &&
        (MerchantAuthService().currentSession?.canResolveDisputes ?? false);

    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 0).copyWith(bottom: 16),
      decoration: BoxDecoration(
        color: isDark
            ? MerchantColors.primaryTeal.withOpacity(0.06)
            : MerchantColors.primaryTeal.withOpacity(0.04),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Buyer Claim Explanation:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: isDark ? Colors.white : MerchantColors.lightTextPrimary)),
          const SizedBox(height: 8),
          Text(explanation, style: const TextStyle(fontSize: 13)),

          if (evidenceUrls.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text('Evidence Files:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: isDark ? Colors.white : MerchantColors.lightTextPrimary)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: evidenceUrls.map((url) {
                return MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    onTap: () => html.window.open(url.toString(), '_blank'),
                    child: Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          url.toString(),
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => const Center(child: Icon(Icons.file_present)),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],

          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 12),
          Text('Dispute Conversation & Event Logs:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: isDark ? Colors.white : MerchantColors.lightTextPrimary)),
          const SizedBox(height: 8),

          if (messages.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text('No messages or event logs recorded.', style: TextStyle(fontSize: 12, color: Colors.grey)),
            )
          else
            Container(
              constraints: const BoxConstraints(maxHeight: 300),
              decoration: BoxDecoration(
                color: isDark ? Colors.black26 : Colors.white54,
                borderRadius: BorderRadius.circular(8),
              ),
              child: ListView.builder(
                shrinkWrap: true,
                padding: const EdgeInsets.all(12),
                itemCount: messages.length,
                itemBuilder: (context, index) {
                  final msg = messages[index];
                  final sender = msg['sender_type']?.toString() ?? 'buyer';

                  final senderLabel = sender == 'merchant'
                      ? 'Merchant'
                      : (sender == 'buyer' ? 'Buyer' : 'Platform Arbitrator');
                  final labelColor = sender == 'merchant'
                      ? Colors.orange
                      : (sender == 'buyer' ? Colors.blue : Colors.redAccent);

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          senderLabel,
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: labelColor),
                        ),
                        const SizedBox(height: 2),
                        Text(msg['message']?.toString() ?? '', style: const TextStyle(fontSize: 13)),
                        if (msg['attachments'] != null && (msg['attachments'] as List).isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 4,
                            children: (msg['attachments'] as List).map((att) => MouseRegion(
                              cursor: SystemMouseCursors.click,
                              child: GestureDetector(
                                onTap: () => html.window.open(att.toString(), '_blank'),
                                child: const Chip(
                                  label: Text('View Attachment', style: TextStyle(fontSize: 10)),
                                  avatar: Icon(Icons.attachment, size: 12),
                                ),
                              ),
                            )).toList(),
                          ),
                        ]
                      ],
                    ),
                  );
                },
              ),
            ),

          if (canArbitrate) ...[
            const SizedBox(height: 24),
            Row(
              children: [
                FilledButton.icon(
                  onPressed: () => _showArbitrationDialog(id, 'refund'),
                  icon: const Icon(Icons.gavel, size: 18),
                  label: const Text('Arbitrate: Refund Buyer'),
                  style: FilledButton.styleFrom(backgroundColor: MerchantColors.success),
                ),
                const SizedBox(width: 12),
                OutlinedButton.icon(
                  onPressed: () => _showArbitrationDialog(id, 'reject'),
                  icon: const Icon(Icons.close, size: 18),
                  label: const Text('Arbitrate: Reject Claim'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: MerchantColors.error,
                    side: BorderSide(color: MerchantColors.error),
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
