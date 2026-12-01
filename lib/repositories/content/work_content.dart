import 'package:flutter/material.dart';

import '../../core/routing/app_routes.dart';

/// Where a project stands. Every project on the Portfolio says which of these
/// it is, so a YODYNIX demo is never mistaken for a client delivery.
enum ProjectStatus {
  /// Delivered to the client and in use.
  completed('Completed'),

  /// Built for a client and published as a preview, not yet in full use.
  inProgress('In Progress'),

  /// A YODYNIX product demo, not client work.
  demo('Demo');

  const ProjectStatus(this.label);

  final String label;
}

/// The longer story of a client project, shown on its own page at
/// `/portfolio/<slug>`. It records only what was built and what the
/// delivered product shows: no invented results or testimonials.
class WorkCaseStudy {
  const WorkCaseStudy({required this.overview, required this.scope, required this.serviceIds});

  /// Overview paragraphs.
  final List<String> overview;

  /// What was built, one item per line.
  final List<String> scope;

  /// Services the project drew on, by `ServiceOffering.id`.
  final List<String> serviceIds;
}

/// One project on the Portfolio.
class WorkProject {
  const WorkProject({
    required this.id,
    required this.name,
    required this.industry,
    required this.industryId,
    required this.category,
    required this.summary,
    required this.features,
    required this.status,
    required this.icon,
    this.location,
    this.image,
    this.url,
    this.route,
    this.caseStudy,
    this.linkNote,
  });

  final String id;
  final String name;

  /// The client's industry, as shown on the card.
  final String industry;

  /// The sector on the Industries page, by `IndustryProfile.id`.
  final String industryId;

  /// What was built, e.g. "Corporate Website".
  final String category;
  final String summary;
  final List<String> features;
  final ProjectStatus status;

  /// Shown in place of a screenshot when [image] is null.
  final IconData icon;
  final String? location;

  /// Full asset path of a screenshot, or null.
  final String? image;

  /// The live site or app, opened in a new tab.
  final String? url;

  /// An in-site page (for YODYNIX demos).
  final String? route;
  final WorkCaseStudy? caseStudy;

  /// Why there is no link, e.g. private software behind a sign-in.
  final String? linkNote;

  /// URL segment of the case study, e.g. `bhairav-group`.
  String get slug => id.replaceAll('_', '-');
  String? get caseStudyRoute => caseStudy == null ? null : AppRoutes.project(slug);

  /// Label for the button that opens [url] or [route].
  String get linkLabel => switch (status) {
    ProjectStatus.completed => 'View Live Website',
    ProjectStatus.inProgress => 'View Preview',
    ProjectStatus.demo => 'Try Live Demo',
  };
}

/// Copy and projects for the Portfolio (`/portfolio`).
class WorkContent {
  WorkContent._();

  static const String eyebrow = 'Portfolio';
  static const String heading = 'Software That Runs Real Businesses';
  static const String lead =
      'Websites, e-commerce and business software we have designed and built for clients across '
      'Maharashtra, alongside healthcare products of our own that you can try live. Every project '
      'is marked Completed, In Progress or Demo.';

  /// Shown first on the homepage.
  static const List<String> featuredIds = ['bhairav_group', 'wable_erp', 'v_sea', 'gopika'];

  static List<WorkProject> get featured => [for (final id in featuredIds) byId(id)!];

