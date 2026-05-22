import '../../models/safe_dashboard_data.dart';
import '../../repositories/safe_repository.dart';
import 'remote_sync_client.dart';

/// Дублирование сейфа: локально + очередь на сервер.
class FamilySyncCoordinator {
  FamilySyncCoordinator({
    required SafeRepository local,
    RemoteSyncClient? remote,
  })  : _local = local,
        _remote = remote ?? NoopRemoteSyncClient();

  final SafeRepository _local;
  final RemoteSyncClient _remote;
  int _version = 0;

  Future<SafeDashboardData> load() async {
    final local = await _local.load();
    final familyId = _local.familyId;
    if (familyId == null || familyId.isEmpty) return local;

    try {
      final remote = await _remote.pullFamilyDashboard(familyId: familyId);
      if (remote != null && remote.serverVersion > _version) {
        await _local.save(remote.data);
        _version = remote.serverVersion;
        return remote.data;
      }
    } catch (_) {}

    return local;
  }

  Future<void> save(SafeDashboardData data) async {
    _version += 1;
    await _local.save(data);
    final familyId = _local.familyId;
    if (familyId == null || familyId.isEmpty) return;
    try {
      await _remote.pushFamilyDashboard(
        familyId: familyId,
        data: data,
        localVersion: _version,
      );
    } catch (_) {}
  }
}
