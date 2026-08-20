import 'package:flutter/material.dart';
import '../../services/localization_service.dart';
import '../../services/merchant_api.dart';
import '../../theme/merchant_theme.dart';

class PayoutSettingsScreen extends StatefulWidget {
  const PayoutSettingsScreen({super.key});

  @override
  State<PayoutSettingsScreen> createState() => _PayoutSettingsScreenState();
}

class _PayoutSettingsScreenState extends State<PayoutSettingsScreen> {
  final _api = MerchantApi.instance;
  
  bool _isLoading = true;
  bool _isSaving = false;
  bool _isRequestingPayout = false;
  String? _error;
  
  // Payment method
  String _payoutMethod = 'bank';
  
  // Bank details
  final _bankNameController = TextEditingController();
  final _accountNameController = TextEditingController();
  final _accountNumberController = TextEditingController();
  final _swiftCodeController = TextEditingController();
  
  // PayPal details
  final _paypalEmailController = TextEditingController();
  
  // Payout request
  final _payoutAmountController = TextEditingController();
  
  // Balance info
  double _balance = 0;
  double _pendingBalance = 0;
  double _minimumPayout = 100;
  
  // Currency info
  String _merchantCurrency = 'USD';
  double _exchangeRateToUsd = 1.0;
  
  // Payout history
  List<Map<String, dynamic>> _payouts = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _bankNameController.dispose();
    _accountNameController.dispose();
    _accountNumberController.dispose();
    _swiftCodeController.dispose();
    _paypalEmailController.dispose();
    _payoutAmountController.dispose();
    super.dispose();
  }

  String _currencySymbol() {
    return switch (_merchantCurrency.toUpperCase()) {
      'USD' => '\$',
      'CNY' || 'RMB' => '¥',
      'EUR' => '€',
      'GBP' => '£',
      'AUD' => 'A\$',
      'MYR' => 'RM',
      'JPY' => '¥',
      'KRW' => '₩',
      'SGD' => 'S\$',
      'INR' => '₹',
      _ => '$_merchantCurrency ',
    };
  }

  double _toUsd(double merchantAmount) {
    return double.parse((merchantAmount * _exchangeRateToUsd).toStringAsFixed(2));
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final results = await Future.wait([
        _api.getPaymentDetails(),
        _api.fetchDashboard(),
        _api.getPayouts(),
      ]);
      
      final details = results[0] as Map<String, dynamic>;
      final dashboard = results[1] as Map<String, dynamic>;
      final payouts = results[2] as List<dynamic>;
      
      setState(() {
        _payoutMethod = details['payout_method'] ?? 'bank';
        _minimumPayout = (details['minimum_payout'] ?? 100).toDouble();
        
        final payoutDetails = details['payout_details'] as Map<String, dynamic>? ?? {};
        _bankNameController.text = payoutDetails['bank_name'] ?? '';
        _accountNameController.text = payoutDetails['account_name'] ?? '';
        _accountNumberController.text = payoutDetails['account_number'] ?? '';
        _swiftCodeController.text = payoutDetails['swift_code'] ?? '';
        _paypalEmailController.text = payoutDetails['paypal_email'] ?? '';
        
        _balance = (dashboard['balance'] ?? 0).toDouble();
        _pendingBalance = (dashboard['pending_balance'] ?? 0).toDouble();
        _merchantCurrency = dashboard['merchant_currency']?.toString() ?? 'USD';
        _exchangeRateToUsd = (dashboard['exchange_rate_to_usd'] ?? 1.0).toDouble();
        
        _payouts = payouts.map((p) => p as Map<String, dynamic>).toList();
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _savePaymentDetails() async {
    setState(() => _isSaving = true);

    try {
      final payoutDetails = _payoutMethod == 'bank'
          ? {
              'bank_name': _bankNameController.text,
              'account_name': _accountNameController.text,
              'account_number': _accountNumberController.text,
              'swift_code': _swiftCodeController.text,
            }
          : {
              'paypal_email': _paypalEmailController.text,
            };

      await _api.updatePaymentDetails(
        payoutMethod: _payoutMethod,
        payoutDetails: payoutDetails,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Payment details saved'), backgroundColor: Color(0xFF10B981)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: MerchantColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _requestPayout() async {
    final amount = double.tryParse(_payoutAmountController.text) ?? 0;
    final symbol = _currencySymbol();
    if (amount < _minimumPayout) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Minimum payout is $symbol${_minimumPayout.toStringAsFixed(2)}'),
          backgroundColor: const Color(0xFFF59E0B),
        ),
      );
      return;
    }
    if (amount > _balance) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Insufficient balance'), backgroundColor: Color(0xFFEF4444)),
      );
      return;
    }

    setState(() => _isRequestingPayout = true);

    try {
      await _api.requestPayout(amount);
      _payoutAmountController.clear();
      await _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Payout requested! Waiting for admin approval.'), backgroundColor: Color(0xFF10B981)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: const Color(0xFFEF4444)),
        );
      }
    } finally {
      if (mounted) setState(() => _isRequestingPayout = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('payout_settings')),
        backgroundColor: isDark ? MerchantColors.darkBackground : Colors.white,
        elevation: 0,
      ),
      backgroundColor: isDark ? MerchantColors.darkBackground : const Color(0xFFF7F8FA),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(_error!, style: const TextStyle(color: Color(0xFFEF4444))),
                      const SizedBox(height: 16),
                      ElevatedButton(onPressed: _loadData, child: Text(context.tr('retry'))),
                    ],
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildBalanceCard(isDark),
                      const SizedBox(height: 20),
                      _buildPayoutRequestSection(isDark),
                      const SizedBox(height: 20),
                      _buildPaymentDetailsSection(isDark),
                      const SizedBox(height: 20),
                      _buildPayoutHistory(isDark),
                    ],
                  ),
                ),
    );
  }

  Widget _buildBalanceCard(bool isDark) {
    final symbol = _currencySymbol();
    final balanceUsd = _toUsd(_balance);
    final isNonUsd = _merchantCurrency.toUpperCase() != 'USD';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0D9488), Color(0xFF14B8A6)],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0D9488).withValues(alpha: 0.25),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.account_balance_wallet_rounded, color: Colors.white70, size: 20),
              ),
              const SizedBox(width: 10),
              Text(
                context.tr('available_balance'),
                style: const TextStyle(color: Colors.white60, fontSize: 13, fontWeight: FontWeight.w500, letterSpacing: 0.5),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            '$symbol${_balance.toStringAsFixed(2)}',
            style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w700, letterSpacing: -0.5),
          ),
          if (isNonUsd) ...[
            const SizedBox(height: 4),
            Text(
              '≈ \$${balanceUsd.toStringAsFixed(2)} USD',
              style: const TextStyle(color: Colors.white54, fontSize: 14),
            ),
          ],
          if (_pendingBalance > 0) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFF59E0B).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.25)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.hourglass_empty, color: Color(0xFFF59E0B), size: 14),
                  const SizedBox(width: 6),
                  Text(
                    'Pending: $symbol${_pendingBalance.toStringAsFixed(2)}',
                    style: const TextStyle(color: Color(0xFFF59E0B), fontSize: 12, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPayoutRequestSection(bool isDark) {
    final symbol = _currencySymbol();
    final isNonUsd = _merchantCurrency.toUpperCase() != 'USD';
    final enteredAmount = double.tryParse(_payoutAmountController.text) ?? 0;
    final enteredUsd = _toUsd(enteredAmount);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? MerchantColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: isDark ? Colors.white10 : const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF0D9488).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.send_rounded, color: Color(0xFF0D9488), size: 18),
              ),
              const SizedBox(width: 12),
              Text(
                context.tr('request_payout'),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white : const Color(0xFF1F2937),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _payoutAmountController,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: '${context.tr("amount")} (${_merchantCurrency.toUpperCase()})',
              hintText: '${context.tr("minimum_payout")}: $symbol${_minimumPayout.toStringAsFixed(0)}',
              prefixText: symbol,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: isDark ? Colors.white12 : const Color(0xFFD1D5DB)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFF0D9488), width: 1.5),
              ),
            ),
            onChanged: (_) => setState(() {}),
          ),
          // Show USD equivalent when typing
          if (isNonUsd && enteredAmount > 0) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF0D9488).withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFF0D9488).withValues(alpha: 0.12)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.currency_exchange, size: 15, color: Color(0xFF0D9488)),
                  const SizedBox(width: 8),
                  Text(
                    '≈ \$${enteredUsd.toStringAsFixed(2)} USD',
                    style: const TextStyle(
                      color: Color(0xFF0D9488),
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '1 ${_merchantCurrency.toUpperCase()} = \$${_exchangeRateToUsd.toStringAsFixed(4)}',
                    style: TextStyle(
                      color: isDark ? Colors.white38 : const Color(0xFF9CA3AF),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isRequestingPayout ? null : _requestPayout,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0D9488),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                elevation: 0,
              ),
              child: _isRequestingPayout
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : Text(context.tr('request_payout'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentDetailsSection(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? MerchantColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: isDark ? Colors.white10 : const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.credit_card_rounded, color: Color(0xFF10B981), size: 18),
              ),
              const SizedBox(width: 12),
              Text(
                context.tr('payment_details'),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white : const Color(0xFF1F2937),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          
          // Payment Method Toggle
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _payoutMethod = 'bank'),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: _payoutMethod == 'bank'
                          ? const Color(0xFF0D9488)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: _payoutMethod == 'bank'
                            ? const Color(0xFF0D9488)
                            : (isDark ? Colors.white24 : const Color(0xFFD1D5DB)),
                      ),
                    ),
                    child: Center(
                      child: Text(
                        context.tr('bank_transfer'),
                        style: TextStyle(
                          color: _payoutMethod == 'bank'
                              ? Colors.white
                              : (isDark ? Colors.white70 : const Color(0xFF4B5563)),
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _payoutMethod = 'paypal'),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: _payoutMethod == 'paypal'
                          ? const Color(0xFF0D9488)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: _payoutMethod == 'paypal'
                            ? const Color(0xFF0D9488)
                            : (isDark ? Colors.white24 : const Color(0xFFD1D5DB)),
                      ),
                    ),
                    child: Center(
                      child: Text(
                        context.tr('paypal'),
                        style: TextStyle(
                          color: _payoutMethod == 'paypal'
                              ? Colors.white
                              : (isDark ? Colors.white70 : const Color(0xFF4B5563)),
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          
          // Dynamic form based on method
          if (_payoutMethod == 'bank') ...[
            _buildInput(_bankNameController, context.tr('bank_name'), isDark),
            const SizedBox(height: 12),
            _buildInput(_accountNameController, context.tr('account_name'), isDark),
            const SizedBox(height: 12),
            _buildInput(_accountNumberController, context.tr('account_number'), isDark),
            const SizedBox(height: 12),
            _buildInput(_swiftCodeController, context.tr('swift_code'), isDark),
          ] else ...[
            _buildInput(_paypalEmailController, context.tr('paypal_email'), isDark, keyboardType: TextInputType.emailAddress),
          ],
          const SizedBox(height: 20),
          
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isSaving ? null : _savePaymentDetails,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF10B981),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                elevation: 0,
              ),
              child: _isSaving
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : Text(context.tr('save_payment_details'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInput(TextEditingController controller, String label, bool isDark, {TextInputType? keyboardType}) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: isDark ? Colors.white12 : const Color(0xFFD1D5DB)),
        ),
              focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFF0D9488), width: 1.5),
        ),
      ),
    );
  }

  Widget _buildPayoutHistory(bool isDark) {
    final symbol = _currencySymbol();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? MerchantColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: isDark ? Colors.white10 : const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF8B5CF6).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.history_rounded, color: Color(0xFF8B5CF6), size: 18),
              ),
              const SizedBox(width: 12),
              Text(
                context.tr('payout_history'),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white : const Color(0xFF1F2937),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_payouts.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Column(
                  children: [
                    Icon(Icons.receipt_long_rounded, size: 40, color: isDark ? Colors.white12 : const Color(0xFFD1D5DB)),
                    const SizedBox(height: 8),
                    Text(context.tr('no_payout_history'), style: TextStyle(color: isDark ? Colors.white38 : const Color(0xFF9CA3AF))),
                  ],
                ),
              ),
            )
          else
            ..._payouts.take(5).map((payout) => _buildPayoutItem(payout, isDark, symbol)),
        ],
      ),
    );
  }

  Widget _buildPayoutItem(Map<String, dynamic> payout, bool isDark, String symbol) {
    final status = payout['status'] ?? 'pending';
    final amount = (payout['amount'] ?? payout['amount_kcc'] ?? 0).toDouble();
    final amountUsd = (payout['amount_usd'] ?? amount).toDouble();
    final createdAt = payout['created_at'] ?? '';
    final isNonUsd = _merchantCurrency.toUpperCase() != 'USD';
    
    Color statusColor;
    IconData statusIcon;
    switch (status) {
      case 'completed':
        statusColor = const Color(0xFF10B981);
        statusIcon = Icons.check_circle_rounded;
        break;
      case 'rejected':
        statusColor = const Color(0xFFEF4444);
        statusIcon = Icons.cancel_rounded;
        break;
      default:
        statusColor = const Color(0xFFF59E0B);
        statusIcon = Icons.schedule_rounded;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.04) : const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: isDark ? Colors.white.withValues(alpha: 0.06) : const Color(0xFFF3F4F6)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(statusIcon, color: statusColor, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$symbol${amount.toStringAsFixed(2)}',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: isDark ? Colors.white : const Color(0xFF1F2937),
                  ),
                ),
                if (isNonUsd) ...[
                  const SizedBox(height: 2),
                  Text(
                    '≈ \$${amountUsd.toStringAsFixed(2)} USD',
                    style: TextStyle(fontSize: 11, color: isDark ? Colors.white38 : const Color(0xFF9CA3AF)),
                  ),
                ],
                const SizedBox(height: 2),
                Text(
                  createdAt.split('T').first,
                  style: TextStyle(fontSize: 11, color: isDark ? Colors.white30 : const Color(0xFFD1D5DB)),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              status.toString().toUpperCase(),
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: statusColor),
            ),
          ),
        ],
      ),
    );
  }
}
