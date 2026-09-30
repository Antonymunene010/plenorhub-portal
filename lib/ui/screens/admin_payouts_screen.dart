import 'package:flutter/material.dart';

import '../../services/admin_api.dart';
import '../../services/merchant_auth_service.dart';
import '../../services/localization_service.dart';
import '../../theme/admin_colors.dart';
import '../widgets/admin_buttons.dart';

class AdminPayoutsScreen extends StatefulWidget {
  const AdminPayoutsScreen({super.key});

  @override
  State<AdminPayoutsScreen> createState() => _AdminPayoutsScreenState();
}

class _AdminPayoutsScreenState extends State<AdminPayoutsScreen> {
  String? _statusFilter;
  bool _isLoading = true;
  String? _error;
  
  List<Map<String, dynamic>> _payouts = [];
  Map<String, dynamic> _stats = {};
  


  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final results = await Future.wait([
        AdminApi.instance.fetchMerchantPayouts(status: _statusFilter),
        AdminApi.instance.fetchPayoutStats(),
      ]);
      
      setState(() {
        _payouts = (results[0] as List).cast<Map<String, dynamic>>();
        _stats = results[1] as Map<String, dynamic>;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
      case 'completed':
        return const Color(0xFF10B981);
      case 'pending':
        return const Color(0xFFF59E0B);
      case 'rejected':
        return const Color(0xFFEF4444);
      default:
        return const Color(0xFF6B7280);
    }
  }

