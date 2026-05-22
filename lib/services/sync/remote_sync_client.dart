import '../../models/safe_dashboard_data.dart';

/// Контракт синхронизации с прод-сервером (реализация — REST / ваш API).
abstract class RemoteSyncClient {
  Future<void> pushFamilyDashboard({
    required String familyId,
    required SafeDashboardData data,
    required int localVersion,
  });

  Future<RemoteFamilyDashboard?> pullFamilyDashboard({
    required String familyId,
  });

  Future<void> pushUserProfile({
    required String userId,
    required Map<String, dynamic> profileJson,
  });
}

class RemoteFamilyDashboard {
  const RemoteFamilyDashboard({
    required this.data,
    required this.serverVersion,
  });

  final SafeDashboardData data;
  final int serverVersion;
}

/// Заглушка до подключения API: только лог в debug.
class NoopRemoteSyncClient implements RemoteSyncClient {
  @override
  Future<void> pushFamilyDashboard({
    required String familyId,
    required SafeDashboardData data,
    required int localVersion,
  }) async {}

  @override
  Future<RemoteFamilyDashboard?> pullFamilyDashboard({
    required String familyId,
  }) async =>
      null;

  @override
  Future<void> pushUserProfile({
    required String userId,
    required Map<String, dynamic> profileJson,
  }) async {}
}
