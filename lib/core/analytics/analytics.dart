/// Google Analytics 4 events. Only meaningful on the web, where
/// web/index.html defines `yodynixTrack`; elsewhere a no-op.
library;

export 'analytics_stub.dart' if (dart.library.js_interop) 'analytics_web.dart';
