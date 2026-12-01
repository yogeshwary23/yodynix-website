import 'package:flutter/material.dart';

import '../../core/constants/asset_paths.dart';

/// One sector on the Industries page.
class IndustryProfile {
  const IndustryProfile({
    required this.id,
    required this.name,
    required this.icon,
    required this.intro,
    required this.summary,
    required this.solutions,
    required this.serviceIds,
    required this.scene,
    required this.sceneLabel,
    required this.photoAlt,
    this.workIds = const [],
  });

  /// The photograph's file name in `assets/images/industries/`, and the
  /// sector's link on the Industries page (`/industries?sector=<id>`).
  final String id;
  final String name;
  final IconData icon;

  /// One line for menus and preview cards.
  final String intro;
  final String summary;
  final List<String> solutions;

  /// Services most relevant to the sector, by `ServiceOffering.id`.
  final List<String> serviceIds;

  /// The `industries` 3D scene variant (and its still render) set into the
  /// photograph. Sectors with related subjects share an arrangement.
  final String scene;

  /// Describes the 3D arrangement for screen readers.
  final String sceneLabel;
  final String photoAlt;

  /// Portfolio projects in this sector, by `WorkProject.id`.
  final List<String> workIds;

  String get photo => AssetPaths.industry(id);
}

/// Copy for the Industries page and the Industries We Serve previews. The
/// solution lists describe the kinds of systems YODYNIX builds for each
/// sector; delivered work is linked only through [IndustryProfile.workIds].
class IndustriesContent {
  IndustriesContent._();

  static const String eyebrow = 'Industries We Serve';
  static const String heading = 'Technology That Understands Your Industry.';
  static const String headingHighlight = 'Understands Your Industry.';
  static const String lead =
      'Every industry has unique challenges. YODYNIX combines modern technology, intelligent '
      'automation and thoughtful digital experiences to help businesses simplify operations, '
      'improve customer experiences and build for the future.';

  /// The hero's 3D: the eight sectors linked around one hub.
  static const String networkSceneLabel =
      'Eight small gold, platinum and glass emblems, one for each industry, orbiting a '
      'liquid-gold hub and linked to it by fine gold lines carrying points of light.';

  static IndustryProfile? byId(String? id) {
    for (final i in industries) {
      if (i.id == id) return i;
    }
    return null;
  }

