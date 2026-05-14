import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CenterAdminDashboard extends StatefulWidget {
  const CenterAdminDashboard({super.key});

  @override
  State<CenterAdminDashboard> createState() => _CenterAdminDashboardState();
}

class _CenterAdminDashboardState extends State<CenterAdminDashboard> {
  int _selectedIndex = 0;
  final _supabase = Supabase.instance.client;
  Map<String, dynamic>? _centerData;

  @override
  void initState() {
    super.initState();
    _loadCenterData();
  }

  Future<void> _loadCenterData() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return;
      
      // Try to get center linked via profile
      var response = await _supabase.from('profiles').select('als_center_id, als_centers(*)').eq('id', user.id).single();
      
      if (response['als_centers'] != null) {
        setState(() => _centerData = response['als_centers']);
      } else {
        // Fallback: Find center by admin_id
        final centerResponse = await _supabase.from('als_centers').select('*').eq('admin_id', user.id).single();
        setState(() => _centerData = centerResponse);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error loading center info: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_centerData == null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              const Text("Loading ALS Center data..."),
              TextButton(onPressed: () => _supabase.auth.signOut(), child: const Text("Cancel")),
            ],
          ),
        ),
      );
    }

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
                Text(_centerData!['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
                const Text('Center Admin', style: TextStyle(fontSize: 12, color: Colors.grey)),
                const SizedBox(height: 20),
              ],
            ),
            destinations: const [
              NavigationRailDestination(icon: Icon(Icons.dashboard), label: Text('Overview')),
              NavigationRailDestination(icon: Icon(Icons.people), label: Text('Teachers')),
              NavigationRailDestination(icon: Icon(Icons.school), label: Text('Students')),
              NavigationRailDestination(icon: Icon(Icons.menu_book), label: Text('Core Subjects')),
              NavigationRailDestination(icon: Icon(Icons.settings), label: Text('Settings')),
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
              child: IndexedStack(
                index: _selectedIndex,
                children: [
                  _buildOverview(),
                  _buildUserManagement('teacher'),
                  _buildUserManagement('student'),
                  _buildCoreSubjectsView(),
                  _buildSettings(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettings() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Center Settings', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 30),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Center Information', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 20),
                ListTile(
                  leading: const Icon(Icons.business),
                  title: const Text('Center Name'),
                  subtitle: Text(_centerData!['name']),
                ),
                ListTile(
                  leading: const Icon(Icons.location_on),
                  title: const Text('Location'),
                  subtitle: Text(_centerData!['location']),
                ),
                ListTile(
                  leading: const Icon(Icons.info),
                  title: const Text('Status'),
                  subtitle: Text(_centerData!['status'].toString().toUpperCase()),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOverview() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Center Overview: ${_centerData!['name']}', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 30),
        Row(
          children: [
            _buildStatCard('Teachers', 'profiles', Icons.people, Colors.green, filter: {'role': 'teacher'}),
            _buildStatCard('Students', 'profiles', Icons.school, Colors.orange, filter: {'role': 'student'}),
            _buildStatCard('Subjects', 'core_subjects', Icons.book, Colors.blue),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard(String title, String table, IconData icon, Color color, {Map<String, String>? filter}) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            children: [
              Icon(icon, size: 40, color: color),
              const SizedBox(height: 10),
              Text(title, style: const TextStyle(fontSize: 16, color: Colors.grey)),
              const SizedBox(height: 5),
              FutureBuilder<int>(
                future: _getCount(table, filter),
                builder: (context, snapshot) {
                  return Text(
                    snapshot.hasData ? snapshot.data.toString() : '...',
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<int> _getCount(String table, Map<String, String>? filter) async {
    try {
      var query = _supabase.from(table).select('*').eq('als_center_id', _centerData!['id']);
      if (filter != null) {
        filter.forEach((key, value) => query = query.eq(key, value));
      }
      final response = await query;
      return (response as List).length;
    } catch (e) {
      return 0;
    }
  }

  Widget _buildUserManagement(String role) {
    final title = role == 'teacher' ? 'Teacher Management' : 'Student Management';
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 20),
        Expanded(
          child: StreamBuilder<List<Map<String, dynamic>>>(
            stream: _supabase.from('profiles').stream(primaryKey: ['id']),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
              
              final users = snapshot.data!.where((p) => 
                p['als_center_id'] == _centerData!['id'] && p['role'] == role
              ).toList();

              if (users.isEmpty) return Center(child: Text('No ${role}s found in this center.'));

              return ListView.builder(
                itemCount: users.length,
                itemBuilder: (context, index) {
                  final user = users[index];
                  final isVerified = user['is_verified'] ?? false;
                  final isActive = user['is_active'] ?? true;

                  return Card(
                    color: isActive ? null : Colors.grey.shade100,
                    child: ListTile(
                      leading: CircleAvatar(child: Text(user['full_name'][0])),
                      title: Text(user['full_name'], style: TextStyle(
                        decoration: isActive ? null : TextDecoration.lineThrough,
                      )),
                      subtitle: Text(user['email']),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (!isVerified)
                            const Tooltip(message: 'Pending Approval', child: Icon(Icons.hourglass_empty, color: Colors.orange)),
                          const SizedBox(width: 8),
                          PopupMenuButton<String>(
                            onSelected: (action) => _handleUserAction(user, action),
                            itemBuilder: (context) => [
                              if (!isVerified)
                                const PopupMenuItem(value: 'approve', child: Text('Approve Account')),
                              PopupMenuItem(
                                value: 'toggle_active', 
                                child: Text(isActive ? 'Deactivate' : 'Activate')
                              ),
                              const PopupMenuItem(value: 'remove', child: Text('Remove from Center', style: TextStyle(color: Colors.red))),
                            ],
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

  Future<void> _handleUserAction(Map<String, dynamic> user, String action) async {
    try {
      if (action == 'approve') {
        await _supabase.from('profiles').update({'is_verified': true}).eq('id', user['id']);
      } else if (action == 'toggle_active') {
        final bool currentStatus = user['is_active'] ?? true;
        await _supabase.from('profiles').update({'is_active': !currentStatus}).eq('id', user['id']);
      } else if (action == 'remove') {
        // Just unlinks them from the center
        await _supabase.from('profiles').update({'als_center_id': null, 'is_verified': false}).eq('id', user['id']);
      }
      if (mounted) setState(() {}); // Refresh stats
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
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
            stream: _supabase.from('core_subjects').stream(primaryKey: ['id']).eq('als_center_id', _centerData!['id']),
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
                      trailing: IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red), 
                        onPressed: () => _deleteCoreSubject(item['id'], item['name']),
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
              await _supabase.from('core_subjects').insert({
                'name': controller.text.trim(),
                'als_center_id': _centerData!['id'],
              });
              if (mounted) Navigator.pop(context);
            }, 
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteCoreSubject(String id, String name) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Subject'),
        content: Text('Are you sure you want to delete "$name"? This will also remove any related content.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true), 
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await _supabase.from('core_subjects').delete().eq('id', id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Subject deleted.')));
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
        }
      }
    }
  }
}
