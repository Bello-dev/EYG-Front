import 'package:flutter/material.dart';
import 'package:mentor_her/core/theme/app_colors.dart';
import 'package:mentor_her/features/mentees/widgets/new_mentee_modal.dart';

class AllMenteesView extends StatefulWidget {
  const AllMenteesView({super.key});

  @override
  State<AllMenteesView> createState() => _AllMenteesViewState();
}

class _AllMenteesViewState extends State<AllMenteesView> {
  String _selectedFilter = 'All Mentees';
  final List<String> _filters = ['All Mentees', 'Active', 'Needs Review'];

  // Mock Data - In a real app, this would come from a provider/repository
  final List<Map<String, dynamic>> _mentees = [
    {
      'id': '1',
      'name': 'Abigaïl Ngono',
      'joinedDate': 'Mentee since Sept 2023',
      'age': '14 Years old',
      'status': 'In-school',
      'school': 'GBHS Yaoundé',
      'avatarColor': const Color(0xFFFFCC80),
      'image': 'assets/images/mentee1.png',
      'isActive': true,
      'needsReview': false,
    },
    {
      'id': '2',
      'name': 'Béatrice Foning',
      'joinedDate': 'Mentee since Aug 2023',
      'age': '15 Years old',
      'status': 'In-school',
      'school': 'Lycee Leclerc',
      'avatarColor': const Color(0xFFFFAB91),
      'image': 'assets/images/mentee2.png',
      'isActive': true,
      'needsReview': true,
    },
     {
      'id': '3',
      'name': 'Claire Mbia',
      'joinedDate': 'Mentee since Oct 2023',
      'age': '13 Years old',
      'status': 'In-school',
      'school': 'Collège Vogt',
      'avatarColor': const Color(0xFFCE93D8), // Purple
      'image': '',
      'isActive': true,
      'needsReview': false,
    },
  ];

  List<Map<String, dynamic>> get _filteredMentees {
    if (_selectedFilter == 'Active') {
      return _mentees.where((m) => m['isActive'] == true && m['needsReview'] == false).toList();
    } else if (_selectedFilter == 'Needs Review') {
       return _mentees.where((m) => m['needsReview'] == true).toList();
    }
    return _mentees;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          'My Mentees',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.black, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
           IconButton(
            icon: const Icon(Icons.filter_list, color: Colors.black),
            onPressed: () {}, // Future filter expansion
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            builder: (context) => const NewMenteeModal(),
          );
        },
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: Column(
        children: [
          // Filter Tabs
          Container(
            height: 40,
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: _filters.map((filter) {
                final isSelected = _selectedFilter == filter;
                return Expanded(
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedFilter = filter;
                      });
                    },
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: isSelected ? AppColors.primary : const Color(0xFFF5F7FA),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      alignment: Alignment.center,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            filter,
                            style: TextStyle(
                              color: isSelected ? Colors.white : Colors.grey[600],
                              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                              fontSize: 12, // Slightly smaller to fit
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (filter == 'Active') ...[
                             const SizedBox(width: 4),
                             Container(
                               width: 6,
                               height: 6,
                               decoration: BoxDecoration(
                                 color: const Color(0xFF4CAF50),
                                 shape: BoxShape.circle,
                                 border: Border.all(color: Colors.white, width: 1),
                               ),
                             ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          
          const SizedBox(height: 8),

          // Mentee List
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _filteredMentees.length,
              itemBuilder: (context, index) {
                final mentee = _filteredMentees[index];
                return _buildListCard(mentee);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildListCard(Map<String, dynamic> mentee) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: mentee['avatarColor'],
             backgroundImage: mentee['image'].toString().isNotEmpty && mentee['image'].toString().startsWith('http')
                ? NetworkImage(mentee['image'])
                : null,
            child: mentee['image'].toString().isEmpty || !mentee['image'].toString().startsWith('http')
                ? Text(mentee['name'][0], style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white))
                : null,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  mentee['name'],
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  mentee['school'],
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
          Container(
             padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
             decoration: BoxDecoration(
               color: const Color(0xFFE8F5E9),
               borderRadius: BorderRadius.circular(12),
             ),
             child: const Text(
               'In-school',
               style: TextStyle(
                 fontSize: 10,
                 fontWeight: FontWeight.bold,
                 color: Color(0xFF2E7D32),
               ),
             ),
           ),
        ],
      ),
    );
  }
}
