import 'package:flutter/material.dart';
import 'package:universal_html/html.dart' as html;

import '../../services/merchant_api.dart';
import '../../theme/merchant_theme.dart';

class MerchantDisputesScreen extends StatefulWidget {
  const MerchantDisputesScreen({super.key});

  @override
  State<MerchantDisputesScreen> createState() => _MerchantDisputesScreenState();
}

class _MerchantDisputesScreenState extends State<MerchantDisputesScreen> {
  final _api = MerchantApi.instance;

  bool _isLoading = true;
  String? _error;
  List<Map<String, dynamic>> _disputes = [];
  int? _expandedDisputeId;
  
  final Map<int, TextEditingController> _chatControllers = {};
  final Map<int, bool> _sendingState = {};

  @override
  void initState() {
    super.initState();
    _loadDisputes();
  }

  @override
  void dispose() {
    for (final controller in _chatControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _loadDisputes() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final disputes = await _api.fetchDisputes();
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

  Future<void> _respondToDispute(int disputeId, String responseType, String notes) async {
    try {
      await _api.respondToDispute(disputeId, responseType: responseType, notes: notes);
      _loadDisputes();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(responseType == 'accept_refund' 
              ? 'Dispute approved and refunded.' 
              : 'Dispute response sent (declined).'),
            backgroundColor: MerchantColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed: $e'), backgroundColor: MerchantColors.error),
        );
      }
    }
  }

  void _showDeclineDialog(int disputeId) {
    final noteController = TextEditingController();
    bool isSubmitting = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            title: const Text('Decline Dispute Claim'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Provide an explanation for declining this claim. The buyer will see this response.', style: TextStyle(fontSize: 13)),
                const SizedBox(height: 12),
                TextField(
                  controller: noteController,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Explanation *',
                    hintText: 'Enter explanation',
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
                style: FilledButton.styleFrom(backgroundColor: MerchantColors.error),
                onPressed: isSubmitting
                    ? null
                    : () async {
                        final note = noteController.text.trim();
                        if (note.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Explanation is required'), backgroundColor: MerchantColors.error),
                          );
                          return;
                        }
                        setDialogState(() => isSubmitting = true);
                        await _respondToDispute(disputeId, 'decline', note);
                        if (mounted) Navigator.pop(ctx);
                      },
                child: isSubmitting
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Decline Claim'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _sendChatMessage(int disputeId) async {
    final controller = _chatControllers.putIfAbsent(disputeId, () => TextEditingController());
    final text = controller.text.trim();
    if (text.isEmpty) return;

    setState(() => _sendingState[disputeId] = true);
    try {
      await _api.sendDisputeMessage(disputeId, message: text);
      controller.clear();
      
      // Reload dispute detail to get updated chat log
      final updatedDetail = await _api.fetchDisputeDetail(disputeId);
      setState(() {
        final index = _disputes.indexWhere((d) => d['id'] == disputeId);
        if (index != -1) {
          _disputes[index]['messages'] = updatedDetail['messages'];
        }
        _sendingState[disputeId] = false;
      });
    } catch (e) {
      setState(() => _sendingState[disputeId] = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to send message: $e'), backgroundColor: MerchantColors.error),
        );
      }
    }
  }

  Color _getStatusColor(String status) {
    return switch (status) {
      'pending_merchant' => Colors.amber,
      'merchant_responded' => Colors.blue,
      'escalated' => Colors.orange,
      'resolved_refunded' => MerchantColors.success,
      'resolved_rejected' => MerchantColors.error,
      'cancelled' => Colors.grey,
      _ => Colors.grey,
    };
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
                child: Text(
                  'Order Disputes',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : MerchantColors.lightTextPrimary,
                  ),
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
                                Icon(Icons.shield_outlined, size: 64, color: isDark ? Colors.white24 : Colors.black12),
                                const SizedBox(height: 16),
                                Text(
                                  'No claims or disputes recorded.',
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

  Widget _buildDisputeCard(Map<String, dynamic> dispute, bool isDark, bool isMobile) {
    final id = _safeInt(dispute['id']) ?? 0;
    final isExpanded = _expandedDisputeId == id;
    final status = dispute['status']?.toString() ?? 'pending_merchant';
    final statusColor = _getStatusColor(status);
    final total = _safeDouble(dispute['requested_amount']) ?? 0.0;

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
                    child: Icon(Icons.shield, color: statusColor, size: 24),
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
                                      'Reason: ${dispute['reason_label'] ?? dispute['reason'] ?? 'Claimed'}',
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
                                      'Reason: ${dispute['reason_label'] ?? dispute['reason'] ?? 'Claimed'}',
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

    final canRespond = status == 'pending_merchant' || status == 'merchant_responded';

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
          Text('Buyer Explanation:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: isDark ? Colors.white : MerchantColors.lightTextPrimary)),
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
          Text('Resolution / Chat Log:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: isDark ? Colors.white : MerchantColors.lightTextPrimary)),
          const SizedBox(height: 8),
          
          if (messages.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text('No messages recorded.', style: TextStyle(fontSize: 12, color: Colors.grey)),
            )
          else
            Container(
              constraints: const BoxConstraints(maxHeight: 240),
              decoration: BoxDecoration(
                color: isDark ? Colors.black26 : Colors.white54,
                borderRadius: BorderRadius.circular(8),
              ),
              child: ListView.builder(
                shrinkWrap: true,
                padding: const EdgeInsets.all(8),
                itemCount: messages.length,
                itemBuilder: (context, index) {
                  final msg = messages[index];
                  final sender = msg['sender_type']?.toString() ?? 'buyer';
                  
                  final isMe = sender == 'merchant';
                  final senderLabel = sender == 'merchant' 
                      ? 'You (Merchant)' 
                      : (sender == 'buyer' ? 'Buyer' : 'Platform Arbitrator');
                  final labelColor = sender == 'merchant'
                      ? MerchantColors.primaryTeal
                      : (sender == 'buyer' ? Colors.blue : Colors.redAccent);

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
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

          if (canRespond) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _chatControllers.putIfAbsent(id, () => TextEditingController()),
                    decoration: InputDecoration(
                      hintText: 'Type a message to the buyer...',
                      suffixIcon: IconButton(
                        icon: _sendingState[id] == true
                            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.send, color: MerchantColors.primaryTeal),
                        onPressed: () => _sendChatMessage(id),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],

          if (canRespond) ...[
            const SizedBox(height: 20),
            Row(
              children: [
                FilledButton.icon(
                  onPressed: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Approve Dispute Refund?'),
                        content: const Text('Are you sure you want to approve this dispute claim? Doing so will process a full refund to the buyer’s wallet directly.'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Approve & Refund')),
                        ],
                      ),
                    );
                    if (confirm == true) {
                      await _respondToDispute(id, 'accept_refund', 'Refund approved by merchant.');
                    }
                  },
                  icon: const Icon(Icons.check, size: 18),
                  label: const Text('Approve & Refund'),
                  style: FilledButton.styleFrom(backgroundColor: MerchantColors.success),
                ),
                const SizedBox(width: 12),
                OutlinedButton.icon(
                  onPressed: () => _showDeclineDialog(id),
                  icon: const Icon(Icons.close, size: 18),
                  label: const Text('Decline Claim'),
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
