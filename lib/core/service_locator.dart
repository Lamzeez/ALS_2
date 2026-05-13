import 'package:get_it/get_it.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../data/local/app_database.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/sync_repository.dart';
import '../data/repositories/subject_repository.dart';
import '../data/repositories/announcement_repository.dart';

final getIt = GetIt.instance;

void setupLocator() {
  final supabase = Supabase.instance.client;
  final database = AppDatabase();

  getIt.registerSingleton<AppDatabase>(database);
  getIt.registerSingleton<SupabaseClient>(supabase);
  getIt.registerLazySingleton<AuthRepository>(() => AuthRepository(supabase, database));
  getIt.registerLazySingleton<SyncRepository>(() => SyncRepository(database, supabase));
  getIt.registerLazySingleton<SubjectRepository>(() => SubjectRepository(database));
  getIt.registerLazySingleton<AnnouncementRepository>(() => AnnouncementRepository(database));
}
