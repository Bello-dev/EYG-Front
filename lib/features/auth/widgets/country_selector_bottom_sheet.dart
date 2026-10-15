import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:intl_phone_field/countries.dart';
import 'package:omundu/core/theme/app_colors.dart';
import '../../../core/neo/neo_shapes.dart';

/// A bottom sheet for selecting a country code
/// Follows KISS principle - simple, focused, no complex navigation
class CountrySelectorBottomSheet extends StatefulWidget {
  const CountrySelectorBottomSheet({
    super.key,
    required this.selectedCountry,
    required this.onCountrySelected,
    this.showDialCode = true,
  });
  final Country? selectedCountry;
  final Function(Country) onCountrySelected;
  final bool showDialCode;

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
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: MediaQuery.sizeOf(context).height,
    child: Column(
      children: [
        // Header
        Container(
          width: double.infinity,
          padding: EdgeInsets.fromLTRB(
            16,
            14 + MediaQuery.paddingOf(context).top,
            8,
            14,
          ),
          color: AppColors.primary,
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
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: tr('auth.country_search_hint'),
              prefixIcon: const Icon(Icons.search),
              border: NeoInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            ),
          ),
        ),

        // Country list
        Expanded(
          child: ListView.builder(
            padding: EdgeInsets.only(
              bottom: 16 + MediaQuery.paddingOf(context).bottom,
            ),
            itemCount: _filteredCountries.length,
            itemBuilder: (context, index) {
              final country = _filteredCountries[index];
              final isSelected = country.code == widget.selectedCountry?.code;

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
                trailing: widget.showDialCode
                    ? Text(
                        '+${country.dialCode}',
                        style: TextStyle(
                          color: isSelected
                              ? AppColors.primary
                              : Colors.grey,
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      )
                    : isSelected
                    ? const Icon(Icons.check_circle, color: AppColors.primary)
                    : null,
                selected: isSelected,
                selectedTileColor: AppColors.primary.withValues(alpha: 0.1),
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
