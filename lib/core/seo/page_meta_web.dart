import 'dart:js_interop';

/// Defined in web/index.html.
@JS('yodynixSetMeta')
external void _setMeta(String title, String description);

void setPageMeta({required String title, required String description}) {
  try {
    _setMeta(title, description);
  } catch (_) {
    // An older cached index.html without the helper: keep its static tags.
  }
}
