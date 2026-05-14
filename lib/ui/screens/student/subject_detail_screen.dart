import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../data/local/app_database.dart';
import '../../../core/service_locator.dart';
import '../../../data/repositories/announcement_repository.dart';

class SubjectDetailScreen extends StatelessWidget {
  final Subject subject;

  const SubjectDetailScreen({super.key, required this.subject});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          _buildAppBar(context),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionHeader('Overview'),
                  const SizedBox(height: 8),
                  Text(
                    subject.description ?? 'No description provided.',
                    style: TextStyle(fontSize: 16, color: Colors.grey.shade800, height: 1.5),
                  ),
                  const SizedBox(height: 24),
                  _buildSectionHeader('Lessons & Materials'),
                ],
              ),
            ),
          ),
          _buildLessonsList(),
          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return SliverAppBar(
      expandedHeight: 200.0,
      pinned: true,
      flexibleSpace: FlexibleSpaceBar(
        title: Text(
          subject.code,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
            shadows: [Shadow(blurRadius: 10, color: Colors.black45)],
          ),
        ),
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [Colors.blue.shade700, Colors.blue.shade400],
            ),
          ),
          child: const Center(
            child: Icon(Icons.menu_book, size: 80, color: Colors.white24),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, letterSpacing: 0.5),
    );
  }

  Widget _buildLessonsList() {
    // In a real app, we'd watch the lessons table filtered by subjectId
    // For now, let's show a placeholder or empty state
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverList(
        delegate: SliverChildListDelegate([
          _buildPlaceholderItem(Icons.play_lesson, 'Unit 1: Introduction to ALS'),
          _buildPlaceholderItem(Icons.play_lesson, 'Unit 2: Core Competencies'),
          _buildPlaceholderItem(Icons.description, 'Learning Material - Module 1.pdf'),
          _buildPlaceholderItem(Icons.audiotrack, 'Audio Lesson - Basic Literacy.mp3'),
        ]),
      ),
    );
  }

  Widget _buildPlaceholderItem(IconData icon, String title) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: Icon(icon, color: Colors.blue),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () {},
      ),
    );
  }
}
