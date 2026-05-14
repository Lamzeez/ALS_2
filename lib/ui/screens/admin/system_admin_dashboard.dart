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
      backgroundColor: const Color(0xFFF8F9FE), // Modern light background
      body: Row(
        children: [
          // Navigation Rail with improved styling
          NavigationRail(
            extended: true,
            minExtendedWidth: 220,
            selectedIndex: _selectedIndex,
            backgroundColor: Colors.white,
            indicatorColor: Colors.deepPurple.withOpacity(0.1),
            selectedIconTheme: const IconThemeData(color: Colors.deepPurple),
            selectedLabelTextStyle: const TextStyle(color: Colors.deepPurple, fontWeight: FontWeight.bold),
            onDestinationSelected: (int index) => setState(() => _selectedIndex = index),
            leading: Column(
              children: [
                const SizedBox(height: 32),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.deepPurple.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.shield_rounded, size: 40, color: Colors.deepPurple),
                ),
                const SizedBox(height: 16),
                const Text('System Admin', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 32),
              ],
            ),
            destinations: const [
              NavigationRailDestination(
                icon: Icon(Icons.dashboard_outlined),
                selectedIcon: Icon(Icons.dashboard_rounded),
                label: Text('Overview'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.business_outlined),
                selectedIcon: Icon(Icons.business_rounded),
                label: Text('ALS Centers'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.people_outline),
                selectedIcon: Icon(Icons.people_rounded),
                label: Text('User Management'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.settings_outlined),
                selectedIcon: Icon(Icons.settings_rounded),
                label: Text('Settings'),
              ),
            ],
            trailing: Expanded(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 24.0),
                  child: TextButton.icon(
                    onPressed: () => _supabase.auth.signOut(),
                    icon: const Icon(Icons.logout_rounded, color: Colors.redAccent),
                    label: const Text('Logout', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                  ),
                ),
              ),
            ),
          ),
          const VerticalDivider(thickness: 1, width: 1, color: Color(0xFFE0E0E0)),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(40),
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
              Text('System Settings', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 30),
              
              Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(color: Colors.grey.shade300, width: 1.5),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(32.0),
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
                        decoration: InputDecoration(
                          hintText: 'Enter announcement text here...',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          ElevatedButton(
                            onPressed: _isSavingSettings ? null : () => _updateGlobalAnnouncement(),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.deepPurple,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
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
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(color: Colors.grey.shade300, width: 1.5),
                ),
                child: SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                  title: const Text('Maintenance Mode', 
                    style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: const Text('If enabled, only System Admins can access the application.'),
                  secondary: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: Colors.orange.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                    child: const Icon(Icons.build_rounded, color: Colors.orange),
                  ),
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
        Text(
          'System Overview', 
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: const Color(0xFF1A1C1E),
            letterSpacing: -1,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Real-time statistics across all ALS centers.',
          style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
        ),
        const SizedBox(height: 40),
        Row(
          children: [
            _buildStatCard('Total Centers', 'als_centers', Icons.business_rounded, Colors.blue),
            const SizedBox(width: 24),
            _buildStatCard('Total Teachers', 'profiles', Icons.person_rounded, Colors.green, filter: {'role': 'teacher'}),
            const SizedBox(width: 24),
            _buildStatCard('Total Students', 'profiles', Icons.school_rounded, Colors.orange, filter: {'role': 'student'}),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard(String title, String table, IconData icon, Color color, {Map<String, String>? filter}) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.grey.shade300, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 28, color: color),
            ),
            const SizedBox(height: 24),
            FutureBuilder<int>(
              future: _getCount(table, filter),
              builder: (context, snapshot) {
                return Text(
                  snapshot.hasData ? snapshot.data.toString() : '...',
                  style: const TextStyle(
                    fontSize: 36, 
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1C1E),
                    letterSpacing: -1,
                  ),
                );
              },
            ),
            const SizedBox(height: 4),
            Text(
              title, 
              style: TextStyle(
                fontSize: 14, 
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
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
        Text(
          'ALS Center Management', 
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: const Color(0xFF1A1C1E),
            letterSpacing: -1,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Review and manage learning center registration requests.',
          style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
        ),
        const SizedBox(height: 40),
        Expanded(
          child: StreamBuilder<List<Map<String, dynamic>>>(
            stream: _supabase.from('als_centers').stream(primaryKey: ['id']).order('created_at'),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
              final centers = snapshot.data!;
              if (centers.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.domain_disabled_rounded, size: 64, color: Colors.grey.shade300),
                      const SizedBox(height: 16),
                      Text('No centers registered yet.', style: TextStyle(color: Colors.grey.shade600, fontSize: 18)),
                    ],
                  ),
                );
              }

              return ListView.separated(
                itemCount: centers.length,
                separatorBuilder: (context, index) => const SizedBox(height: 16),
                itemBuilder: (context, index) {
                  final center = centers[index];
                  final bool isPending = center['status'] == 'pending';
                  
                  return Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: Colors.grey.shade300, width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.04),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.blue.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Icon(Icons.business_rounded, color: Colors.blue, size: 32),
                        ),
                        const SizedBox(width: 24),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                center['name'], 
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: Color(0xFF1A1C1E)),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Icon(Icons.location_on_rounded, size: 16, color: Colors.grey.shade400),
                                  const SizedBox(width: 4),
                                  Text(
                                    center['location'], 
                                    style: TextStyle(color: Colors.grey.shade600, fontSize: 15, fontWeight: FontWeight.w500),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        _buildStatusChip(center['status']),
                        if (isPending) ...[
                          const SizedBox(width: 32),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Tooltip(
                                message: 'Approve Center',
                                child: InkWell(
                                  onTap: () => _updateCenterStatus(center['id'], 'approved', center['admin_id']),
                                  borderRadius: BorderRadius.circular(12),
                                  child: Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(color: Colors.green.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                                    child: const Icon(Icons.check_rounded, color: Colors.green, size: 24),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Tooltip(
                                message: 'Reject Center',
                                child: InkWell(
                                  onTap: () => _updateCenterStatus(center['id'], 'rejected', null),
                                  borderRadius: BorderRadius.circular(12),
                                  child: Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                                    child: const Icon(Icons.close_rounded, color: Colors.red, size: 24),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Text(
        status.toUpperCase(), 
        style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.5),
      ),
    );
  }

  Future<void> _updateCenterStatus(String id, String status, String? adminId) async {
    try {
      await _supabase.from('als_centers').update({'status': status}).eq('id', id);
      if (status == 'approved' && adminId != null) {
        await _supabase.from('profiles').update({
          'is_verified': true,
          'als_center_id': id,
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
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  String _searchQuery = '';
  String? _selectedRoleFilter;

  Widget _buildUserManagement() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('User Management', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 30),
        Row(
          children: [
            Expanded(
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'Search by name or email...',
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                ),
                onChanged: (value) => setState(() => _searchQuery = value.toLowerCase()),
              ),
            ),
            const SizedBox(width: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedRoleFilter,
                  hint: const Text('All Roles'),
                  items: ['system_admin', 'center_admin', 'teacher', 'student']
                      .map((role) => DropdownMenuItem(value: role, child: Text(role.replaceAll('_', ' ').toUpperCase())))
                      .toList(),
                  onChanged: (value) => setState(() => _selectedRoleFilter = value),
                ),
              ),
            ),
            if (_selectedRoleFilter != null)
              IconButton(
                icon: const Icon(Icons.clear),
                onPressed: () => setState(() => _selectedRoleFilter = null),
              ),
          ],
        ),
        const SizedBox(height: 30),
        Expanded(
          child: StreamBuilder<List<Map<String, dynamic>>>(
            stream: _supabase.from('profiles').stream(primaryKey: ['id']).order('created_at'),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
              
              var users = snapshot.data!;
              if (_searchQuery.isNotEmpty) {
                users = users.where((u) => 
                  u['full_name'].toString().toLowerCase().contains(_searchQuery) ||
                  u['email'].toString().toLowerCase().contains(_searchQuery)
                ).toList();
              }
              if (_selectedRoleFilter != null) {
                users = users.where((u) => u['role'] == _selectedRoleFilter).toList();
              }

              return ListView.separated(
                itemCount: users.length,
                separatorBuilder: (context, index) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final user = users[index];
                  final bool isActive = user['is_active'] ?? true;
                  final bool isVerified = user['is_verified'] ?? false;
                  final String role = user['role'] ?? 'student';

                  return Container(
                    decoration: BoxDecoration(
                      color: isActive ? Colors.white : Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade300, width: 1.5),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                      leading: CircleAvatar(
                        radius: 24,
                        backgroundColor: _getRoleColor(role).withOpacity(0.1),
                        child: Text(
                          (user['full_name'] ?? '?').isNotEmpty ? user['full_name'][0].toUpperCase() : '?', 
                          style: TextStyle(color: _getRoleColor(role), fontWeight: FontWeight.bold),
                        ),
                      ),
                      title: Text(user['full_name'] ?? 'Unknown', style: TextStyle(
                        decoration: isActive ? null : TextDecoration.lineThrough,
                        fontWeight: FontWeight.bold,
                      )),
                      subtitle: Text('${role.replaceAll('_', ' ').toUpperCase()} | ${user['email']}'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (!isVerified)
                            const Tooltip(message: 'Unverified', child: Icon(Icons.warning_amber_rounded, color: Colors.orange)),
                          const SizedBox(width: 8),
                          PopupMenuButton<String>(
                            onSelected: (action) => _handleUserAction(user, action),
                            itemBuilder: (context) => [
                              PopupMenuItem(
                                value: 'verify',
                                child: ListTile(
                                  leading: Icon(isVerified ? Icons.cancel_outlined : Icons.verified_user_outlined, color: Colors.blue),
                                  title: Text(isVerified ? 'Unverify' : 'Verify'),
                                  dense: true,
                                ),
                              ),
                              PopupMenuItem(
                                value: 'toggle_active',
                                child: ListTile(
                                  leading: Icon(isActive ? Icons.block_outlined : Icons.check_circle_outline, color: Colors.red),
                                  title: Text(isActive ? 'Deactivate' : 'Activate'),
                                  dense: true,
                                ),
                              ),
                              const PopupMenuItem(
                                value: 'reset_password',
                                child: ListTile(
                                  leading: Icon(Icons.lock_reset_rounded, color: Colors.orange),
                                  title: Text('Reset Password'),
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
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password reset email sent!')));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }
}
