import 'package:flutter/material.dart';
import '../../services/admin_api.dart';
import '../../services/localization_service.dart';
import '../../theme/admin_colors.dart';

class AdminApplicationsScreen extends StatefulWidget {
  const AdminApplicationsScreen({super.key});
  @override
  State<AdminApplicationsScreen> createState() => _AdminApplicationsScreenState();
}

class _AdminApplicationsScreenState extends State<AdminApplicationsScreen> {
  List<Map<String, dynamic>> _applications = [];
  Map<String, dynamic>? _stats;
  bool _isLoading = true;
  String _statusFilter = 'pending';

  @override
  void initState() { super.initState(); _loadData(); }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        AdminApi.instance.fetchMerchantApplications(status: _statusFilter),
        AdminApi.instance.getMerchantApplicationStats(),
      ]);
      if (!mounted) return;
      setState(() { 
        _applications = results[0] as List<Map<String, dynamic>>; 
        _stats = results[1] as Map<String, dynamic>; 
        _isLoading = false; 
      });
    } catch (e) { 
      debugPrint('[AdminApplicationsScreen] Error: $e');
      if (!mounted) return;
      setState(() => _isLoading = false); 
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? AdminColors.darkBackground : AdminColors.lightBackground,
      body: Column(children: [
        _buildHeader(isDark),
        if (_stats != null) _buildStats(isDark),
        _buildFilters(isDark),
        Expanded(child: _isLoading 
            ? const Center(child: CircularProgressIndicator()) 
            : _buildList(isDark)),
      ]),
    );
  }

  Widget _buildHeader(bool isDark) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 8, 24, 24), 
    child: Row(children: [
      Icon(Icons.assignment, size: 28, color: AdminColors.primaryBlue),
      const SizedBox(width: 12),
      Text(
        context.tr('merchant_applications'), 
        style: TextStyle(
          fontSize: 24, 
          fontWeight: FontWeight.bold, 
          color: isDark ? Colors.white : AdminColors.lightTextPrimary,
        ),
      ),
      const Spacer(),
      IconButton(
        icon: Icon(Icons.refresh, color: isDark ? Colors.white70 : AdminColors.lightTextSecondary), 
        onPressed: _loadData,
      ),
    ]),
  );

  Widget _buildStats(bool isDark) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 24), 
    child: Row(children: [
      _stat(context.tr('pending'), _stats!['pending'], Colors.orange, isDark),
      const SizedBox(width: 16),
      _stat(context.tr('approved'), _stats!['approved'], Colors.green, isDark),
      const SizedBox(width: 16),
      _stat(context.tr('rejected'), _stats!['rejected'], Colors.red, isDark),
    ]),
  );

  Widget _stat(String label, dynamic value, Color color, bool isDark) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(isDark ? 0.15 : 0.1), 
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${value ?? 0}', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: color)),
        Text(label, style: TextStyle(color: color)),
      ]),
    ),
  );

  Widget _buildFilters(bool isDark) => Padding(
    padding: const EdgeInsets.all(24), 
    child: SegmentedButton<String>(
      segments: [
        ButtonSegment(value: 'pending', label: Text(context.tr('pending'))), 
        ButtonSegment(value: 'approved', label: Text(context.tr('approved'))), 
        ButtonSegment(value: 'rejected', label: Text(context.tr('rejected'))), 
        ButtonSegment(value: 'all', label: Text(context.tr('all'))),
      ],
      selected: {_statusFilter},
      onSelectionChanged: (v) { setState(() => _statusFilter = v.first); _loadData(); },
    ),
  );

  Widget _buildList(bool isDark) => _applications.isEmpty
    ? Center(child: Text(context.tr('no_applications'), style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[600])))
    : ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 24), 
        itemCount: _applications.length, 
        itemBuilder: (_, i) => _card(_applications[i], isDark),
      );

  Widget _card(Map<String, dynamic> app, bool isDark) {
    final status = app['status'] as String? ?? 'pending';
    final color = status == 'approved' ? Colors.green : status == 'rejected' ? Colors.red : Colors.orange;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: isDark ? AdminColors.cardSurface : AdminColors.lightCardSurface,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AdminColors.primaryBlue.withOpacity(0.1), 
          child: const Icon(Icons.store, color: AdminColors.primaryBlue),
        ),
        title: Text(
          app['business_name'] ?? context.tr('unknown'), 
          style: TextStyle(fontWeight: FontWeight.w600, color: isDark ? Colors.white : AdminColors.lightTextPrimary),
        ),
        subtitle: Text(
          '${app['contact_email']}', 
          style: TextStyle(color: isDark ? Colors.white60 : AdminColors.lightTextSecondary),
        ),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4), 
            decoration: BoxDecoration(
              color: color.withOpacity(0.1), 
              borderRadius: BorderRadius.circular(20),
            ), 
            child: Text(
              status.toUpperCase(), 
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color),
            ),
          ),
          const SizedBox(width: 8),
          Icon(Icons.chevron_right, color: isDark ? Colors.white54 : AdminColors.lightTextSecondary),
        ]),
        onTap: () => _showDetail(app),
      ),
    );
  }

  void _showDetail(Map<String, dynamic> app) => showDialog(
    context: context, 
    builder: (_) => _DetailDialog(app: app, onAction: _loadData),
  );
}

