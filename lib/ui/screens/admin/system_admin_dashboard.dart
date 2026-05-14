import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SystemAdminDashboard extends StatefulWidget {
  const SystemAdminDashboard({super.key});

  @override
  State<SystemAdminDashboard> createState() => _SystemAdminDashboardState();
}

class _SystemAdminDashboardState extends State<SystemAdminDashboard> {
  int _selectedIndex = 0;
  final _supabase = Supabase.instance.client;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            extended: true,
            selectedIndex: _selectedIndex,
            onDestinationSelected: (int index) => setState(() => _selectedIndex = index),
            leading: const Column(
              children: [
                SizedBox(height: 20),
                Icon(Icons.admin_panel_settings, size: 40, color: Colors.deepPurple),
                SizedBox(height: 10),
                Text('System Admin', style: TextStyle(fontWeight: FontWeight.bold)),
                SizedBox(height: 20),
              ],
            ),
            destinations: const [
              NavigationRailDestination(icon: Icon(Icons.dashboard), label: Text('Overview')),
              NavigationRailDestination(icon: Icon(Icons.business), label: Text('ALS Centers')),
              NavigationRailDestination(icon: Icon(Icons.people), label: Text('User Management')),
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
                  _buildCentersManagement(),
                  _buildUserManagement(),
                  _buildSettings(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  final _announcementController = TextEditingController();
  bool _isSavingSettings = false;

  Widget _buildSettings() {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _supabase.from('system_settings').stream(primaryKey: ['id']).limit(1),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          // If stream is empty, check if we should show a specific message or just wait
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Loading settings... Ensure Realtime is enabled.'),
              ],
            ),
          );
        }

        final settings = snapshot.data!.first;
        final bool isMaintenance = settings['is_maintenance_mode'] ?? false;
        
        if (_announcementController.text.isEmpty && settings['global_announcement'] != null) {
          _announcementController.text = settings['global_announcement'];
        }

        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('System Settings', style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 30),
              
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.campaign, color: Colors.deepPurple),
                          SizedBox(width: 10),
                          Text('Global System Announcement', 
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      const Text('This message will be displayed to all users across the system.',
                        style: TextStyle(color: Colors.grey)),
                      const SizedBox(height: 20),
                      TextField(
                        controller: _announcementController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          hintText: 'Enter announcement text here...',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          ElevatedButton(
                            onPressed: _isSavingSettings ? null : () => _updateGlobalAnnouncement(),
                            child: const Text('Update Announcement'),
                          ),
                          const SizedBox(width: 12),
                          TextButton(
                            onPressed: () {
                              _announcementController.clear();
                              _updateGlobalAnnouncement(clear: true);
                            },
                            child: const Text('Clear Announcement', style: TextStyle(color: Colors.red)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              
              const SizedBox(height: 24),
              
              Card(
                child: SwitchListTile(
                  title: const Text('Maintenance Mode', 
                    style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: const Text('If enabled, only System Admins can access the application.'),
                  secondary: const Icon(Icons.build, color: Colors.orange),
                  value: isMaintenance,
                  onChanged: (bool value) => _toggleMaintenanceMode(value),
                ),
              ),

              const SizedBox(height: 40),
              const Divider(),
              const Center(
                child: Text('9Class ALS v1.0.0', 
                  style: TextStyle(color: Colors.grey, fontSize: 12)),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _updateGlobalAnnouncement({bool clear = false}) async {
    setState(() => _isSavingSettings = true);
    try {
      await _supabase.from('system_settings').update({
        'global_announcement': clear ? null : _announcementController.text.trim(),
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', 1);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(clear ? 'Announcement cleared!' : 'Announcement updated!'))
        );
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      setState(() => _isSavingSettings = false);
    }
  }

  Future<void> _toggleMaintenanceMode(bool value) async {
    try {
      await _supabase.from('system_settings').update({
        'is_maintenance_mode': value,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', 1);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Widget _buildOverview() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('System Overview', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 30),
        Row(
          children: [
            _buildStatCard('Total Centers', 'als_centers', Icons.business, Colors.blue),
            _buildStatCard('Total Teachers', 'profiles', Icons.person, Colors.green, filter: {'role': 'teacher'}),
            _buildStatCard('Total Students', 'profiles', Icons.school, Colors.orange, filter: {'role': 'student'}),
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
      var query = _supabase.from(table).select('*');
      if (filter != null) {
        filter.forEach((key, value) {
          query = query.eq(key, value);
        });
      }
      final response = await query;
      return (response as List).length;
    } catch (e) {
      return 0;
    }
  }

  Widget _buildCentersManagement() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('ALS Center Management', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 20),
        Expanded(
          child: StreamBuilder<List<Map<String, dynamic>>>(
            stream: _supabase.from('als_centers').stream(primaryKey: ['id']).order('created_at'),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
              final centers = snapshot.data!;
              if (centers.isEmpty) return const Center(child: Text('No centers registered.'));

              return ListView.builder(
                itemCount: centers.length,
                itemBuilder: (context, index) {
                  final center = centers[index];
                  final bool isPending = center['status'] == 'pending';
                  
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                      title: Text(center['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(center['location']),
                      trailing: SizedBox(
                        width: 250,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            _buildStatusChip(center['status']),
                            if (isPending) ...[
                              const SizedBox(width: 16),
                              Tooltip(
                                message: 'Approve Center',
                                child: IconButton(
                                  icon: const Icon(Icons.check_circle, color: Colors.green, size: 28),
                                  onPressed: () => _updateCenterStatus(center['id'], 'approved', center['admin_id']),
                                ),
                              ),
                              Tooltip(
                                message: 'Reject Center',
                                child: IconButton(
                                  icon: const Icon(Icons.cancel, color: Colors.red, size: 28),
                                  onPressed: () => _updateCenterStatus(center['id'], 'rejected', null),
                                ),
                              ),
                            ],
                          ],
                        ),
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

  Widget _buildStatusChip(String status) {
    Color color;
    switch (status.toLowerCase()) {
      case 'approved': color = Colors.green; break;
      case 'rejected': color = Colors.red; break;
      default: color = Colors.orange;
    }
    return Chip(
      label: Text(status.toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
      backgroundColor: color,
      side: BorderSide.none,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    );
  }

  Future<void> _updateCenterStatus(String id, String status, String? adminId) async {
    try {
      // 1. Update Center Status
      await _supabase.from('als_centers').update({'status': status}).eq('id', id);
      
      // 2. If approved, link the center to the admin profile and verify it
      if (status == 'approved' && adminId != null) {
        await _supabase.from('profiles').update({
          'is_verified': true,
          'als_center_id': id, // Link the center to the profile
          'is_active': true,
        }).eq('id', adminId);
      } else if (status == 'rejected' && adminId != null) {
        await _supabase.from('profiles').update({
          'is_verified': false,
          'is_active': false,
        }).eq('id', adminId);
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Center successfully ${status}!'),
            backgroundColor: status == 'approved' ? Colors.green : Colors.red,
          )
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  String _searchQuery = '';
  String? _selectedRoleFilter;

  Widget _buildUserManagement() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('System-Wide User Management', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: TextField(
                decoration: const InputDecoration(
                  hintText: 'Search by name or email...',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                ),
                onChanged: (value) => setState(() => _searchQuery = value.toLowerCase()),
              ),
            ),
            const SizedBox(width: 16),
            DropdownButton<String>(
              value: _selectedRoleFilter,
              hint: const Text('All Roles'),
              items: ['system_admin', 'center_admin', 'teacher', 'student']
                  .map((role) => DropdownMenuItem(value: role, child: Text(role.replaceAll('_', ' ').toUpperCase())))
                  .toList(),
              onChanged: (value) => setState(() => _selectedRoleFilter = value),
            ),
            if (_selectedRoleFilter != null)
              IconButton(
                icon: const Icon(Icons.clear),
                onPressed: () => setState(() => _selectedRoleFilter = null),
              ),
          ],
        ),
        const SizedBox(height: 20),
        Expanded(
          child: StreamBuilder<List<Map<String, dynamic>>>(
            stream: _supabase.from('profiles').stream(primaryKey: ['id']).order('created_at'),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
              
              var users = snapshot.data!;
              
              // Apply Filters
              if (_searchQuery.isNotEmpty) {
                users = users.where((u) => 
                  u['full_name'].toString().toLowerCase().contains(_searchQuery) ||
                  u['email'].toString().toLowerCase().contains(_searchQuery)
                ).toList();
              }
              if (_selectedRoleFilter != null) {
                users = users.where((u) => u['role'] == _selectedRoleFilter).toList();
              }

              return ListView.builder(
                itemCount: users.length,
                itemBuilder: (context, index) {
                  final user = users[index];
                  final bool isActive = user['is_active'] ?? true;
                  final bool isVerified = user['is_verified'] ?? false;
                  final String fullName = user['full_name'] ?? 'Unknown User';
                  final String email = user['email'] ?? 'No Email';
                  final String role = user['role'] ?? 'student';

                  return Card(
                    color: isActive ? null : Colors.grey.shade200,
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: _getRoleColor(role),
                        child: Text(fullName.isNotEmpty ? fullName[0].toUpperCase() : '?', 
                          style: const TextStyle(color: Colors.white)),
                      ),
                      title: Text(fullName, style: TextStyle(
                        decoration: isActive ? null : TextDecoration.lineThrough,
                        fontWeight: FontWeight.bold
                      )),
                      subtitle: Text('${role.replaceAll('_', ' ')} | $email'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (!isVerified)
                            const Tooltip(message: 'Unverified', child: Icon(Icons.warning, color: Colors.orange)),
                          const SizedBox(width: 8),
                          PopupMenuButton<String>(
                            onSelected: (action) => _handleUserAction(user, action),
                            itemBuilder: (context) => [
                              PopupMenuItem(
                                value: 'verify',
                                child: ListTile(
                                  leading: Icon(isVerified ? Icons.cancel : Icons.verified, color: Colors.blue),
                                  title: Text(isVerified ? 'Unverify Account' : 'Verify Account'),
                                  dense: true,
                                ),
                              ),
                              PopupMenuItem(
                                value: 'toggle_active',
                                child: ListTile(
                                  leading: Icon(isActive ? Icons.block : Icons.check_circle, color: Colors.red),
                                  title: Text(isActive ? 'Deactivate Account' : 'Activate Account'),
                                  dense: true,
                                ),
                              ),
                              const PopupMenuItem(
                                value: 'reset_password',
                                child: ListTile(
                                  leading: Icon(Icons.lock_reset, color: Colors.orange),
                                  title: Text('Send Password Reset'),
                                  dense: true,
                                ),
                              ),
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

  Color _getRoleColor(String role) {
    switch (role) {
      case 'system_admin': return Colors.deepPurple;
      case 'center_admin': return Colors.blue;
      case 'teacher': return Colors.green;
      case 'student': return Colors.orange;
      default: return Colors.grey;
    }
  }

  Future<void> _handleUserAction(Map<String, dynamic> user, String action) async {
    try {
      if (action == 'verify') {
        final bool currentStatus = user['is_verified'] ?? false;
        await _supabase.from('profiles').update({'is_verified': !currentStatus}).eq('id', user['id']);
      } else if (action == 'toggle_active') {
        final bool currentStatus = user['is_active'] ?? true;
        await _supabase.from('profiles').update({'is_active': !currentStatus}).eq('id', user['id']);
      } else if (action == 'reset_password') {
        await _supabase.auth.resetPasswordForEmail(user['email']);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Password reset email sent!'))
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }
}
