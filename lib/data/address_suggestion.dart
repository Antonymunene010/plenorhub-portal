import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

class AddressSuggestion {
  final String title;
  final String subtitle;
  final String street;
  final String city;
  final String? state;
  final String? postalCode;
  final String countryCode;

  const AddressSuggestion({
    required this.title,
    required this.subtitle,
    required this.street,
    required this.city,
    this.state,
    this.postalCode,
    required this.countryCode,
  });

  String get fullAddress => subtitle.isNotEmpty ? '$title, $subtitle' : title;
}

class AddressSuggestionService {
  /// Fetches real-time address suggestions using Photon API (OpenStreetMap geocoding API).
  /// Strictly filters by [countryCode] if provided.
  static Future<List<AddressSuggestion>> getSuggestions(
    String query, {
    String? countryCode,
    http.Client? httpClient,
  }) async {
    final cleanQuery = query.trim();
    if (cleanQuery.isEmpty) return [];

    final targetCountry = countryCode?.trim().toUpperCase();
    final client = httpClient ?? http.Client();

    // 1. Primary API: Photon Geocoding API (photon.komoot.io)
    try {
      final countryParam = (targetCountry != null && targetCountry.isNotEmpty)
          ? '&countrycode=${Uri.encodeComponent(targetCountry.toLowerCase())}'
          : '';
      final url = Uri.parse(
        'https://photon.komoot.io/api/?q=${Uri.encodeComponent(cleanQuery)}$countryParam&limit=5',
      );

      final response = await client.get(url).timeout(const Duration(seconds: 4));

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        final List<dynamic> features = data['features'] as List<dynamic>? ?? [];
        final suggestions = <AddressSuggestion>[];

        for (final feature in features) {
          final props = (feature as Map<String, dynamic>)['properties'] as Map<String, dynamic>? ?? {};
          final countryCodeUpper = (props['countrycode']?.toString() ?? props['country_code']?.toString() ?? '').toUpperCase();

          if (targetCountry != null && targetCountry.isNotEmpty && countryCodeUpper.isNotEmpty) {
            if (countryCodeUpper != targetCountry) {
              continue;
            }
          }

          final name = props['name']?.toString() ?? '';
          final houseNumber = props['housenumber']?.toString() ?? props['house_number']?.toString() ?? '';
          final streetName = props['street']?.toString() ?? props['road']?.toString() ?? '';
          final city = props['city']?.toString() ?? props['town']?.toString() ?? props['district']?.toString() ?? props['county']?.toString() ?? '';
          final state = props['state']?.toString() ?? props['region']?.toString() ?? '';
          final postcode = props['postcode']?.toString() ?? props['postal_code']?.toString() ?? '';
          final countryName = props['country']?.toString() ?? '';

          String streetText = '';
          if (houseNumber.isNotEmpty && streetName.isNotEmpty) {
            streetText = '$houseNumber $streetName';
          } else if (streetName.isNotEmpty) {
            streetText = streetName;
          } else if (name.isNotEmpty) {
            streetText = name;
          }

          final titleText = name.isNotEmpty ? name : streetText;
          final subtitleText = [city, state, postcode, countryName].where((s) => s.isNotEmpty).join(', ');

          if (titleText.isNotEmpty) {
            suggestions.add(
              AddressSuggestion(
                title: titleText,
                subtitle: subtitleText,
                street: streetText.isNotEmpty ? streetText : titleText,
                city: city,
                state: state.isNotEmpty ? state : null,
                postalCode: postcode.isNotEmpty ? postcode : null,
                countryCode: countryCodeUpper.isNotEmpty ? countryCodeUpper : (targetCountry ?? 'US'),
              ),
            );
          }
        }

        if (suggestions.isNotEmpty) {
          return suggestions.take(5).toList();
        }
      }
    } catch (_) {}

    // 2. Secondary API Fallback: OpenStreetMap Nominatim API
    try {
      final countryParam = (targetCountry != null && targetCountry.isNotEmpty)
          ? '&countrycodes=${Uri.encodeComponent(targetCountry.toLowerCase())}'
          : '';
      final url = Uri.parse(
        'https://nominatim.openstreetmap.org/search?q=${Uri.encodeComponent(cleanQuery)}$countryParam&format=json&addressdetails=1&limit=5',
      );
      final response = await client.get(url, headers: {
        'User-Agent': 'PlenorhubMerchantApp/1.0',
      }).timeout(const Duration(seconds: 4));

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        final suggestions = <AddressSuggestion>[];

        for (final item in data) {
          final addr = item['address'] as Map<String, dynamic>? ?? {};
          final countryCodeUpper = (addr['country_code']?.toString() ?? '').toUpperCase();

          if (targetCountry != null && targetCountry.isNotEmpty && countryCodeUpper.isNotEmpty) {
            if (countryCodeUpper != targetCountry) {
              continue;
            }
          }

          final houseNumber = addr['house_number']?.toString() ?? '';
          final road = addr['road']?.toString() ?? addr['pedestrian']?.toString() ?? addr['suburb']?.toString() ?? item['display_name']?.toString() ?? '';
          final city = addr['city']?.toString() ?? addr['town']?.toString() ?? addr['village']?.toString() ?? addr['county']?.toString() ?? '';
          final state = addr['state']?.toString() ?? addr['region']?.toString() ?? '';
          final postcode = addr['postcode']?.toString() ?? '';
          final countryName = addr['country']?.toString() ?? '';

          final streetText = houseNumber.isNotEmpty ? '$houseNumber $road' : road;
          final titleText = item['display_name']?.toString().split(',').first ?? streetText;
          final subtitleText = [city, state, postcode, countryName].where((s) => s.isNotEmpty).join(', ');

          suggestions.add(
            AddressSuggestion(
              title: titleText,
              subtitle: subtitleText,
              street: streetText,
              city: city,
              state: state.isNotEmpty ? state : null,
              postalCode: postcode.isNotEmpty ? postcode : null,
              countryCode: countryCodeUpper.isNotEmpty ? countryCodeUpper : (targetCountry ?? 'US'),
            ),
          );
        }

        return suggestions.take(5).toList();
      }
    } catch (_) {}

    return [];
  }
}