  IconData _statusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
      case 'completed':
        return Icons.check_circle_rounded;
      case 'pending':
        return Icons.schedule_rounded;
      case 'rejected':
        return Icons.cancel_rounded;
      default:
        return Icons.help_rounded;
    }
  }

  String _formatRelativeTime(String? timestamp) {
    if (timestamp == null) return 'Unknown';
    try {
      final dt = DateTime.parse(timestamp);
      final diff = DateTime.now().difference(dt);
      if (diff.inMinutes < 1) return 'Just now';
      if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
      if (diff.inHours < 24) return '${diff.inHours}h ago';
      if (diff.inDays < 7) return '${diff.inDays}d ago';
      return '${dt.day}/${dt.month}/${dt.year}';
    } catch (e) {
      return 'Unknown';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bool isMobile = MediaQuery.of(context).size.width < 600;

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(_error!, style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: _loadData, child: const Text('Retry')),
          ],
        ),
      );
    }

    final pendingCount = _stats['pending_count'] ?? 0;
    final approvedCount = _stats['completed_count'] ?? 0;
    final rejectedCount = _stats['rejected_count'] ?? 0;
    final totalRequestedUsd = (_stats['total_requested_usd'] ?? 0).toDouble();

    return Column(
      children: [
        // Header with stats
        Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Action buttons
              Row(
                children: [
                  AdminPrimaryButton(
                    onPressed: _loadData,
                    icon: Icons.refresh_rounded,
                    label: context.tr('refresh'),
                  ),
                  const Spacer(),
                  // Total amount chip
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.teal.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.teal.withValues(alpha: 0.2)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(context.tr('total_requested'), style: TextStyle(color: Colors.teal.withValues(alpha: 0.7), fontSize: 13)),
                        const SizedBox(width: 8),
                        Text('\$${totalRequestedUsd.toStringAsFixed(2)}', style: const TextStyle(color: Colors.teal, fontWeight: FontWeight.w700, fontSize: 14)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              
              isMobile
                  ? Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _StatsCard(
                                title: context.tr('pending'),
                                count: pendingCount,
                                icon: Icons.schedule_rounded,
                                color: const Color(0xFFF59E0B),
                                isSelected: _statusFilter == 'pending',
                                onTap: () {
                                  setState(() => _statusFilter = _statusFilter == 'pending' ? null : 'pending');
                                  _loadData();
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _StatsCard(
                                title: context.tr('approved'),
                                count: approvedCount,
                                icon: Icons.check_circle_rounded,
                                color: const Color(0xFF10B981),
                                isSelected: _statusFilter == 'approved',
                                onTap: () {
                                  setState(() => _statusFilter = _statusFilter == 'approved' ? null : 'completed');
                                  _loadData();
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _StatsCard(
                                title: context.tr('rejected'),
                                count: rejectedCount,
                                icon: Icons.cancel_rounded,
                                color: const Color(0xFFEF4444),
                                isSelected: _statusFilter == 'rejected',
                                onTap: () {
                                  setState(() => _statusFilter = _statusFilter == 'rejected' ? null : 'rejected');
                                  _loadData();
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        Expanded(
                          child: _StatsCard(
                            title: context.tr('pending'),
                            count: pendingCount,
                            icon: Icons.schedule_rounded,
                            color: const Color(0xFFF59E0B),
                            isSelected: _statusFilter == 'pending',
                            onTap: () {
                              setState(() => _statusFilter = _statusFilter == 'pending' ? null : 'pending');
                              _loadData();
                            },
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _StatsCard(
                            title: context.tr('approved'),
                            count: approvedCount,
                            icon: Icons.check_circle_rounded,
                            color: const Color(0xFF10B981),
                            isSelected: _statusFilter == 'approved',
                            onTap: () {
                              setState(() => _statusFilter = _statusFilter == 'approved' ? null : 'completed');
                              _loadData();
                            },
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _StatsCard(
                            title: context.tr('rejected'),
                            count: rejectedCount,
                            icon: Icons.cancel_rounded,
                            color: const Color(0xFFEF4444),
                            isSelected: _statusFilter == 'rejected',
                            onTap: () {
                              setState(() => _statusFilter = _statusFilter == 'rejected' ? null : 'rejected');
                              _loadData();
                            },
                          ),
                        ),
                      ],
                    ),
            ],
          ),
        ),
        
        // Payouts list
        Expanded(
          child: _payouts.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.account_balance_wallet_rounded,
                        size: 64,
                        color: isDark ? Colors.white.withValues(alpha: 0.2) : AdminColors.lightBorder,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _statusFilter != null 
                            ? '${context.tr('no_data')} - ${context.tr(_statusFilter!)}' 
                            : context.tr('no_payout_requests_yet'),
                        style: TextStyle(
                          color: isDark ? Colors.white54 : AdminColors.lightTextSecondary,
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  itemCount: _payouts.length,
                  itemBuilder: (context, index) {
                    final payout = _payouts[index];
                    return _PayoutCard(
                      payout: payout,
                      statusColor: _statusColor(payout['status'] ?? 'pending'),
                      statusIcon: _statusIcon(payout['status'] ?? 'pending'),
                      relativeTime: _formatRelativeTime(payout['created_at']),
                      onTap: () => _showPayoutDetails(payout),
                    );
                  },
                ),
        ),
      ],
    );
  }

  void _showPayoutDetails(Map<String, dynamic> payout) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final status = payout['status'] ?? 'pending';
    final color = _statusColor(status);
    final amountKcc = (payout['amount'] ?? 0).toDouble();
    final amountUsd = (payout['amount_usd'] ?? amountKcc).toDouble();
    final isPending = status.toLowerCase() == 'pending';

    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SingleChildScrollView(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 24,
            bottom: 24 + MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(_statusIcon(status), color: color, size: 28),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Payout Request',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            status.toUpperCase(),
                            style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('\$${amountUsd.toStringAsFixed(2)}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                      Text('(${amountKcc.toStringAsFixed(0)} points)', style: TextStyle(color: isDark ? Colors.white54 : AdminColors.lightTextSecondary)),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Divider(color: isDark ? Colors.white12 : AdminColors.lightBorder),
              const SizedBox(height: 16),
              
              // Merchant info
              _DetailRow(label: 'Merchant', value: payout['merchant']?['name'] ?? 'Unknown'),
              _DetailRow(label: 'Payout Method', value: (payout['method'] ?? 'bank').toString().toUpperCase()),
              _DetailRow(label: 'Created', value: _formatRelativeTime(payout['created_at'])),
              if (payout['processed_at'] != null)
                _DetailRow(label: 'Processed', value: _formatRelativeTime(payout['processed_at'])),
              
              // Payment details
              const SizedBox(height: 16),
              Text('Payment Details', style: TextStyle(fontWeight: FontWeight.w600, color: isDark ? Colors.white70 : AdminColors.lightTextSecondary)),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: _buildPaymentDetails(payout['details'] ?? {}, isDark),
              ),
              
              // Actions for pending payouts
              if (isPending && (MerchantAuthService().currentSession?.canApprovePayouts ?? false)) ...[
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _rejectPayout(payout),
                        icon: const Icon(Icons.cancel_outlined, color: Colors.red),
                        label: const Text('Reject', style: TextStyle(color: Colors.red)),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.red),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _approvePayout(payout),
                        icon: const Icon(Icons.check_circle_outline),
                        label: const Text('Approve'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF10B981),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildPaymentDetails(Map<String, dynamic> details, bool isDark) {
    if (details.isEmpty) {
      return Text('No payment details available', style: TextStyle(color: isDark ? Colors.white54 : AdminColors.lightTextSecondary));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: details.entries.map((entry) {
        final key = entry.key.replaceAll('_', ' ').split(' ').map((w) => w.isNotEmpty ? '${w[0].toUpperCase()}${w.substring(1)}' : '').join(' ');
        return Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(
            children: [
              Text('$key: ', style: TextStyle(color: isDark ? Colors.white54 : AdminColors.lightTextSecondary, fontSize: 13)),
              Text(entry.value?.toString() ?? 'N/A', style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
            ],
          ),
        );
      }).toList(),
    );
  }

  Future<void> _approvePayout(Map<String, dynamic> payout) async {
    Navigator.pop(context);
    try {
      await AdminApi.instance.approvePayout(payout['id']);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Payout approved successfully'), backgroundColor: Colors.green),
        );
      }
      await _loadData();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to approve: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _rejectPayout(Map<String, dynamic> payout) async {
    final reasonController = TextEditingController();
    
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reject Payout'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Please provide a reason for rejection:'),
            const SizedBox(height: 16),
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(
                labelText: 'Reason',
                hintText: 'e.g., Invalid payment details',
              ),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Reject'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      Navigator.pop(context);
      try {
        await AdminApi.instance.rejectPayout(payout['id'], reason: reasonController.text);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Payout rejected'), backgroundColor: Colors.orange),
          );
        }
        await _loadData();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to reject: $e'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }
}

class _StatsCard extends StatelessWidget {
  final String title;
  final int count;
  final IconData icon;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  const _StatsCard({
    required this.title,
    required this.count,
    required this.icon,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool isMobile = MediaQuery.of(context).size.width < 600;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.all(isMobile ? 12 : 20),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.15) : Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isSelected ? color : Colors.transparent, width: 2),
        ),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(isMobile ? 8 : 10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: isMobile ? 18 : 22),
            ),
            SizedBox(width: isMobile ? 10 : 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Builder(builder: (ctx) {
                    final isDark = Theme.of(ctx).brightness == Brightness.dark;
                    return Text(
                      title,
                      style: TextStyle(color: isDark ? Colors.white.withValues(alpha: 0.7) : AdminColors.lightTextSecondary, fontSize: isMobile ? 11 : 13),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    );
                  }),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(count.toString(), style: TextStyle(color: color, fontSize: isMobile ? 22 : 28, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PayoutCard extends StatelessWidget {
  final Map<String, dynamic> payout;
  final Color statusColor;
  final IconData statusIcon;
  final String relativeTime;
  final VoidCallback onTap;

  const _PayoutCard({
    required this.payout,
    required this.statusColor,
    required this.statusIcon,
    required this.relativeTime,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final amountKcc = (payout['amount'] ?? 0).toDouble();
    final amountUsd = (payout['amount_usd'] ?? amountKcc).toDouble();
    final merchant = payout['merchant'] as Map<String, dynamic>?;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              // Status icon
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(statusIcon, color: statusColor, size: 24),
              ),
              const SizedBox(width: 16),
              
              // Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          merchant?['name'] ?? 'Unknown Merchant',
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            (payout['status'] ?? 'pending').toString().toUpperCase(),
                            style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(Icons.account_balance, size: 14, color: isDark ? Colors.white.withValues(alpha: 0.5) : AdminColors.lightTextSecondary),
                        const SizedBox(width: 4),
                        Text(
                          (payout['method'] ?? 'bank').toString().toUpperCase(),
                          style: TextStyle(color: isDark ? Colors.white.withValues(alpha: 0.7) : AdminColors.lightTextSecondary, fontSize: 13),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              
              // Amount and time
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('\$${amountUsd.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                  const SizedBox(height: 4),
                  Text(relativeTime, style: TextStyle(color: isDark ? Colors.white38 : AdminColors.lightTextSecondary.withValues(alpha: 0.7), fontSize: 11)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(label, style: TextStyle(color: isDark ? Colors.white54 : AdminColors.lightTextSecondary)),
          ),
          Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w500))),
        ],
      ),
    );
  }
}
