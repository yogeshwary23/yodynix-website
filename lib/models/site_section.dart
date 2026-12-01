/// Homepage sections and navigation entries in navigation order. Sections
/// with a [navLabel] appear in the navigation bar unless [inNavBar] is false;
/// the others are reachable by scrolling or CTAs. Entries with [hasOwnPage]
/// open a page of their own and are not on the homepage.
enum SiteSection {
  home(navLabel: 'Home'),
  intro,
  about(navLabel: 'About', hasOwnPage: true),
  services(navLabel: 'Services', hasOwnPage: true),
  expertise(navLabel: 'Expertise', hasOwnPage: true),

  /// Listed under About and in the footer rather than in the bar itself.
  careers(navLabel: 'Careers', hasOwnPage: true, inNavBar: false),
  whyChoose,
  contact(navLabel: 'Contact');

  const SiteSection({this.navLabel, this.hasOwnPage = false, this.inNavBar = true});

  final String? navLabel;
  final bool hasOwnPage;
  final bool inNavBar;

  bool get inNavigation => navLabel != null && inNavBar;
  bool get onHomePage => !hasOwnPage;

  static List<SiteSection> get navigation => values.where((s) => s.inNavigation).toList();
}