  static WorkProject? byId(String id) {
    for (final p in projects) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// The project whose case study is at `/portfolio/<slug>`, if any.
  static WorkProject? caseStudyBySlug(String slug) {
    for (final p in projects) {
      if (p.caseStudy != null && p.slug == slug) return p;
    }
    return null;
  }

  static const List<WorkProject> projects = [
    WorkProject(
      id: 'bhairav_group',
      name: 'Bhairav Group',
      industry: 'Construction & Infrastructure',
      industryId: 'construction',
      location: 'Maharashtra',
      category: 'Corporate Website',
      summary:
          'A premium corporate website for Bhairav Group, a luxury architecture and civil '
          'construction company, led by an interactive 3D home that visitors can orbit.',
      features: ['Interactive 3D home', 'Construction journey', 'Service showcase', 'Project enquiries'],
      status: ProjectStatus.completed,
      icon: Icons.foundation_outlined,
      image: 'assets/images/our_work/bhairav_group.webp',
      url: 'https://www.bhairavgroup.com',
      caseStudy: WorkCaseStudy(
        overview: [
          'Bhairav Group designs and builds luxury homes and premium civil construction across '
          'Maharashtra. Their website needed to feel as considered as the homes they build, and '
          'to explain clearly how a project moves from first survey to handover.',
          'YODYNIX designed and developed a dark, architectural corporate website. It opens on an '
          'interactive 3D home that visitors can turn to the front, left and right, then walks '
          'through the construction journey and the full range of services, ending in a clear '
          'invitation to start a project.',
        ],
        scope: [
          'Hero with an interactive 3D home model and preset views',
          'From Vision to Reality: five construction stages, from site survey to handover',
          'What We Build: residential, commercial, civil, structural, planning and finishing',
          'How We Work: the company\'s approach, stage by stage',
          'Start Your Project enquiry calls to action across the site',
          'Responsive layouts for phones, tablets and desktops',
        ],
        serviceIds: ['website_development', 'ui_ux_design'],
      ),
    ),
    WorkProject(
      id: 'wable_erp',
      name: 'WABLE ERP',
      industry: 'Oil, Gas & Petroleum',
      industryId: 'oilgas',
      category: 'Petroleum Management Software',
      summary:
          'ERP software that runs a petrol pump day to day: fuel sales, credit customer accounts, '
          'shift handovers and reports for the owner.',
      features: ['Sales tracking', 'Credit customers', 'Shift management', 'Reports'],
      status: ProjectStatus.completed,
      icon: Icons.local_gas_station_outlined,
      linkNote: 'Private client software · sign-in required',
      caseStudy: WorkCaseStudy(
        overview: [
          'A fuel station handles cash, credit and shifts around the clock, and small errors in '
          'any of them add up quickly. WABLE ERP brings that daily operation into one system.',
          'Built by YODYNIX for Wable Petroleum, the software records fuel sales, keeps credit '
          'customer accounts, manages shift handovers and gives the owner clear reports. It is '
          'private client software behind a sign-in, so screens are shared on request.',
        ],
        scope: [
          'Fuel sales tracking',
          'Credit customer accounts',
          'Shift management and handovers',
          'Owner reports',
        ],
        serviceIds: ['custom_software_development', 'business_automation'],
      ),
    ),
    WorkProject(
      id: 'v_sea',
      name: 'V-SEA',
      industry: 'Environmental Services',
      industryId: 'professional',
      category: 'Business Website',
      summary:
          'Website for Varsha Sustainable Earth Advisors, an environmental consultancy offering impact '
          'assessment, clearances and compliance, monitoring, and climate and ESG services.',
      features: ['Service pages', 'Enquiry and WhatsApp contact', 'Responsive design'],
      status: ProjectStatus.completed,
      icon: Icons.eco_outlined,
      image: 'assets/images/our_work/v_sea.webp',
      url: 'https://www.v-sea.co.in/',
      caseStudy: WorkCaseStudy(
        overview: [
          'Varsha Sustainable Earth Advisors (V-SEA) helps organisations with environmental impact '
          'assessment, clearances and compliance, environmental monitoring, and climate and ESG work.',
          'YODYNIX built their business website: clear pages for each service, and direct enquiry '
          'and WhatsApp contact, on a responsive layout that works on every device.',
        ],
        scope: [
          'Pages for each environmental service',
          'Enquiry and WhatsApp contact',
          'Responsive design for phones, tablets and desktops',
        ],
        serviceIds: ['website_development'],
      ),
    ),
    WorkProject(
      id: 'gopika',
      name: 'Gopika Jewellery',
      industry: 'Jewellery & Retail',
      industryId: 'retail',
      location: 'Sambhajinagar',
      category: 'E-commerce Website',
      summary:
          'One gram gold mangalsutras and bridal sets to buy, or to rent for an occasion anywhere in '
          'Maharashtra, with a wishlist, cart and shopping assistant.',
      features: ['Buy or rent', 'Rental deposits and tracking', 'English and Marathi', 'Shopping assistant'],
      status: ProjectStatus.inProgress,
      icon: Icons.diamond_outlined,
      image: 'assets/images/our_work/gopika.webp',
      url: 'https://gopika-royal-gold.base44.app',
      caseStudy: WorkCaseStudy(
        overview: [
          'Gopika Jewellery sells one gram gold mangalsutras and bridal sets, and also rents them out '
          'for weddings and occasions anywhere in Maharashtra.',
          'YODYNIX is building their online store, which lets customers buy or rent each piece, '
          'with rental deposits and tracking, a wishlist and cart, a shopping assistant, and the '
          'whole store in English and Marathi. It is published as a client preview.',
        ],
        scope: [
          'Product catalogue with buy and rent options',
          'Rental deposits and rental tracking',
          'Wishlist and cart',
          'Shopping assistant',
          'English and Marathi',
        ],
        serviceIds: ['ecommerce_development', 'ui_ux_design'],
      ),
    ),
    WorkProject(
      id: 'ekdant',
      name: 'EKDANT Multispeciality Clinic',
      industry: 'Healthcare',
      industryId: 'healthcare',
      location: 'Murti, Baramati',
      category: 'Clinic Website',
      summary:
          'Medical, Ayurveda and dental care under one roof, with a live OPD token display, a symptom '
          'guide that points patients to the right doctor, and appointment booking.',
      features: ['Live OPD token', 'Symptom guide', 'Doctor schedules', 'English and Marathi'],
      status: ProjectStatus.inProgress,
      icon: Icons.local_hospital_outlined,
      image: 'assets/images/our_work/ekdant.webp',
      url: 'https://ekdant-care-link.base44.app',
      caseStudy: WorkCaseStudy(
        overview: [
          'EKDANT Multispeciality Clinic offers medical, Ayurveda and dental care under one roof in '
          'Murti, Baramati.',
          'YODYNIX is building the clinic website: a live OPD token display, a symptom guide that '
          'points patients to the right doctor, doctor schedules and appointment booking, in '
          'English and Marathi. It is published as a client preview.',
        ],
        scope: ['Live OPD token display', 'Symptom guide', 'Doctor schedules', 'Appointment booking', 'English and Marathi'],
        serviceIds: ['website_development'],
      ),
    ),
    WorkProject(
      id: 'clinicdesk_hms',
      name: 'ClinicDesk HMS',
      industry: 'Healthcare',
      industryId: 'healthcare',
      category: 'Hospital Software',
      summary:
          'Our own hospital front-office demo: OPD tokens, a ward bed board for admissions and '
          'discharges, and billing. Try it in your browser.',
      features: ['OPD token queue', 'Ward bed board', 'Billing'],
      status: ProjectStatus.demo,
      icon: Icons.medical_services_outlined,
      image: 'assets/images/our_work/clinicdesk_hms.webp',
      route: '${AppRoutes.demoPrefix}hospital-management',
    ),
    WorkProject(
      id: 'womens_care',
      name: "Women's Care ERP",
      industry: 'Gynecology & Maternity',
      industryId: 'healthcare',
      category: 'Hospital ERP',
      summary:
          'A complete hospital workspace for gynecology, pregnancy and maternity teams, from the first '
          'OPD visit to newborn discharge. Sign in with any demo role to explore it.',
      features: ['Pregnancy and ANC tracking', 'Maternity and newborn', 'Gynecology OPD', '8 staff roles'],
      status: ProjectStatus.demo,
      icon: Icons.pregnant_woman_outlined,
      image: 'assets/images/our_work/womens_care.webp',
      url: 'https://fabulous-peony-04c87d.netlify.app',
    ),
    WorkProject(
      id: 'ivf_care',
      name: 'IVF CARE',
      industry: 'Fertility & Embryology',
      industryId: 'healthcare',
      category: 'Clinic ERP',
      summary:
          'Fertility clinic management: couple files and consultations, the embryology lab from oocyte '
          'to blastocyst, and a cryobank down to each straw. Sign in with any demo role to explore it.',
      features: ['Couple files', 'Embryology lab', 'Cryobank', '9 staff roles'],
      status: ProjectStatus.demo,
      icon: Icons.biotech_outlined,
      image: 'assets/images/our_work/ivf_care.webp',
      url: 'https://stunning-monstera-f24514.netlify.app/',
    ),
  ];
}
