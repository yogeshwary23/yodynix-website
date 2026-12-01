import 'dart:convert';
import 'dart:js_interop';

/// Defined in web/index.html; forwards to gtag() when GA4 is configured.
@JS('yodynixTrack')
external void _track(String name, String paramsJson);

/// Sends a GA4 event. Null values are dropped.
void trackEvent(String name, [Map<String, Object?> params = const {}]) {
  try {
    final clean = {for (final e in params.entries) if (e.value != null) e.key: e.value};
    _track(name, jsonEncode(clean));
  } catch (_) {
    // An older cached index.html without the helper, or GA blocked: ignore.
  }
}
