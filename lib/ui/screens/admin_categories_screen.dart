import 'package:flutter/material.dart';
import '../../services/admin_api.dart';
import '../../services/localization_service.dart';
import '../../theme/admin_colors.dart';
import '../widgets/admin_forms.dart';

class AdminCategoriesScreen extends StatefulWidget {
  const AdminCategoriesScreen({super.key});

  @override
  State<AdminCategoriesScreen> createState() => _AdminCategoriesScreenState();
}

class _AdminCategoriesScreenState extends State<AdminCategoriesScreen> {
  List<Map<String, dynamic>> _categories = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    setState(() => _isLoading = true);
    try {
      final categories = await AdminApi.instance.fetchCategories();
      if (mounted) {
        setState(() {
          _categories = categories;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AdminColors.darkBackground : AdminColors.lightBackground,
      body: Column(
        children: [
          _buildHeader(isDark),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(child: Text('Error: $_error'))
                    : _buildCategoriesList(isDark),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(bool isDark) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      child: Row(
        children: [
          Icon(Icons.category, size: 28, color: AdminColors.primaryBlue),
          const SizedBox(width: 12),
          Text(
            context.tr('categories'),
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : AdminColors.lightTextPrimary,
            ),
          ),
          const Spacer(),
          ElevatedButton.icon(
            onPressed: () => _showAddCategoryDialog(isDark),
            icon: const Icon(Icons.add),
            label: Text(context.tr('add_category')),
            style: ElevatedButton.styleFrom(
              backgroundColor: AdminColors.primaryBlue,
              foregroundColor: Colors.white,
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            onPressed: _loadCategories,
            icon: const Icon(Icons.refresh),
            tooltip: context.tr('refresh'),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoriesList(bool isDark) {
    if (_categories.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.category_outlined,
              size: 64,
              color: isDark ? Colors.white24 : Colors.black12,
            ),
            const SizedBox(height: 16),
            Text(
              context.tr('no_categories'),
              style: TextStyle(
                color: isDark ? Colors.white54 : AdminColors.lightTextSecondary,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () => _showAddCategoryDialog(isDark),
              icon: const Icon(Icons.add),
              label: Text(context.tr('add_category')),
            ),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        int crossAxisCount = 4;
        if (width < 600) {
          crossAxisCount = 1;
        } else if (width < 900) {
          crossAxisCount = 2;
        } else if (width < 1200) {
          crossAxisCount = 3;
        }

        final cardWidth = (width - 48 - (crossAxisCount - 1) * 16) / crossAxisCount;
        final childAspectRatio = cardWidth / 190;

        return GridView.builder(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: childAspectRatio,
          ),
          itemCount: _categories.length,
          itemBuilder: (context, index) => _buildCategoryCard(_categories[index], isDark),
        );
      },
    );
  }

  Widget _buildCategoryCard(Map<String, dynamic> category, bool isDark) {
    final name = category['name'] as String? ?? 'Category';
    final icon = category['icon'] as String? ?? 'grid';
    final productCount = category['products_count'] as int? ?? 0;
    final isActive = category['is_active'] as bool? ?? true;

    return Card(
      elevation: 2,
      color: isDark ? AdminColors.cardSurface : Colors.white,
      child: InkWell(
        onTap: () => _showEditCategoryDialog(category, isDark),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AdminColors.primaryBlue.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      _getIconFromName(icon),
                      color: AdminColors.primaryBlue,
                      size: 24,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: (isActive ? Colors.green : Colors.grey).withOpacity(0.15),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      isActive ? context.tr('active') : context.tr('suspended'),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: isActive ? Colors.green : Colors.grey,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                name,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white : AdminColors.lightTextPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '$productCount ${context.tr('products').toLowerCase()}',
                style: TextStyle(
                  fontSize: 12,
                  color: isDark ? Colors.white54 : AdminColors.lightTextSecondary,
                ),
              ),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    onPressed: () => _showEditCategoryDialog(category, isDark),
                    tooltip: context.tr('edit'),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, size: 18),
                    onPressed: () => _confirmDelete(category),
                    tooltip: context.tr('delete'),
                    color: Colors.red,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _getIconFromName(String? name) {
    switch (name) {
      case 'phone': return Icons.phone_android;
      case 'shirt': return Icons.checkroom;
      case 'restaurant': return Icons.restaurant;
      case 'briefcase': return Icons.business_center;
      case 'home': return Icons.home;
      case 'sports': return Icons.sports_basketball;
      case 'book': return Icons.book;
      case 'music': return Icons.music_note;
      case 'car': return Icons.directions_car;
      case 'health': return Icons.health_and_safety;
      default: return Icons.grid_view;
    }
  }

  void _showAddCategoryDialog(bool isDark) {
    final nameController = TextEditingController();
    String selectedIcon = 'grid';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AdminDialog(
          title: context.tr('add_category'),
          icon: Icons.category,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AdminDialogInput(
                controller: nameController,
                label: context.tr('category_name'),
                hint: context.tr('enter_category_name'),
              ),
              const SizedBox(height: 16),
              Text(
                '${context.tr('select_icon')}:',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: isDark ? Colors.white70 : AdminColors.lightTextSecondary,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ['grid', 'phone', 'shirt', 'restaurant', 'briefcase', 'home', 'sports', 'book', 'music', 'car', 'health']
                    .map((icon) => AdminIconSelector(
                          icon: _getIconFromName(icon),
                          isSelected: selectedIcon == icon,
                          onTap: () => setDialogState(() => selectedIcon = icon),
                        ))
                    .toList(),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(context.tr('cancel')),
            ),
            const SizedBox(width: 12),
            ElevatedButton(
              onPressed: () async {
                if (nameController.text.isEmpty) return;
                try {
                  await AdminApi.instance.createCategory({
                    'name': nameController.text,
                    'icon': selectedIcon,
                  });
                  if (mounted) {
                    Navigator.pop(context);
                    _loadCategories();
                  }
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AdminColors.primaryBlue,
                foregroundColor: Colors.white,
              ),
              child: Text(context.tr('create')),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditCategoryDialog(Map<String, dynamic> category, bool isDark) {
    final nameController = TextEditingController(text: category['name'] as String?);
    String selectedIcon = category['icon'] as String? ?? 'grid';
    bool isActive = category['is_active'] as bool? ?? true;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AdminDialog(
          title: context.tr('edit'),
          icon: Icons.edit,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AdminDialogInput(
                controller: nameController,
                label: context.tr('category_name'),
                hint: context.tr('enter_category_name'),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Text(
                    '${context.tr('active')}:',
                    style: TextStyle(
                      fontSize: 14,
                      color: isDark ? Colors.white70 : AdminColors.lightTextSecondary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Switch(
                    value: isActive,
                    onChanged: (v) => setDialogState(() => isActive = v),
                    activeColor: AdminColors.primaryBlue,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                '${context.tr('select_icon')}:',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: isDark ? Colors.white70 : AdminColors.lightTextSecondary,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ['grid', 'phone', 'shirt', 'restaurant', 'briefcase', 'home', 'sports', 'book', 'music', 'car', 'health']
                    .map((icon) => AdminIconSelector(
                          icon: _getIconFromName(icon),
                          isSelected: selectedIcon == icon,
                          onTap: () => setDialogState(() => selectedIcon = icon),
                        ))
                    .toList(),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(context.tr('cancel')),
            ),
            const SizedBox(width: 12),
            ElevatedButton(
              onPressed: () async {
                if (nameController.text.isEmpty) return;
                try {
                  await AdminApi.instance.updateCategory(category['id'] as int, {
                    'name': nameController.text,
                    'icon': selectedIcon,
                    'is_active': isActive,
                  });
                  if (mounted) {
                    Navigator.pop(context);
                    _loadCategories();
                  }
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AdminColors.primaryBlue,
                foregroundColor: Colors.white,
              ),
              child: Text(context.tr('update')),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(Map<String, dynamic> category) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('delete_category')),
        content: Text('${context.tr('confirm_delete')} ${category['name']}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.tr('cancel')),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await AdminApi.instance.deleteCategory(category['id'] as int);
                if (mounted) {
                  Navigator.pop(context);
                  _loadCategories();
                }
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: Text(context.tr('delete')),
          ),
        ],
      ),
    );
  }
}
