import 'package:easy_localization/easy_localization.dart';
import 'package:mentor_her/core/layout/responsive.dart';
import 'package:flutter/material.dart';
import 'package:intl_phone_field/countries.dart';

/// A bottom sheet for selecting a country code
/// Follows KISS principle - simple, focused, no complex navigation
class CountrySelectorBottomSheet extends StatefulWidget {
  const CountrySelectorBottomSheet({
    super.key,
    required this.selectedCountry,
    required this.onCountrySelected,
  });
  final Country selectedCountry;
  final Function(Country) onCountrySelected;

  @override
  State<CountrySelectorBottomSheet> createState() =>
      _CountrySelectorBottomSheetState();
}

class _CountrySelectorBottomSheetState
    extends State<CountrySelectorBottomSheet> {
  late List<Country> _filteredCountries;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _filteredCountries = countries;
    _searchController.addListener(_filterCountries);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _filterCountries() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      if (query.isEmpty) {
        _filteredCountries = countries;
      } else {
        _filteredCountries = countries
            .where(
              (country) =>
                  country.name.toLowerCase().contains(query) ||
                  country.code.toLowerCase().contains(query) ||
                  country.dialCode.contains(query),
            )
            .toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) => Container(
    height:
        MediaQuery.of(context).size.height * context.bottomSheetHeightFactor,
    decoration: const BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    child: Column(
      children: [
        // Header
        Container(
          padding: const EdgeInsets.all(16),
          decoration: const BoxDecoration(
            color: Color(0xFF2CB5EA),
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  tr('auth.country_select'),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
        ),

        // Search bar
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: tr('auth.country_search_hint'),
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            ),
          ),
        ),

        // Country list
        Expanded(
          child: ListView.builder(
            itemCount: _filteredCountries.length,
            itemBuilder: (context, index) {
              final country = _filteredCountries[index];
              final isSelected = country.code == widget.selectedCountry.code;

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
                  ),
                ),
                trailing: Text(
                  '+${country.dialCode}',
                  style: TextStyle(
                    color: isSelected ? const Color(0xFF2CB5EA) : Colors.grey,
                    fontWeight: isSelected
                        ? FontWeight.bold
                        : FontWeight.normal,
                  ),
                ),
                selected: isSelected,
                selectedTileColor: const Color(
                  0xFF2CB5EA,
                ).withValues(alpha: 0.1),
                onTap: () {
                  widget.onCountrySelected(country);
                  Navigator.pop(context);
                },
              );
            },
          ),
        ),
      ],
    ),
  );
}
