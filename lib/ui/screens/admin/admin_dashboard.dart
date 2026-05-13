import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminDashboard extends StatefulWidget {
  final String role; 
  const AdminDashboard({super.key, required this.role});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int _selectedIndex = 0;
  final _supabase = Supabase.instance.client;

  @override
  Widget build(BuildContext context) {
    final isSystemAdmin = widget.role == 'system_admin';

    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            extended: true,
            selectedIndex: _selectedIndex,
            onDestinationSelected: (int index) => setState(() => _selectedIndex = index),
            leading: Column(
              children: [
                const SizedBox(height: 20),
                const Icon(Icons.school, size: 40, color: Colors.blue),
                const SizedBox(height: 10),
                Text(isSystemAdmin ? 'System Admin' : 'Center Admin', 
                  style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 20),
              ],
            ),
            destinations: [
              const NavigationRailDestination(icon: Icon(Icons.dashboard), label: Text('Overview')),
              if (isSystemAdmin)
                const NavigationRailDestination(icon: Icon(Icons.business), label: Text('ALS Centers')),
              if (!isSystemAdmin) ...[
                const NavigationRailDestination(icon: Icon(Icons.people), label: Text('Teachers')),
                const NavigationRailDestination(icon: Icon(Icons.menu_book), label: Text('Core Subjects')),
              ],
              const NavigationRailDestination(icon: Icon(Icons.settings), label: Text('Settings')),
            ],
            trailing: Expanded(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 20.0),
                  child: IconButton(
                    icon: const Icon(Icons.logout),
                    onPressed: () => _supabase.auth.signOut(),
                  ),
                ),
              ),
            ),
          ),
          const VerticalDivider(thickness: 1, width: 1),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(32),
              child: _buildContent(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    if (_selectedIndex == 1) return _buildManagementView();
    if (_selectedIndex == 2 && widget.role == 'center_admin') return _buildCoreSubjectsView();
    return Center(child: Text('Overview for ${widget.role}'));
  }

  Widget _buildCoreSubjectsView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Core Academic Subjects', style: Theme.of(context).textTheme.headlineMedium),
            ElevatedButton.icon(
              onPressed: _showAddCoreSubjectDialog, 
              icon: const Icon(Icons.add), 
              label: const Text('Add Subject'),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Expanded(
          child: StreamBuilder<List<Map<String, dynamic>>>(
            stream: _supabase.from('core_subjects').stream(primaryKey: ['id']),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
              final items = snapshot.data!;
              if (items.isEmpty) return const Center(child: Text('No core subjects added yet.'));

              return GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3, crossAxisSpacing: 16, mainAxisSpacing: 16, childAspectRatio: 3
                ),
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final item = items[index];
                  return Card(
                    child: ListTile(
                      leading: const Icon(Icons.book, color: Colors.blue),
                      title: Text(item['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
                      trailing: IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () {
                        _supabase.from('core_subjects').delete().eq('id', item['id']);
                      }),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  void _showAddCoreSubjectDialog() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Core Subject'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(labelText: 'Subject Name (e.g. Mathematics)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (controller.text.isEmpty) return;
              final user = _supabase.auth.currentUser;
              final profile = await _supabase.from('profiles').select('als_center_id').eq('id', user!.id).single();
              
              await _supabase.from('core_subjects').insert({
                'name': controller.text.trim(),
                'als_center_id': profile['als_center_id'],
              });
              if (mounted) Navigator.pop(context);
            }, 
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  Widget _buildManagementView() {
    final isSystemAdmin = widget.role == 'system_admin';
    
    // Supabase streams only support ONE .eq() filter. 
    // We filter the rest in the StreamBuilder below.
    final stream = isSystemAdmin 
      ? _supabase.from('als_centers').stream(primaryKey: ['id']).eq('status', 'pending')
      : _supabase.from('profiles').stream(primaryKey: ['id']).eq('role', 'teacher');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(isSystemAdmin ? 'Pending ALS Center Approvals' : 'Pending Teacher Approvals', 
          style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 20),
        Expanded(
          child: StreamBuilder<List<Map<String, dynamic>>>(
            stream: stream,
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
              
              // Filter out already verified teachers in Dart
              var items = snapshot.data!;
              if (!isSystemAdmin) {
                items = items.where((item) => item['is_verified'] == false).toList();
              }

              if (items.isEmpty) return const Center(child: Text('No pending approvals.'));

              return ListView.builder(
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final item = items[index];
                  return Card(
                    child: ListTile(
                      title: Text(isSystemAdmin ? item['name'] : item['full_name']),
                      subtitle: Text(isSystemAdmin ? item['location'] : 'Requesting to join as teacher'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ElevatedButton(
                            onPressed: () => _handleApproval(item, true), 
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                            child: const Text('Approve'),
                          ),
                          const SizedBox(width: 8),
                          TextButton(
                            onPressed: () => _handleApproval(item, false), 
                            style: TextButton.styleFrom(foregroundColor: Colors.red),
                            child: const Text('Reject'),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _handleApproval(Map<String, dynamic> item, bool approved) async {
    final isSystemAdmin = widget.role == 'system_admin';
    final status = approved ? 'approved' : 'rejected';
    final id = item['id'];

    try {
      if (isSystemAdmin) {
        // 1. Update Center Status
        await _supabase.from('als_centers').update({'status': status}).eq('id', id);
        
        // 2. If approved, verify the admin profile
        if (approved && item['admin_id'] != null) {
          await _supabase.from('profiles').update({'is_verified': true}).eq('id', item['admin_id']);
        }
      } else {
        // Teacher approval
        await _supabase.from('profiles').update({'is_verified': approved}).eq('id', id);
      }
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Action: $status')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }
}
