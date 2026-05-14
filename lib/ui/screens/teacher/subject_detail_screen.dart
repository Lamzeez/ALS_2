import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SubjectDetailScreen extends StatefulWidget {
  final Map<String, dynamic> subject;
  const SubjectDetailScreen({super.key, required this.subject});

  @override
  State<SubjectDetailScreen> createState() => _SubjectDetailScreenState();
}

class _SubjectDetailScreenState extends State<SubjectDetailScreen> {
  final _supabase = Supabase.instance.client;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.subject['code']),
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(icon: Icon(Icons.menu_book), text: 'Lessons'),
              Tab(icon: Icon(Icons.attachment), text: 'Materials'),
              Tab(icon: Icon(Icons.campaign), text: 'Announcements'),
              Tab(icon: Icon(Icons.people), text: 'Students'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildLessonsTab(),
            _buildMaterialsTab(),
            _buildAnnouncementsTab(),
            _buildStudentsTab(),
          ],
        ),
      ),
    );
  }

  Widget _buildLessonsTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: ElevatedButton.icon(
            onPressed: _showAddLessonDialog,
            icon: const Icon(Icons.add),
            label: const Text('Add New Lesson'),
            style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
          ),
        ),
        Expanded(
          child: StreamBuilder<List<Map<String, dynamic>>>(
            stream: _supabase.from('lessons').stream(primaryKey: ['id']).eq('subject_id', widget.subject['id']).order('order_index'),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
              final lessons = snapshot.data!;
              if (lessons.isEmpty) return const Center(child: Text('No lessons yet.'));

              return ListView.builder(
                itemCount: lessons.length,
                itemBuilder: (context, index) {
                  final lesson = lessons[index];
                  return ListTile(
                    leading: CircleAvatar(child: Text('${lesson['order_index']}')),
                    title: Text(lesson['title'], style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(lesson['content'] ?? 'No description', maxLines: 1, overflow: TextOverflow.ellipsis),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () => _deleteRecord('lessons', lesson['id'], lesson['title']),
                    ),
                    onTap: () => _showAddLessonDialog(lesson: lesson),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildMaterialsTab() {
     return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: ElevatedButton.icon(
            onPressed: _showAddMaterialDialog,
            icon: const Icon(Icons.upload_file),
            label: const Text('Add Learning Material'),
            style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
          ),
        ),
        Expanded(
          child: StreamBuilder<List<Map<String, dynamic>>>(
            stream: _supabase.from('learning_materials').stream(primaryKey: ['id']).eq('subject_id', widget.subject['id']),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
              final items = snapshot.data!;
              if (items.isEmpty) return const Center(child: Text('No materials added.'));

              return ListView.builder(
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final item = items[index];
                  return ListTile(
                    leading: const Icon(Icons.description, color: Colors.blue),
                    title: Text(item['title']),
                    subtitle: Text(item['file_type'].toString().toUpperCase()),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () => _deleteRecord('learning_materials', item['id'], item['title']),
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

  Widget _buildAnnouncementsTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: ElevatedButton.icon(
            onPressed: _showAddAnnouncementDialog,
            icon: const Icon(Icons.add_comment),
            label: const Text('Post Announcement'),
            style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
          ),
        ),
        Expanded(
          child: StreamBuilder<List<Map<String, dynamic>>>(
            stream: _supabase.from('announcements').stream(primaryKey: ['id']).eq('subject_id', widget.subject['id']).order('created_at', ascending: false),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
              final items = snapshot.data!;
              if (items.isEmpty) return const Center(child: Text('No announcements yet.'));

              return ListView.builder(
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final item = items[index];
                  return Card(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(item['title'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                              IconButton(
                                icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                                onPressed: () => _deleteRecord('announcements', item['id'], item['title']),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(item['content']),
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

  Widget _buildStudentsTab() {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _supabase.from('enrollments').stream(primaryKey: ['id']).eq('subject_id', widget.subject['id']),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final enrollments = snapshot.data!;
        if (enrollments.isEmpty) return const Center(child: Text('No students enrolled yet.'));

        return ListView.builder(
          itemCount: enrollments.length,
          itemBuilder: (context, index) {
            final e = enrollments[index];
            return FutureBuilder<Map<String, dynamic>>(
              future: _supabase.from('profiles').select().eq('id', e['student_id']).single(),
              builder: (context, profileSnapshot) {
                if (!profileSnapshot.hasData) return const ListTile(title: Text('Loading...'));
                final profile = profileSnapshot.data!;
                return ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.person)),
                  title: Text(profile['full_name'] ?? 'Unknown'),
                  subtitle: Text(profile['email'] ?? ''),
                );
              },
            );
          },
        );
      },
    );
  }

  // --- DIALOGS ---

  void _showAddLessonDialog({Map<String, dynamic>? lesson}) {
    final titleController = TextEditingController(text: lesson?['title']);
    final contentController = TextEditingController(text: lesson?['content']);
    final orderController = TextEditingController(text: lesson?['order_index']?.toString() ?? '1');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(lesson == null ? 'Add Lesson' : 'Edit Lesson'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: titleController, decoration: const InputDecoration(labelText: 'Lesson Title')),
              TextField(controller: contentController, decoration: const InputDecoration(labelText: 'Content (Markdown)'), maxLines: 5),
              TextField(controller: orderController, decoration: const InputDecoration(labelText: 'Order Index'), keyboardType: TextInputType.number),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final data = {
                'subject_id': widget.subject['id'],
                'title': titleController.text.trim(),
                'content': contentController.text.trim(),
                'order_index': int.tryParse(orderController.text) ?? 1,
              };
              if (lesson == null) {
                await _supabase.from('lessons').insert(data);
              } else {
                await _supabase.from('lessons').update(data).eq('id', lesson['id']);
              }
              if (mounted) Navigator.pop(context);
            },
            child: Text(lesson == null ? 'Add' : 'Save'),
          ),
        ],
      ),
    );
  }

  void _showAddMaterialDialog() {
    final titleController = TextEditingController();
    final urlController = TextEditingController();
    String selectedType = 'pdf';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add Material'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: titleController, decoration: const InputDecoration(labelText: 'Material Title')),
              TextField(controller: urlController, decoration: const InputDecoration(labelText: 'File URL (External Link)')),
              DropdownButtonFormField<String>(
                value: selectedType,
                items: ['pdf', 'video', 'image', 'link'].map((t) => DropdownMenuItem(value: t, child: Text(t.toUpperCase()))).toList(),
                onChanged: (v) => setDialogState(() => selectedType = v!),
                decoration: const InputDecoration(labelText: 'Type'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                await _supabase.from('learning_materials').insert({
                  'subject_id': widget.subject['id'],
                  'title': titleController.text.trim(),
                  'file_url': urlController.text.trim(),
                  'file_type': selectedType,
                });
                if (mounted) Navigator.pop(context);
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddAnnouncementDialog() {
    final titleController = TextEditingController();
    final contentController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New Announcement'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: titleController, decoration: const InputDecoration(labelText: 'Title')),
            TextField(controller: contentController, decoration: const InputDecoration(labelText: 'Message'), maxLines: 3),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              await _supabase.from('announcements').insert({
                'subject_id': widget.subject['id'],
                'teacher_id': _supabase.auth.currentUser!.id,
                'title': titleController.text.trim(),
                'content': contentController.text.trim(),
              });
              if (mounted) Navigator.pop(context);
            },
            child: const Text('Post'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteRecord(String table, String id, String title) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Delete'),
        content: Text('Delete "$title"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (confirm == true) {
      await _supabase.from(table).delete().eq('id', id);
    }
  }
}
