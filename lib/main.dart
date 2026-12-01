import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app/yodynix_app.dart';
import 'services/asset_registry.dart';

Future<void> main() async {
  // Clean URLs (/careers) instead of hash URLs (/#/careers): each page gets
  // a URL of its own that search engines can index. web/index.html moves
  // old /#/ links onto the matching path before the app starts.
  usePathUrlStrategy();
  WidgetsFlutterBinding.ensureInitialized();
  // Keep the semantics tree on, so every page's text is also in the DOM:
  // search engines can read it and screen readers work without the visitor
  // having to find Flutter's hidden "Enable accessibility" button.
  if (kIsWeb) SemanticsBinding.instance.ensureSemantics();
  // Fonts are bundled in assets/fonts; never fetch from Google at runtime.
  GoogleFonts.config.allowRuntimeFetching = false;
  // Wait for every bundled weight before the first frame. Otherwise text is
  // laid out in the fallback font and re-wraps when Sora/Inter arrive, which
  // overflows cards whose height was already fixed by an equal-height row.
  // web/index.html preloads the fonts and the asset manifest while the
  // engine downloads, so this normally costs only a few milliseconds; on a
  // very slow connection the page starts anyway after [_fontWait].
  final fonts = GoogleFonts.pendingFonts([
    for (final weight in const [FontWeight.w600, FontWeight.w700, FontWeight.w800]) GoogleFonts.sora(fontWeight: weight),
    for (final weight in const [FontWeight.w400, FontWeight.w500, FontWeight.w600, FontWeight.w700])
      GoogleFonts.inter(fontWeight: weight),
  ]);
  await Future.wait([
    AssetRegistry.instance.init(),
    fonts.timeout(_fontWait, onTimeout: () => const []),
  ]);
  runApp(const YodynixApp());
}

/// The longest the first frame waits for the brand fonts. Text shown before
/// they arrive is re-laid out in Sora/Inter as soon as they load.
const Duration _fontWait = Duration(seconds: 3);
