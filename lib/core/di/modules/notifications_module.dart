import 'package:kazmo/features/notifications/data/datasources/remote/notifications_remote_data_source.dart';
import 'package:kazmo/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:kazmo/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:kazmo/features/notifications/presentation/notifications_cubit.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../di.dart';

void initNotificationsModule() {
  // Data sources
  sl.registerLazySingleton<NotificationsRemoteDataSource>(
    () => NotificationsRemoteDataSourceImpl(sl<SupabaseClient>()),
  );

  // Repository
  sl.registerLazySingleton<NotificationsRepository>(
    () => NotificationsRepositoryImpl(sl<NotificationsRemoteDataSource>()),
  );

  // Cubit
  sl.registerFactory(() => NotificationsCubit(sl<NotificationsRepository>()));
}