  static const List<IndustryProfile> industries = [
    IndustryProfile(
      id: 'construction',
      name: 'Construction & Infrastructure',
      icon: Icons.foundation_outlined,
      intro: 'Corporate websites, project showcases and site coordination tools for builders.',
      summary:
          'Construction and infrastructure companies win work on reputation. We build websites '
          'that present projects and capabilities with confidence, and practical tools that keep '
          'enquiries, sites and teams coordinated.',
      solutions: [
        'Corporate and project showcase websites',
        'Lead and enquiry management',
        'Site progress and project dashboards',
        'Material and vendor tracking',
        'Client update portals',
      ],
      serviceIds: ['website_development', 'custom_software_development', 'ui_ux_design'],
      scene: 'realestate',
      sceneLabel: 'Glass and chrome towers on a porcelain site plan, one capped in gold.',
      photoAlt: 'The steel frame of a new building rising beside tower cranes.',
      workIds: ['bhairav_group'],
    ),
    IndustryProfile(
      id: 'oilgas',
      name: 'Oil, Gas & Petroleum',
      icon: Icons.local_gas_station_outlined,
      intro: 'Fuel station ERP, stock, shift and sales reporting for petroleum businesses.',
      summary:
          'Support oil, gas and petroleum businesses with digital tools that improve operational '
          'visibility, workforce coordination and day-to-day control of sales and stock.',
      solutions: [
        'Fuel station management systems',
        'Inventory and stock management',
        'Employee and shift management',
        'Credit customer accounts',
        'Sales and operational reporting',
      ],
      serviceIds: ['custom_software_development', 'business_automation', 'mobile_app_development'],
      scene: 'oilgas',
      sceneLabel: 'A chrome refinery column and gold-banded storage tanks beside a liquid-gold drop.',
      photoAlt: 'An oil refinery with storage tanks and pipework under a warm golden sky.',
      workIds: ['wable_erp'],
    ),
    IndustryProfile(
      id: 'retail',
      name: 'Jewellery & Retail',
      icon: Icons.diamond_outlined,
      intro: 'Online stores, catalogues and rental journeys for jewellers and retailers.',
      summary:
          'Jewellers and retailers sell on trust and presentation. We create online stores and '
          'catalogues that show products beautifully, and back-office tools that keep stock, '
          'orders and customers organised.',
      solutions: [
        'E-commerce stores and product catalogues',
        'Buy, rent and booking journeys',
        'Inventory and order management',
        'Customer and wishlist management',
        'Marketing campaigns and promotions',
      ],
      serviceIds: ['ecommerce_development', 'website_development', 'digital_marketing'],
      scene: 'ecommerce',
      sceneLabel: 'A champagne-gold shopping bag with platinum handles beside a glass gift box tied in gold.',
      photoAlt: 'A rose-gold bracelet set with small stones on a soft pink background.',
      workIds: ['gopika'],
    ),
    IndustryProfile(
      id: 'healthcare',
      name: 'Healthcare & Pharmaceuticals',
      icon: Icons.local_hospital_outlined,
      intro: 'Clinic websites, hospital ERP and patient workflows for care providers.',
      summary:
          'Help hospitals, clinics and pharmaceutical businesses simplify patient interactions '
          'and everyday administration through practical, secure digital systems.',
      solutions: [
        'Clinic and hospital websites',
        'Hospital and clinic ERP',
        'Appointment and OPD token systems',
        'Patient enquiry management',
        'Pharmacy and stock tracking',
      ],
      serviceIds: ['website_development', 'custom_software_development', 'business_automation'],
      scene: 'healthcare',
      sceneLabel: 'A glass capsule filled with liquid gold beside a polished platinum cross.',
      photoAlt: 'A doctor working at a computer in a bright, modern clinic office.',
      workIds: ['ekdant', 'clinicdesk_hms', 'womens_care', 'ivf_care'],
    ),
    IndustryProfile(
      id: 'manufacturing',
      name: 'Manufacturing & Industrial',
      icon: Icons.precision_manufacturing_outlined,
      intro: 'Production, inventory and dispatch systems for factories and workshops.',
      summary:
          'Manufacturers run on accurate numbers. We build systems that track production, '
          'inventory and dispatch, so owners and supervisors see what is happening on the floor '
          'without chasing spreadsheets.',
      solutions: [
        'Production and job tracking',
        'Inventory and raw material management',
        'Order and dispatch management',
        'Quality and maintenance logs',
        'Management dashboards and reports',
      ],
      serviceIds: ['custom_software_development', 'business_automation', 'mobile_app_development'],
      scene: 'logistics',
      sceneLabel: 'Stacked champagne-gold and glass crates beside a platinum delivery van on a porcelain route.',
      photoAlt: 'A worker cutting metal with a grinder, sending a shower of orange sparks.',
    ),
    IndustryProfile(
      id: 'professional',
      name: 'Professional Services',
      icon: Icons.business_center_outlined,
      intro: 'Credible websites, client portals and workflow tools for consultancies.',
      summary:
          'Consultancies, advisors and firms are judged on expertise. We build credible websites '
          'that explain your services clearly, and tools that make client onboarding, enquiries '
          'and follow-ups effortless.',
      solutions: [
        'Professional service websites',
        'Client onboarding and enquiry workflows',
        'Client portals and document sharing',
        'CRM and follow-up automation',
        'Reporting dashboards',
      ],
      serviceIds: ['website_development', 'custom_software_development', 'business_automation'],
      scene: 'finance',
      sceneLabel: 'Stacks of gold coins beside rising glass bars and a floating chrome ring.',
      photoAlt: 'A modern office building lobby with marble floors and a reception desk.',
      workIds: ['v_sea'],
    ),
    IndustryProfile(
      id: 'education',
      name: 'Education & Training',
      icon: Icons.school_outlined,
      intro: 'Learning platforms, registrations and student systems for institutes.',
      summary:
          'Make learning and training more accessible through engaging digital platforms and '
          'structured management systems.',
      solutions: [
        'Educational websites',
        'Learning management platforms',
        'Student management systems',
        'Online registration',
        'Training and course portals',
      ],
      serviceIds: ['website_development', 'custom_software_development', 'mobile_app_development'],
      scene: 'education',
      sceneLabel: 'A stack of porcelain, gold and charcoal books beneath a graduation cap with a gold tassel.',
      photoAlt: 'A training session in a modern classroom, with learners facing a presentation screen.',
    ),
    IndustryProfile(
      id: 'realestate',
      name: 'Real Estate & Property',
      icon: Icons.apartment_outlined,
      intro: 'Property listings, project microsites and lead management for developers.',
      summary:
          'Give developers, agents and property managers better digital tools to present '
          'properties, capture serious enquiries and follow every lead through to a site visit.',
      solutions: [
        'Real estate and project websites',
        'Property listing platforms',
        'Lead and site-visit management',
        'Virtual tours and brochures',
        'Tenant and property management',
      ],
      serviceIds: ['website_development', 'digital_marketing', 'custom_software_development'],
      scene: 'realestate',
      sceneLabel: 'Glass and chrome towers on a porcelain site plan, one capped in gold.',
      photoAlt: 'A modern two-storey home with large lit windows and a lawn at dusk.',
    ),
  ];
}
