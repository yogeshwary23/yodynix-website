import 'dart:js_interop';

/// Defined in web/index.html.
@JS('yodynixSetMeta')
external void _setMeta(String title, String description);

/// Defined in web/index.html.
@JS('yodynixSetRobots')
external void _setRobots(String content);

void setPageMeta({required String title, required String description, bool noindex = false}) {
  try {
    _setMeta(title, description);
    _setRobots(noindex ? 'noindex, follow' : 'index, follow');
  } catch (_) {
    // An older cached index.html without the helper: keep its static tags.
  }
}
