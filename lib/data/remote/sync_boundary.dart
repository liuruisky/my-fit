/// Future server boundary.
///
/// myfit currently stores every record in the on-device SQLite database.
/// Screens talk only to repositories. When a server is added later, implement
/// [RemoteSyncGateway] and call it from those repositories. Do not put HTTP,
/// accounts, or sync in the UI.
///
/// This MVP ships [DisabledRemoteSyncGateway], which never talks to a network.
library;

abstract class RemoteSyncGateway {
  Future<void> pushLocalChanges();
  Future<void> pullRemoteChanges();
}

class DisabledRemoteSyncGateway implements RemoteSyncGateway {
  const DisabledRemoteSyncGateway();

  @override
  Future<void> pushLocalChanges() async {}

  @override
  Future<void> pullRemoteChanges() async {}
}
