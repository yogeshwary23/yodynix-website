/// One slide of the homepage hero slider (see `hero_slider.dart`).
class HeroSlide {
  const HeroSlide({
    required this.eyebrow,
    required this.headlineLead,
    required this.headlineAccent,
    required this.description,
    required this.imageName,
    required this.imageLabel,
  });

  final String eyebrow;

  /// The headline's plain part, then the part set in champagne gold.
  final String headlineLead;
  final String headlineAccent;
  final String description;
  /// File name (without extension) in `assets/images/hero_slides/`.
  final String imageName;

  /// What the artwork shows, for assistive technology.
  final String imageLabel;

  /// Widescreen photo composition (1920x520), used on desktop.
  String get wideImage => 'assets/images/hero_slides/$imageName.webp';

  /// Photo composition for phones and tablets (1000x640), shown above the copy.
  String get tallImage => 'assets/images/hero_slides/${imageName}_m.webp';
}

const List<HeroSlide> heroSlides = [
  HeroSlide(
    eyebrow: 'YODYNIX Digital Technology',
    headlineLead: 'Technology That Moves Your Business',
    headlineAccent: 'Forward.',
    description: 'We design and develop digital experiences, intelligent software and business solutions that help brands grow.',
    imageName: 'brand',
    imageLabel: 'A team of colleagues talking at a desk in a bright, modern office.',
  ),
  HeroSlide(
    eyebrow: 'Website Development',
    headlineLead: 'Websites That Make a',
    headlineAccent: 'Statement.',
    description: 'Fast, responsive, search-ready websites designed around your brand and built to turn visitors into customers.',
    imageName: 'website',
    imageLabel: 'A web designer working on a website layout at a desk with a monitor and laptop.',
  ),
  HeroSlide(
    eyebrow: 'Mobile App Development',
    headlineLead: 'Mobile Apps People Love',
    headlineAccent: 'to Use.',
    description: 'Android and iOS apps with refined design, smooth performance and the features your customers expect.',
    imageName: 'mobile',
    imageLabel: 'A hand holding a smartphone that shows a modern analytics app.',
  ),
  HeroSlide(
    eyebrow: 'Custom Software & ERP',
    headlineLead: 'Software Built Around',
    headlineAccent: 'Your Business.',
    description: 'Custom software and ERP systems that connect your teams, automate operations and give you a clear view of the business.',
    imageName: 'software',
    imageLabel: 'A business analytics dashboard with charts and metrics on a computer screen.',
  ),
  HeroSlide(
    eyebrow: 'E-commerce Development',
    headlineLead: 'Online Stores That',
    headlineAccent: 'Sell.',
    description: 'Premium shopping experiences with smooth checkout and the tools to manage products, orders and growth.',
    imageName: 'ecommerce',
    imageLabel: 'An online shop owner checking a parcel with her phone, with a laptop and boxes beside her.',
  ),
  HeroSlide(
    eyebrow: 'AI Solutions & Chatbots',
    headlineLead: 'Intelligence That',
    headlineAccent: 'Works for You.',
    description: 'AI assistants and chatbots that answer customers, qualify enquiries and take repetitive work off your team.',
    imageName: 'ai',
    imageLabel: 'An engineer working on a laptop beside robotic and automation hardware.',
  ),
];
