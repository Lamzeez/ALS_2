import 'dart:convert';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../local/app_database.dart';

class SyncRepository {
  final AppDatabase db;
  final SupabaseClient supabase;

  SyncRepository(this.db, this.supabase);

  Future<void> sync() async {
    final connectivityResult = await Connectivity().checkConnectivity();
    if (connectivityResult.contains(ConnectivityResult.none)) return;

    await pushChanges();
    await pullChanges();
  }

  Future<void> pushChanges() async {
    final queue = await db.select(db.syncQueueTable).get();

    for (final item in queue) {
      try {
        final payload = jsonDecode(item.payload) as Map<String, dynamic>;
        
        switch (item.action) {
          case 'INSERT':
          case 'UPDATE':
            await supabase.from(item.tableSource).upsert(payload);
            break;
          case 'DELETE':
            await supabase.from(item.tableSource).delete().eq('id', item.recordId);
            break;
        }

        // Remove from queue after successful sync
        await (db.delete(db.syncQueueTable)..where((t) => t.id.equals(item.id))).go();
      } catch (e) {
        print('Sync failed for item ${item.id}: $e');
      }
    }
  }

  Future<void> pullChanges() async {
    // Implement pull logic here
  }
}
