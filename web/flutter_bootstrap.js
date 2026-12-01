{{flutter_js}}
{{flutter_build_config}}

// Starts the engine straight away. The default bootstrap first registers
// Flutter's (deprecated) service worker and waits for it to activate, which
// held back main.dart.js and CanvasKit by about 0.6 s on a first visit and
// up to 4 s on a slow one. Visitors who still have that worker from an
// earlier version have it removed in the background, so it can no longer
// serve stale files; the host's cache headers (web/_headers) do the caching.
if ('serviceWorker' in navigator) {
  navigator.serviceWorker.getRegistrations().then(function (registrations) {
    registrations.forEach(function (r) { r.unregister(); });
  }).catch(function () {});
}

_flutter.loader.load();
