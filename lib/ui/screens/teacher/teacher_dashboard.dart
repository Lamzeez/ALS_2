import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'subject_detail_screen.dart';

class TeacherDashboard extends StatefulWidget {
  const TeacherDashboard({super.key});

  @override
  State<TeacherDashboard> createState() => _TeacherDashboardState();
}

class _TeacherDashboardState extends State<TeacherDashboard> {
  final _supabase = Supabase.instance.client;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('9Class ALS - Teacher'),
        actions: [
          IconButton(
            onPressed: () => Supabase.instance.client.auth.signOut(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _supabase.from('subjects').stream(primaryKey: ['id']).eq('teacher_id', _supabase.auth.currentUser!.id),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final subjects = snapshot.data!;

          if (subjects.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('No subjects created yet.'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _showCreateSubjectDialog,
                    child: const Text('Create Your First Subject'),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            itemCount: subjects.length,
            itemBuilder: (context, index) {
              final s = subjects[index];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: ListTile(
                  leading: const Icon(Icons.class_, color: Colors.blue),
                  title: Text(s['code'], style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(s['description'] ?? ''),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => SubjectDetailScreen(subject: s),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showCreateSubjectDialog,
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showCreateSubjectDialog() async {
    // 1. Fetch Core Subjects from the center
    final user = _supabase.auth.currentUser;
    final profile = await _supabase.from('profiles').select('als_center_id').eq('id', user!.id).single();
    final coreSubjects = await _supabase.from('core_subjects').select().eq('als_center_id', profile['als_center_id']);

    if (!mounted) return;

    final codeController = TextEditingController();
    final descController = TextEditingController();
    final passController = TextEditingController();
    String? selectedCoreSubjectId;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Create New Subject'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: selectedCoreSubjectId,
                  hint: const Text('Select Core Category'),
                  items: coreSubjects.map<DropdownMenuItem<String>>((cs) => DropdownMenuItem(
                    value: cs['id'], 
                    child: Text(cs['name']),
                  )).toList(),
                  onChanged: (v) => setDialogState(() => selectedCoreSubjectId = v),
                ),
                TextField(controller: codeController, decoration: const InputDecoration(labelText: 'Subject Code (e.g. MATH101)')),
                TextField(controller: descController, decoration: const InputDecoration(labelText: 'Description')),
                TextField(controller: passController, decoration: const InputDecoration(labelText: 'Enrollment Password')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (selectedCoreSubjectId == null || codeController.text.isEmpty) return;
                await _supabase.from('subjects').insert({
                  'teacher_id': user.id,
                  'core_subject_id': selectedCoreSubjectId,
                  'als_center_id': profile['als_center_id'],
                  'code': codeController.text.trim(),
                  'description': descController.text.trim(),
                  'password': passController.text.trim(),
                });
                if (mounted) Navigator.pop(context);
              }, 
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }
}
