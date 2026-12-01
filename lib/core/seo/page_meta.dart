/// Sets the page's meta description (and its Open Graph / Twitter copies)
/// as each page opens. Only meaningful on the web; elsewhere a no-op.
library;

export 'page_meta_stub.dart' if (dart.library.js_interop) 'page_meta_web.dart';
