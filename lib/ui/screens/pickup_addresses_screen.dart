import 'dart:async';
import 'package:flutter/material.dart';

import '../../data/address_data.dart';
import '../../data/address_suggestion.dart';
import '../../services/localization_service.dart';
import '../../services/merchant_api.dart';
import '../../theme/merchant_theme.dart';

/// Screen for managing merchant pickup addresses (shipping locations)
class PickupAddressesScreen extends StatefulWidget {
  const PickupAddressesScreen({super.key});

  @override
  State<PickupAddressesScreen> createState() => _PickupAddressesScreenState();
}

class _PickupAddressesScreenState extends State<PickupAddressesScreen> {
  final _api = MerchantApi.instance;

  bool _isLoading = true;
  String? _error;
  List<Map<String, dynamic>> _addresses = [];

  @override
  void initState() {
    super.initState();
    _loadAddresses();
  }

  Future<void> _loadAddresses() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final addresses = await _api.fetchPickupAddresses();
      setState(() {
        _addresses = addresses;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  void _showAddressDialog([Map<String, dynamic>? address]) {
    final isEditing = address != null;
    final nameController = TextEditingController(
      text: address?['name'] as String? ?? '',
    );
    final contactNameController = TextEditingController(
      text: address?['contact_name'] as String? ?? '',
    );
    final phoneController = TextEditingController(
      text: address?['phone'] as String? ?? '',
    );
    final cityController = TextEditingController(
      text: address?['city'] as String? ?? '',
    );
    final street1Controller = TextEditingController(
      text: address?['street_line1'] as String? ?? '',
    );
    final street2Controller = TextEditingController(
      text: address?['street_line2'] as String? ?? '',
    );
    final postalCodeController = TextEditingController(
      text: address?['postal_code'] as String? ?? '',
    );
    bool isDefault = address?['is_default'] as bool? ?? false;
    bool isSaving = false;

    // Address predictive suggestions state
    List<AddressSuggestion> addressSuggestions = [];
    bool showAddressSuggestions = false;
    Timer? addressDebounceTimer;

    // Country and state selection
    CountryData selectedCountry = AddressData.countries.firstWhere(
      (c) => c.code == (address?['country_code'] as String? ?? 'US'),
      orElse: () => AddressData.defaultCountry,
    );
    String? selectedState = address?['state'] as String?;
    if (selectedState == null && selectedCountry.states.isNotEmpty) {
      selectedState = selectedCountry.states.first;
    }
    String? selectedUkLocality;
    if (selectedCountry.code == 'GB' && selectedState != null) {
      final localities = AddressData.getUkLocalities(selectedState);
      final existingCity = address?['city'] as String? ?? '';
      if (existingCity.isNotEmpty && localities.contains(existingCity)) {
        selectedUkLocality = existingCity;
      } else if (existingCity.isNotEmpty && localities.contains('Other')) {
        selectedUkLocality = 'Other';
      } else {
        selectedUkLocality = localities.isNotEmpty ? localities.first : null;
      }
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;

    void onAddressChanged(String query, StateSetter setDialogState) {
      addressDebounceTimer?.cancel();
      if (query.trim().isEmpty) {
        setDialogState(() {
          addressSuggestions = [];
          showAddressSuggestions = false;
        });
        return;
      }

      addressDebounceTimer = Timer(const Duration(milliseconds: 250), () async {
        final suggestions = await AddressSuggestionService.getSuggestions(
          query,
          countryCode: selectedCountry.code,
        );
        setDialogState(() {
          addressSuggestions = suggestions;
          showAddressSuggestions = suggestions.isNotEmpty;
        });
      });
    }

    void applyAddressSuggestion(
      AddressSuggestion suggestion,
      StateSetter setDialogState,
    ) {
      street1Controller.text = suggestion.street;
      if (suggestion.city.isNotEmpty) {
        cityController.text = suggestion.city;
        if (selectedCountry.code == 'GB') {
          final localities = AddressData.getUkLocalities(selectedState ?? '');
          if (localities.contains(suggestion.city)) {
            selectedUkLocality = suggestion.city;
          } else {
            selectedUkLocality = 'Other';
          }
        }
      }
      if (suggestion.postalCode != null && suggestion.postalCode!.isNotEmpty) {
        postalCodeController.text = suggestion.postalCode!;
      }

      if (suggestion.state != null && suggestion.state!.isNotEmpty) {
        if (selectedCountry.states.contains(suggestion.state)) {
          selectedState = suggestion.state;
        } else {
          try {
            selectedState = selectedCountry.states.firstWhere(
              (s) =>
                  s.toLowerCase().contains(suggestion.state!.toLowerCase()) ||
                  suggestion.state!.toLowerCase().contains(s.toLowerCase()),
            );
          } catch (_) {}
        }
      }

      setDialogState(() {
        showAddressSuggestions = false;
        addressSuggestions = [];
      });
    }

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          final config = selectedCountry.formConfig;

          return AlertDialog(
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 24,
              vertical: 24,
            ),
            contentPadding: const EdgeInsets.fromLTRB(24, 18, 24, 8),
            actionsPadding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
            title: Text(
              isEditing ? 'Edit Pickup Address' : 'Add Pickup Address',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.white : MerchantColors.lightTextPrimary,
              ),
            ),
            content: Container(
              width: MediaQuery.of(context).size.width * 0.95,
              constraints: const BoxConstraints(maxWidth: 500),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Location name
                    TextField(
                      controller: nameController,
                      decoration: InputDecoration(
                        labelText: 'Location Name *',
                        hintText: 'e.g., Main Warehouse',
                        prefixIcon: Icon(Icons.warehouse_outlined, size: 20),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Contact name
                    TextField(
                      controller: contactNameController,
                      decoration: InputDecoration(
                        labelText: 'Contact Name *',
                        hintText: 'Person to contact at this location',
                        prefixIcon: Icon(Icons.person_outline, size: 20),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Phone with country code
                    TextField(
                      controller: phoneController,
                      decoration: InputDecoration(
                        labelText: 'Phone Number *',
                        counterText: '',
                        counter: const SizedBox.shrink(),
                        prefixIcon: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          margin: const EdgeInsets.only(right: 12),
                          decoration: BoxDecoration(
                            border: Border(
                              right: BorderSide(
                                color: isDark
                                    ? Colors.white24
                                    : Colors.grey.shade400,
                              ),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                '${selectedCountry.flag} ${selectedCountry.phoneCode}',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: isDark
                                      ? Colors.white
                                      : Colors.black87,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      textAlignVertical: TextAlignVertical.center,
                      keyboardType: TextInputType.phone,
                      maxLength: selectedCountry.phoneMaxLength,
                    ),
                    const SizedBox(height: 16),

                    // Address section header
                    Text(
                      'Address',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                        color: isDark
                            ? Colors.white
                            : MerchantColors.lightTextPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Country selector
                    InkWell(
                      onTap: () => _showCountryPicker(
                        dialogContext,
                        selectedCountry,
                        (country) {
                          setDialogState(() {
                            selectedCountry = country;
                            selectedState = country.states.isNotEmpty
                                ? country.states.first
                                : null;
                            selectedUkLocality = null;
                            cityController.clear();
                            if (country.code == 'GB' && selectedState != null) {
                              final localities =
                                  AddressData.getUkLocalities(selectedState!);
                              selectedUkLocality = localities.isNotEmpty
                                  ? localities.first
                                  : null;
                            }
                          });
                        },
                      ),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: isDark
                                ? Colors.white24
                                : Colors.grey.shade400,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.public,
                              size: 20,
                              color: MerchantColors.primaryTeal,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                '${selectedCountry.flag}  ${selectedCountry.name}',
                                style: TextStyle(
                                  fontSize: 15,
                                  color: isDark ? Colors.white : Colors.black87,
                                ),
                              ),
                            ),
                            Icon(
                              Icons.arrow_drop_down,
                              color: isDark ? Colors.white60 : Colors.grey,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // State/Province dropdown (if applicable)
                    if (config.showState && selectedCountry.states.isNotEmpty) ...[
                      InkWell(
                        onTap: () => _showStatePicker(
                          dialogContext,
                          selectedCountry,
                          selectedState,
                          (state) {
                            setDialogState(() {
                              selectedState = state;
                              if (selectedCountry.code == 'GB') {
                                final localities =
                                    AddressData.getUkLocalities(state);
                                selectedUkLocality = localities.isNotEmpty
                                    ? localities.first
                                    : null;
                                cityController.clear();
                              }
                            });
                          },
                        ),
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: isDark
                                  ? Colors.white24
                                  : Colors.grey.shade400,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.map_outlined,
                                size: 20,
                                color: MerchantColors.primaryTeal,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  selectedState ??
                                      'Select ${config.stateLabel}',
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: selectedState != null
                                        ? (isDark
                                              ? Colors.white
                                              : Colors.black87)
                                        : (isDark
                                              ? Colors.white38
                                              : Colors.grey),
                                  ),
                                ),
                              ),
                              Icon(
                                Icons.arrow_drop_down,
                                color: isDark ? Colors.white60 : Colors.grey,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],

                    // City / UK locality
                    if (selectedCountry.code == 'GB') ...[
                      InkWell(
                        onTap: selectedState == null
                            ? null
                            : () {
                                final localities =
                                    AddressData.getUkLocalities(selectedState!);
                                if (localities.isEmpty) return;
                                showDialog(
                                  context: dialogContext,
                                  builder: (ctx) => SimpleDialog(
                                    title: Text('Select ${config.cityLabel}'),
                                    children: localities
                                        .map(
                                          (loc) => SimpleDialogOption(
                                            onPressed: () {
                                              setDialogState(() {
                                                selectedUkLocality = loc;
                                                if (loc != 'Other') {
                                                  cityController.clear();
                                                }
                                              });
                                              Navigator.pop(ctx);
                                            },
                                            child: Text(loc),
                                          ),
                                        )
                                        .toList(),
                                  ),
                                );
                              },
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: isDark
                                  ? Colors.white24
                                  : Colors.grey.shade400,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.location_city,
                                size: 20,
                                color: MerchantColors.primaryTeal,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  selectedUkLocality ??
                                      'Select ${config.cityLabel}',
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: selectedUkLocality != null
                                        ? (isDark
                                              ? Colors.white
                                              : Colors.black87)
                                        : (isDark
                                              ? Colors.white38
                                              : Colors.grey),
                                  ),
                                ),
                              ),
                              Icon(
                                Icons.arrow_drop_down,
                                color: isDark ? Colors.white60 : Colors.grey,
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (selectedUkLocality == 'Other') ...[
                        const SizedBox(height: 12),
                        TextField(
                          controller: cityController,
                          decoration: InputDecoration(
                            labelText: 'City / Town *',
                            prefixIcon: Icon(Icons.location_city, size: 20),
                          ),
                        ),
                      ],
                    ] else
                      TextField(
                        controller: cityController,
                        decoration: InputDecoration(
                          labelText: '${config.cityLabel} *',
                          prefixIcon: Icon(Icons.location_city, size: 20),
                        ),
                      ),
                    const SizedBox(height: 12),

                    // Street address with predictive suggestions
                    TextField(
                      controller: street1Controller,
                      onChanged: (val) => onAddressChanged(val, setDialogState),
                      decoration: InputDecoration(
                        labelText: '${config.addressLabel} *',
                        prefixIcon: const Icon(Icons.home_outlined, size: 20),
                      ),
                    ),
                    if (showAddressSuggestions &&
                        addressSuggestions.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Container(
                        decoration: BoxDecoration(
                          color: isDark ? MerchantColors.darkCard : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isDark ? Colors.white24 : Colors.grey.shade300,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(
                                alpha: isDark ? 0.3 : 0.1,
                              ),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: List.generate(
                              addressSuggestions.length,
                              (index) {
                                final suggestion = addressSuggestions[index];
                                final isLast =
                                    index == addressSuggestions.length - 1;

                                return Container(
                                  decoration: BoxDecoration(
                                    border: isLast
                                        ? null
                                        : Border(
                                            bottom: BorderSide(
                                              color: isDark
                                                  ? Colors.white10
                                                  : Colors.grey.shade200,
                                            ),
                                          ),
                                  ),
                                  child: InkWell(
                                    onTap: () => applyAddressSuggestion(
                                      suggestion,
                                      setDialogState,
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 10,
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.location_on_outlined,
                                            size: 18,
                                            color: MerchantColors.primaryTeal,
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  suggestion.title,
                                                  style: TextStyle(
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w600,
                                                    color: isDark
                                                        ? Colors.white
                                                        : Colors.black87,
                                                  ),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                                if (suggestion.subtitle
                                                    .isNotEmpty) ...[
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    suggestion.subtitle,
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      color: isDark
                                                          ? Colors.white60
                                                          : Colors.grey
                                                              .shade600,
                                                    ),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),

                    // Street address line 2
                    TextField(
                      controller: street2Controller,
                      decoration: InputDecoration(
                        labelText: 'Apt, Suite, Unit (optional)',
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Postal code
                    TextField(
                      controller: postalCodeController,
                      decoration: InputDecoration(
                        labelText:
                            '${config.postalLabel}${config.postalRequired ? " *" : ""}',
                        hintText: config.postalHint,
                        prefixIcon: Icon(
                          Icons.markunread_mailbox_outlined,
                          size: 20,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Default toggle
                    Row(
                      children: [
                        Switch(
                          value: isDefault,
                          onChanged: (v) => setDialogState(() => isDefault = v),
                          activeColor: MerchantColors.primaryTeal,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Set as default pickup address',
                          style: TextStyle(
                            color: isDark
                                ? Colors.white70
                                : MerchantColors.lightTextSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              OutlinedButton(
                onPressed: isSaving ? null : () => Navigator.pop(dialogContext),
                style: MerchantButtonStyle.secondary(
                  minimumSize: const Size(120, 44),
                  borderColor: isDark ? Colors.white30 : Colors.grey.shade400,
                  foregroundColor: isDark ? Colors.white70 : MerchantColors.lightTextPrimary,
                ),
                child: Text(context.tr('cancel')),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: isSaving
                    ? null
                    : () async {
                        final resolvedCity = selectedCountry.code == 'GB'
                            ? (selectedUkLocality == 'Other' ||
                                    selectedUkLocality == null
                                ? cityController.text.trim()
                                : selectedUkLocality!)
                            : cityController.text.trim();
                        final cityMissing = selectedCountry.code == 'GB'
                            ? (selectedUkLocality == null ||
                                (selectedUkLocality == 'Other' &&
                                    cityController.text.trim().isEmpty))
                            : cityController.text.isEmpty;

                        // Validation
                        if (nameController.text.isEmpty ||
                            contactNameController.text.isEmpty ||
                            phoneController.text.isEmpty ||
                            (selectedCountry.states.isNotEmpty &&
                                selectedState == null) ||
                            cityMissing ||
                            street1Controller.text.isEmpty ||
                            (selectedCountry.formConfig.postalRequired &&
                                postalCodeController.text.isEmpty)) {
                          ScaffoldMessenger.of(dialogContext).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Please fill in all required fields',
                              ),
                              backgroundColor: MerchantColors.error,
                            ),
                          );
                          return;
                        }

                        setDialogState(() => isSaving = true);

                        final data = {
                          'name': nameController.text,
                          'contact_name': contactNameController.text,
                          'phone':
                              '${selectedCountry.phoneCode} ${phoneController.text}',
                          'country_code': selectedCountry.code,
                          'state': selectedState ?? '',
                          'city': resolvedCity,
                          'street_line1': street1Controller.text,
                          'street_line2': street2Controller.text.isEmpty
                              ? null
                              : street2Controller.text,
                          'postal_code': postalCodeController.text,
                          'is_default': isDefault,
                        };

                        try {
                          if (isEditing) {
                            await _api.updatePickupAddress(
                              address['id'].toString(),
                              data,
                            );
                            if (isDefault) {
                              await _api.setDefaultPickupAddress(
                                address['id'].toString(),
                              );
                            }
                          } else {
                            await _api.createPickupAddress(data);
                          }

                          if (dialogContext.mounted) {
                            Navigator.pop(dialogContext);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  isEditing
                                      ? 'Address updated'
                                      : 'Address created',
                                ),
                                backgroundColor: MerchantColors.success,
                              ),
                            );
                          }
                          _loadAddresses();
                        } catch (e) {
                          setDialogState(() => isSaving = false);
                          if (dialogContext.mounted) {
                            ScaffoldMessenger.of(dialogContext).showSnackBar(
                              SnackBar(
                                content: Text('Error: ${e.toString()}'),
                                backgroundColor: MerchantColors.error,
                              ),
                            );
                          }
                        }
                      },
                style: MerchantButtonStyle.primary(
                  minimumSize: const Size(120, 44),
                  backgroundColor: MerchantColors.primaryTeal,
                  foregroundColor: Colors.white,
                ),
                child: isSaving
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(isEditing ? 'Save' : 'Add Address'),
              ),
            ],
          ); // Close AlertDialog
        }, // Close StatefulBuilder builder
      ), // Close StatefulBuilder
    ); // Close showDialog
  }

  Future<void> _deleteAddress(Map<String, dynamic> address) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete Address'),
        content: Text('Are you sure you want to delete "${address['name']}"?'),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(ctx, false),
            style: MerchantButtonStyle.secondary(
              minimumSize: const Size(110, 44),
              borderColor: isDark ? Colors.white30 : Colors.grey.shade400,
              foregroundColor: isDark ? Colors.white70 : MerchantColors.lightTextPrimary,
            ),
            child: Text('Cancel'),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: MerchantButtonStyle.danger(
              minimumSize: const Size(110, 44),
            ),
            child: Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _api.deletePickupAddress(address['id'].toString());
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Address deleted'),
            backgroundColor: MerchantColors.success,
          ),
        );
        _loadAddresses();
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: MerchantColors.error,
          ),
        );
      }
    }
  }

  Future<void> _setDefault(Map<String, dynamic> address) async {
    try {
      await _api.setDefaultPickupAddress(address['id'].toString());
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Default address updated'),
          backgroundColor: MerchantColors.success,
        ),
      );
      _loadAddresses();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: MerchantColors.error,
        ),
      );
    }
  }

  void _showCountryPicker(
    BuildContext dialogContext,
    CountryData current,
    Function(CountryData) onSelect,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: dialogContext,
      isScrollControlled: true,
      backgroundColor: isDark ? MerchantColors.darkCard : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.9,
        expand: false,
        builder: (_, scrollController) => Column(
          children: [
            const SizedBox(height: 8),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: isDark ? Colors.white24 : Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Select Country',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark
                      ? Colors.white
                      : MerchantColors.lightTextPrimary,
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                controller: scrollController,
                itemCount: AddressData.countries.length,
                itemBuilder: (_, i) {
                  final country = AddressData.countries[i];
                  final isSelected = country.code == current.code;
                  return ListTile(
                    leading: Text(
                      country.flag,
                      style: const TextStyle(fontSize: 24),
                    ),
                    title: Text(
                      country.name,
                      style: TextStyle(
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: isSelected
                            ? MerchantColors.primaryTeal
                            : (isDark ? Colors.white : Colors.black87),
                      ),
                    ),
                    trailing: isSelected
                        ? Icon(Icons.check, color: MerchantColors.primaryTeal)
                        : null,
                    onTap: () {
                      Navigator.pop(ctx);
                      onSelect(country);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showStatePicker(
    BuildContext dialogContext,
    CountryData country,
    String? current,
    Function(String) onSelect,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final config = country.formConfig;

    showModalBottomSheet(
      context: dialogContext,
      isScrollControlled: true,
      backgroundColor: isDark ? MerchantColors.darkCard : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        expand: false,
        builder: (_, scrollController) => Column(
          children: [
            const SizedBox(height: 8),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: isDark ? Colors.white24 : Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Select ${config.stateLabel}',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark
                      ? Colors.white
                      : MerchantColors.lightTextPrimary,
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                controller: scrollController,
                itemCount: country.states.length,
                itemBuilder: (_, i) {
                  final state = country.states[i];
                  final isSelected = state == current;
                  return ListTile(
                    title: Text(
                      state,
                      style: TextStyle(
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: isSelected
                            ? MerchantColors.primaryTeal
                            : (isDark ? Colors.white : Colors.black87),
                      ),
                    ),
                    trailing: isSelected
                        ? Icon(Icons.check, color: MerchantColors.primaryTeal)
                        : null,
                    onTap: () {
                      Navigator.pop(ctx);
                      onSelect(state);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text('Pickup Addresses'),
        backgroundColor: isDark ? MerchantColors.darkCard : Colors.white,
        foregroundColor: isDark
            ? Colors.white
            : MerchantColors.lightTextPrimary,
        elevation: 0,
        actions: [
          TextButton.icon(
            onPressed: () => _showAddressDialog(),
            icon: Icon(Icons.add, color: MerchantColors.primaryTeal),
            label: Text(
              'Add Address',
              style: TextStyle(color: MerchantColors.primaryTeal),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _buildBody(isDark),
    );
  }

  Widget _buildBody(bool isDark) {
    if (_isLoading) {
      return Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 48, color: MerchantColors.error),
            const SizedBox(height: 16),
            Text('Error: $_error'),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: _loadAddresses, child: Text('Retry')),
          ],
        ),
      );
    }

    if (_addresses.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.location_off,
              size: 64,
              color: isDark ? Colors.white38 : Colors.grey,
            ),
            const SizedBox(height: 16),
            Text(
              'No pickup addresses yet',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: isDark
                    ? Colors.white70
                    : MerchantColors.lightTextSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Add your first pickup address for shipping',
              style: TextStyle(color: isDark ? Colors.white38 : Colors.grey),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => _showAddressDialog(),
              icon: Icon(Icons.add_location_alt),
              label: Text('Add Pickup Address'),
              style: ElevatedButton.styleFrom(
                backgroundColor: MerchantColors.primaryTeal,
                padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadAddresses,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _addresses.length,
        itemBuilder: (context, index) {
          final address = _addresses[index];
          final isDefault = address['is_default'] == true;

          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            color: isDark ? MerchantColors.darkCard : Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: isDefault
                  ? BorderSide(color: MerchantColors.primaryTeal, width: 2)
                  : BorderSide.none,
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.location_on,
                        color: isDefault
                            ? MerchantColors.primaryTeal
                            : (isDark ? Colors.white60 : Colors.grey),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          address['name'] ?? 'Unnamed',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? Colors.white
                                : MerchantColors.lightTextPrimary,
                          ),
                        ),
                      ),
                      if (isDefault)
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: MerchantColors.primaryTeal.withValues(
                              alpha: 0.2,
                            ),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            'DEFAULT',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: MerchantColors.primaryTeal,
                            ),
                          ),
                        ),
                      PopupMenuButton<String>(
                        icon: Icon(
                          Icons.more_vert,
                          color: isDark ? Colors.white60 : Colors.grey,
                        ),
                        onSelected: (value) {
                          switch (value) {
                            case 'edit':
                              _showAddressDialog(address);
                              break;
                            case 'default':
                              _setDefault(address);
                              break;
                            case 'delete':
                              _deleteAddress(address);
                              break;
                          }
                        },
                        itemBuilder: (ctx) => [
                          PopupMenuItem(value: 'edit', child: Text('Edit')),
                          if (!isDefault)
                            PopupMenuItem(
                              value: 'default',
                              child: Text('Set as Default'),
                            ),
                          PopupMenuItem(
                            value: 'delete',
                            child: Text(
                              'Delete',
                              style: TextStyle(color: MerchantColors.error),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '${address['contact_name']}',
                    style: TextStyle(
                      color: isDark
                          ? Colors.white70
                          : MerchantColors.lightTextSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${address['street_line1']}${address['street_line2'] != null ? ', ${address['street_line2']}' : ''}',
                    style: TextStyle(
                      color: isDark ? Colors.white60 : Colors.grey,
                    ),
                  ),
                  Text(
                    '${address['city']}, ${address['state']} ${address['postal_code']}',
                    style: TextStyle(
                      color: isDark ? Colors.white60 : Colors.grey,
                    ),
                  ),
                  Text(
                    '${address['country_code']}',
                    style: TextStyle(
                      color: isDark ? Colors.white60 : Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.phone,
                        size: 14,
                        color: isDark ? Colors.white38 : Colors.grey,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        address['phone'] ?? '',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? Colors.white38 : Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
