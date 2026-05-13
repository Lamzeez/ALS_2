import 'package:flutter/material.dart';
import '../../../core/service_locator.dart';
import '../../../data/repositories/subject_repository.dart';
import '../../../data/repositories/announcement_repository.dart';
import '../../../data/local/app_database.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';

class StudentDashboard extends StatefulWidget {
  const StudentDashboard({super.key});

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('9Class ALS - Student'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Subjects', icon: Icon(Icons.book)),
            Tab(text: 'Announcements', icon: Icon(Icons.campaign)),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () => _showDiscovery(context),
            icon: const Icon(Icons.add),
            tooltip: 'Enroll in Subject',
          ),
          IconButton(
            onPressed: () => Supabase.instance.client.auth.signOut(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          const EnrolledSubjectsTab(),
          const AnnouncementsTab(),
        ],
      ),
    );
  }

  void _showDiscovery(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => const SubjectDiscoverySheet(),
    );
  }
}

class EnrolledSubjectsTab extends StatelessWidget {
  const EnrolledSubjectsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final userId = Supabase.instance.client.auth.currentUser!.id;
    return StreamBuilder<List<Subject>>(
      stream: getIt<SubjectRepository>().watchEnrolledSubjects(userId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final subjects = snapshot.data ?? [];
        if (subjects.isEmpty) {
          return const Center(child: Text('No subjects enrolled. Click + to find one.'));
        }
        return ListView.builder(
          itemCount: subjects.length,
          itemBuilder: (context, index) {
            final s = subjects[index];
            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: ListTile(
                title: Text(s.code, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(s.description ?? ''),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  // Navigate to subject lessons
                },
              ),
            );
          },
        );
      },
    );
  }
}

class AnnouncementsTab extends StatelessWidget {
  const AnnouncementsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final userId = Supabase.instance.client.auth.currentUser!.id;
    return StreamBuilder<List<Announcement>>(
      stream: getIt<AnnouncementRepository>().watchStudentAnnouncements(userId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final announcements = snapshot.data ?? [];
        if (announcements.isEmpty) {
          return const Center(child: Text('No announcements yet.'));
        }
        return ListView.builder(
          itemCount: announcements.length,
          itemBuilder: (context, index) {
            final a = announcements[index];
            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: Colors.blue.shade50,
              child: ListTile(
                leading: const Icon(Icons.campaign, color: Colors.blue),
                title: Text(a.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 4),
                    Text(a.content),
                    const SizedBox(height: 8),
                    Text(
                      DateFormat('MMM d, h:mm a').format(a.createdAt),
                      style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

// Re-using the Discovery sheet logic from before...
class SubjectDiscoverySheet extends StatefulWidget {
  const SubjectDiscoverySheet({super.key});

  @override
  State<SubjectDiscoverySheet> createState() => _SubjectDiscoverySheetState();
}

class _SubjectDiscoverySheetState extends State<SubjectDiscoverySheet> {
  final _searchController = TextEditingController();
  List<Subject> _results = [];
  bool _isSearching = false;

  void _search() async {
    setState(() => _isSearching = true);
    // Placeholder center ID - in production, get this from user profile
    const centerId = 'placeholder-center-id'; 
    final results = await getIt<SubjectRepository>().searchSubjects(
      _searchController.text, 
      centerId
    );
    setState(() {
      _results = results;
      _isSearching = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 16, right: 16, top: 16
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Enroll in a Subject', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              labelText: 'Search Subject Code',
              suffixIcon: IconButton(icon: const Icon(Icons.search), onPressed: _search),
              border: const OutlineInputBorder(),
            ),
            onSubmitted: (_) => _search(),
          ),
          const SizedBox(height: 10),
          if (_isSearching) const CircularProgressIndicator(),
          SizedBox(
            height: 300,
            child: _results.isEmpty 
              ? const Center(child: Text('Search for a subject code provided by your teacher.'))
              : ListView.builder(
                  itemCount: _results.length,
                  itemBuilder: (context, index) {
                    final s = _results[index];
                    return ListTile(
                      title: Text(s.code),
                      subtitle: Text(s.description ?? ''),
                      trailing: const Icon(Icons.add_circle_outline),
                      onTap: () => _enroll(s),
                    );
                  },
                ),
          )
        ],
      ),
    );
  }

  void _enroll(Subject subject) async {
    final passwordController = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Enroll in ${subject.code}'),
        content: TextField(
          controller: passwordController,
          decoration: const InputDecoration(hintText: 'Enter Password'),
          obscureText: true,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Enroll')),
        ],
      ),
    );

    if (result == true) {
      try {
        final userId = Supabase.instance.client.auth.currentUser!.id;
        await getIt<SubjectRepository>().enroll(userId, subject.id, passwordController.text);
        if (mounted) {
          Navigator.pop(context); // Close bottom sheet
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enrolled successfully!')));
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Enrollment failed: $e')));
        }
      }
    }
  }
}
