/// Package-free local storage for the operator workflow.
///
/// The web build writes to `window.localStorage`; native builds keep the same
/// values in memory for the life of the process. No plugin and no package is
/// involved, which keeps `pub get` instant on FlutLab.
///
/// This is device storage, not a server database. The prepared FastAPI backend
/// in `/backend` is the upgrade path when real multi-device storage is added.
export 'local_store_stub.dart'
    if (dart.library.html) 'local_store_web.dart';
