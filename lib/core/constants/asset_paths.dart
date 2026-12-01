/// Asset locations. Section images are referenced by *base path* (no
/// extension): drop a `.webp`, `.jpg`, `.jpeg` or `.png` with that name into
/// the folder and it replaces the built-in illustrated placeholder
/// automatically. See `assets/images/IMAGE_GUIDE.md`.
class AssetPaths {
  AssetPaths._();

  /// The official YODYNIX mark in its original blue and orange, used unaltered
  /// on every surface. (The recoloured variants in the same folder are no
  /// longer shown.) web/logo.png is the same mark at full resolution.
  static const String logo = 'assets/images/brand/yodynix_logo.png';
  static const String founderPhoto = 'assets/images/team/founder_office.jpg';

  static const String hero = 'assets/images/hero/hero_visual';
  static const String about = 'assets/images/about/about_visual';
  static const String internship = 'assets/images/internship/internship_banner';

  static String service(String id) => 'assets/images/services/$id';

  /// Still renders of the 3D scenes (see `Mobile3DFallback`).
  static String render(String scene) => 'assets/images/renders/$scene';

  /// Sample-project visuals on the service pages.
  static String serviceProject(String id) => 'assets/images/service_projects/$id';

  /// A sample project shown on its 3D device (transparent still).
  static String projectDevice(String id) => 'assets/images/project_devices/$id';

  /// Core pillar card photographs.
  static String pillar(String id) => 'assets/images/pillars/$id';

  /// Pillar detail page photographs, one folder per page.
  static String business(String id) => 'assets/images/business/$id';
  static String technology(String id) => 'assets/images/technology/$id';
  static String internshipCareers(String id) => 'assets/images/internship_careers/$id';

  /// Industries page photographs, named after `IndustryProfile.id`.
  static String industry(String id) => 'assets/images/industries/$id';
}