class _DetailDialog extends StatefulWidget {
  final Map<String, dynamic> app;
  final VoidCallback onAction;
  const _DetailDialog({required this.app, required this.onAction});
  @override
  State<_DetailDialog> createState() => _DetailDialogState();
}

class _DetailDialogState extends State<_DetailDialog> {
  bool _loading = false;
  final _reasonCtrl = TextEditingController();

  int _getId() {
    final id = widget.app['id'];
    if (id is int) return id;
    if (id is String) return int.parse(id);
    return 0;
  }

  Future<void> _approve() async {
    setState(() => _loading = true);
    try {
      final rawCategories = widget.app['categories'];
      List<String>? categories;
      String? category;

      if (rawCategories is List) {
        final list = rawCategories
            .map((e) => e.toString())
            .where((e) => e.isNotEmpty)
            .toList();
        if (list.isNotEmpty) {
          categories = list;
        }
      }

      if (categories == null) {
        final single = widget.app['category'];
        if (single != null && single.toString().isNotEmpty) {
          category = single.toString();
        }
      }

      await AdminApi.instance.approveMerchantApplication(
        _getId(),
        categories: categories,
        category: category,
      );
      widget.onAction();
      if (mounted) Navigator.pop(context);
    } catch (e) { 
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e'), backgroundColor: Colors.red),
        ); 
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _reject() async {
    if (_reasonCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('provide_rejection_reason')), backgroundColor: Colors.orange),
      );
      return;
    }
    setState(() => _loading = true);
    try {
      await AdminApi.instance.rejectMerchantApplication(_getId(), reason: _reasonCtrl.text);
      widget.onAction();
      if (mounted) Navigator.pop(context);
    } catch (e) { 
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e'), backgroundColor: Colors.red),
        ); 
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    final isPending = app['status'] == 'pending';
    final categoriesText = (() {
      final raw = app['categories'];
      if (raw is List) {
        final items = raw.map((e) => e.toString()).where((e) => e.isNotEmpty).toList();
        if (items.isNotEmpty) return items.join(', ');
      }
      final single = app['category'];
      return single?.toString();
    })();
    return AlertDialog(
      title: Text(app['business_name'] ?? 'Application'),
      content: SizedBox(width: 500, child: SingleChildScrollView(child: Column(
        crossAxisAlignment: CrossAxisAlignment.start, 
        children: [
          _field(context.tr('categories'), categoriesText), 
          _field(context.tr('city'), app['city']), 
          _field(context.tr('contact_name'), app['contact_name']), 
          _field(context.tr('email'), app['contact_email']), 
          _field(context.tr('phone'), app['contact_phone']),
          if (app['brand_description'] != null) 
            _field(context.tr('description'), app['brand_description']),
          if (isPending) ...[
            const SizedBox(height: 16),
            TextField(
              controller: _reasonCtrl, 
              decoration: InputDecoration(
                labelText: context.tr('rejection_reason'), 
                border: const OutlineInputBorder(),
              ), 
              maxLines: 2,
            ),
          ],
        ],
      ))),
      actions: isPending ? [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(context.tr('cancel'))),
        ElevatedButton(
          onPressed: _loading ? null : _reject, 
          style: ElevatedButton.styleFrom(backgroundColor: Colors.red), 
          child: Text(context.tr('reject')),
        ),
        ElevatedButton(onPressed: _loading ? null : _approve, child: Text(context.tr('approve'))),
      ] : [TextButton(onPressed: () => Navigator.pop(context), child: Text(context.tr('close')))],
    );
  }

  Widget _field(String label, dynamic value) => value == null 
      ? const SizedBox.shrink() 
      : Padding(
          padding: const EdgeInsets.only(bottom: 8), 
          child: Row(children: [
            SizedBox(width: 100, child: Text('$label:', style: TextStyle(color: Colors.grey[600]))), 
            Expanded(child: Text('$value')),
          ]),
        );
}
