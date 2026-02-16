import 'package:flutter/material.dart';
import 'package:mentor_her/core/theme/app_colors.dart';

class NewMenteeModal extends StatefulWidget {
  const NewMenteeModal({super.key});

  @override
  State<NewMenteeModal> createState() => _NewMenteeModalState();
}

class _NewMenteeModalState extends State<NewMenteeModal> {
  int _selectedAge = 13;
  bool _isEnrolled = false;
  String _selectedRegion = 'Select Region';

  final List<String> _regions = [
    'Adamaoua',
    'Centre',
    'East',
    'Far North',
    'Littoral',
    'North',
    'North West',
    'South',
    'South West',
    'West',
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'New Mentee Profile',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: Icon(Icons.close, color: Colors.grey[400]),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Full Name
          const Text('Full Name', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFF9FAFB),
              borderRadius: BorderRadius.circular(8),
            ),
            child: TextField(
              decoration: InputDecoration(
                icon: Icon(Icons.person_outline, color: Colors.grey[400], size: 20),
                hintText: 'e.g. Zuri Adebayo',
                hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Age
          const Text('Age', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [10, 11, 12, 13, 14, 15].map((age) {
                final isSelected = _selectedAge == age;
                return Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedAge = age),
                    child: Container(
                      width: 50,
                      height: 50,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isSelected ? AppColors.primary : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected ? AppColors.primary : Colors.grey.shade200,
                        ),
                        boxShadow: isSelected ? [
                          BoxShadow(
                            color: AppColors.primary.withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ] : [],
                      ),
                      child: Text(
                        age.toString(),
                        style: TextStyle(
                          color: isSelected ? Colors.white : Colors.black,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 24),

          // Region
          const Text('Region', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: const Color(0xFFF9FAFB),
              borderRadius: BorderRadius.circular(8),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _selectedRegion == 'Select Region' ? null : _selectedRegion,
                hint: Row(
                  children: [
                    Icon(Icons.public, color: Colors.grey[400], size: 20),
                    const SizedBox(width: 12),
                    const Text('Select Region...', style: TextStyle(color: Colors.black87, fontSize: 14)),
                  ],
                ),
                icon: Icon(Icons.keyboard_arrow_down, color: Colors.grey[400]),
                isExpanded: true,
                items: _regions.map((String region) {
                  return DropdownMenuItem<String>(
                    value: region,
                    child: Row(
                      children: [
                         // Only show icon if needed, or just text. The hint has icon.
                         if (_selectedRegion == region) ...[
                             Icon(Icons.public, color: AppColors.primary, size: 20),
                             const SizedBox(width: 12),
                         ] else if (_selectedRegion == 'Select Region') ...[
                           // When selecting from list, maybe just text?
                           // Let's keep it clean.
                         ],
                        Text(region, style: const TextStyle(fontSize: 14)),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (String? newValue) {
                  if (newValue != null) {
                    setState(() {
                      _selectedRegion = newValue;
                    });
                  }
                },
                selectedItemBuilder: (BuildContext context) {
                  return _regions.map<Widget>((String region) {
                    return Row(
                      children: [
                        Icon(Icons.public, color: Colors.grey[400], size: 20),
                        const SizedBox(width: 12),
                        Text(region, style: const TextStyle(color: Colors.black87, fontSize: 14)),
                      ],
                    );
                  }).toList();
                },
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Enrolled Toggle
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   const Text(
                    'Currently Enrolled?',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Student is attending school',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[500],
                    ),
                  ),
                ],
              ),
              Switch(
                value: _isEnrolled,
                onChanged: (value) => setState(() => _isEnrolled = value),
                activeColor: AppColors.primary,
                inactiveThumbColor: Colors.white,
                inactiveTrackColor: Colors.grey[300],
              ),
            ],
          ),

          const SizedBox(height: 32),

          // Create Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {},
              icon: const Icon(Icons.save_outlined, size: 20),
              label: const Text('Create Profile'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                textStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
