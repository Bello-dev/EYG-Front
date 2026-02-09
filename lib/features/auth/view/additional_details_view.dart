import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:mentor_her/core/routes/app_routes.dart';

/// Additional Details View
///
/// "A bit more detail" screen.
/// Uses a bottom sheet to collect mentor preference details.
class AdditionalDetailsView extends StatefulWidget {
  const AdditionalDetailsView({super.key});

  @override
  State<AdditionalDetailsView> createState() => _AdditionalDetailsViewState();
}

class _AdditionalDetailsViewState extends State<AdditionalDetailsView> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _needsController = TextEditingController();
  bool? _hasMentor;
  String? _selectedMentor;

  void _showMentorDetailsSheet(bool hasMentor) {
    setState(() {
      _hasMentor = hasMentor;
    });

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
            left: 24,
            right: 24,
            top: 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag Handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 24),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              if (hasMentor) ...[
                Text(
                  tr(
                    'additional_details.mentor_name_hint',
                  ), // "Enter Mentor Name" or "Select Your Mentor"
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                // Mentor Search
                Container(
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: tr('additional_details.mentor_name_hint'),
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: const Icon(Icons.keyboard_arrow_down),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                    ),
                    onChanged: (val) {
                      _selectedMentor = val;
                      debugPrint("Selected Mentor: $_selectedMentor");
                    },
                  ),
                ),
                const SizedBox(height: 16),
                Center(
                  child: Text(
                    "Request a new mentor if yours isn't listed",
                    style: TextStyle(
                      color: const Color(0xFF2CB5EA),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ] else ...[
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.lightBlue.shade50,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.person_search_outlined,
                        color: Color(0xFF2CB5EA),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      tr('additional_details.request_mentor_btn'),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  tr('additional_details.request_mentor_info'),
                  style: const TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 24),

                Text(
                  tr('additional_details.needs_label'),
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.blueGrey,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _needsController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: tr('additional_details.needs_hint'),
                    hintStyle: TextStyle(
                      color: Colors.grey.shade400,
                      fontStyle: FontStyle.italic,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    fillColor: Colors.grey.shade50,
                    contentPadding: const EdgeInsets.all(16),
                  ),
                ),
              ],

              const SizedBox(height: 32),

              // Submit Button inside Sheet
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context); // Close sheet
                    Navigator.pushNamedAndRemoveUntil(
                      context,
                      AppRoutes.home,
                      (route) => false,
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2CB5EA),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(tr('additional_details.submit')),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          // Progress dots (simplified)
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: Row(
              children: [
                _buildDot(false),
                const SizedBox(width: 4),
                _buildDot(false),
                const SizedBox(width: 4),
                _buildDot(true),
              ],
            ),
          ),
        ],
        elevation: 0,
        backgroundColor: Colors.transparent,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Title
              Text(
                tr('additional_details.title'),
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 8),
              // Subtitle
              Text(
                "Help us connect you with your community.",
                style: Theme.of(
                  context,
                ).textTheme.bodyLarge?.copyWith(color: Colors.blueGrey),
              ),

              const SizedBox(height: 32),

              // Email Input
              Text(
                "EMAIL ADDRESS (OPTIONAL)",
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.blueGrey,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  hintText: "example@email.com",
                  prefixIcon: const Icon(Icons.mail_outline),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                  fillColor: Colors.grey.shade50,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 16,
                  ),
                ),
              ),

              const SizedBox(height: 32),

              // Do you have a mentor?
              Text(
                tr('additional_details.mentor_question'),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.blueGrey,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildOptionButton(
                      tr('additional_details.yes'),
                      true,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildOptionButton(
                      tr('additional_details.no'),
                      false,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDot(bool isActive) {
    return Container(
      width: isActive ? 24 : 4,
      height: 4,
      decoration: BoxDecoration(
        color: isActive
            ? const Color(0xFF2CB5EA)
            : Colors.grey.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }

  Widget _buildOptionButton(String label, bool value) {
    bool isSelected = _hasMentor == value;
    return InkWell(
      onTap: () => _showMentorDetailsSheet(value),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF2CB5EA) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? const Color(0xFF2CB5EA) : Colors.grey.shade300,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _needsController.dispose();
    super.dispose();
  }
}
