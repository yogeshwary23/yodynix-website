/// Privacy Policy and Terms & Conditions text for the legal pages.
///
/// Written for an Indian business under the Digital Personal Data Protection
/// Act, 2023 and the Information Technology Act, 2000. Have it reviewed by a
/// lawyer before relying on it, and update [lastUpdated] with every change.
class LegalSection {
  const LegalSection(this.heading, this.paragraphs);

  final String heading;

  /// Paragraphs; a line starting with "• " is shown as a bullet.
  final List<String> paragraphs;
}

class LegalDocument {
  const LegalDocument({required this.title, required this.description, required this.intro, required this.sections});

  final String title;
  final String description;
  final String intro;
  final List<LegalSection> sections;
}

class LegalContent {
  LegalContent._();

  static const String lastUpdated = '1 December 2026';

  static LegalDocument? byTitle(String title) => switch (title) {
    'Privacy Policy' => privacy,
    'Terms & Conditions' => terms,
    _ => null,
  };

  static const LegalDocument privacy = LegalDocument(
    title: 'Privacy Policy',
    description: 'How YODYNIX collects, uses and protects personal data submitted through yodynix.it.com, and how to exercise your rights.',
    intro:
        'YODYNIX ("we", "us"), Yashada Supreme, 8th Floor, Office No. 802, Moshi, Pune – 412105, Maharashtra, India, '
        'operates www.yodynix.it.com. This policy explains what personal data we collect through the website, why we '
        'collect it and the choices you have. It is written in line with the Digital Personal Data Protection Act, 2023 '
        'and the Information Technology Act, 2000.',
    sections: [
      LegalSection('1. Information we collect', [
        '• Project enquiries: your name, business name (optional), email address, mobile number, the service you are interested in, your budget range (optional), your project description and your preferred contact method.',
        '• Job and internship applications: your name, contact details, the position, your message and the résumé you upload, together with any details it contains.',
        '• Usage information: pages visited, buttons used, approximate location (city or country), device and browser type and how you reached the site, collected through Google Analytics and Cloudflare Web Analytics.',
        '• Technical information: your IP address and request details, which our hosting provider processes to deliver the site securely and to block spam and abuse.',
        'We do not ask for payment details, government ID numbers or other sensitive information through the website.',
      ]),
      LegalSection('2. How we use your information', [
        '• To reply to your enquiry, prepare proposals and deliver the services you ask for.',
        '• To review job and internship applications and contact candidates.',
        '• To understand how visitors use the website and improve it.',
        '• To keep the website secure, prevent spam and meet legal obligations.',
        'We use enquiry and application details only for the purpose you submitted them. We do not sell your personal data and do not use it for advertising by third parties.',
      ]),
      LegalSection('3. Consent', [
        'By submitting a form you consent to us processing the details you provide for the purposes above. You can withdraw your consent at any time by writing to us; this does not affect processing already carried out.',
      ]),
      LegalSection('4. Service providers', [
        'We share data only with providers that help us run the website, under their own privacy and security terms:',
        '• Cloudflare – hosting, security, form processing and storage of job applications.',
        '• Our email provider – delivery of enquiry and application emails to our team.',
        '• Google Analytics – website usage statistics.',
        'Some of these providers may process data outside India. We may also disclose information where required by law or to protect our rights.',
      ]),
      LegalSection('5. Cookies and analytics', [
        'Google Analytics uses cookies to tell visits apart and measure how the site is used. You can block or delete cookies in your browser settings, or install the Google Analytics opt-out browser add-on. The website works without these cookies.',
      ]),
      LegalSection('6. How long we keep data', [
        'We keep enquiries for as long as needed to respond and, if you become a client, for the duration of the engagement and any period required by law. Job applications are kept for up to 12 months for current and future openings, unless you ask us to delete them sooner. Analytics data is kept according to the retention setting of our Google Analytics account.',
      ]),
      LegalSection('7. Security', [
        'The website is served over HTTPS, and stored data is protected with access controls. No method of transmission or storage is completely secure, but we take reasonable steps to protect your information.',
      ]),
      LegalSection('8. Your rights', [
        'You may ask us to give you a summary of the personal data we hold about you, correct or complete it, delete it, or withdraw your consent. You may also nominate another person to exercise these rights on your behalf. To make a request, email hr@yodynix.it.com; we will respond within a reasonable time.',
      ]),
      LegalSection('9. Grievances', [
        'For any concern about how we handle your personal data, contact our Grievance Officer at hr@yodynix.it.com or +91 97661 82320, or write to the address above. If you are not satisfied with our response, you may approach the Data Protection Board of India.',
      ]),
      LegalSection('10. Children', [
        'The website is not directed at children under 18. Internship applicants under 18 should apply with the consent of a parent or guardian.',
      ]),
      LegalSection('11. Changes to this policy', [
        'We may update this policy from time to time. The date at the top of this page shows when it last changed.',
      ]),
    ],
  );

  static const LegalDocument terms = LegalDocument(
    title: 'Terms & Conditions',
    description: 'Terms of use for the YODYNIX website, yodynix.it.com: content, demos, enquiries, applications and liability.',
    intro:
        'These terms apply to your use of www.yodynix.it.com, operated by YODYNIX, Moshi, Pune, Maharashtra, India. '
        'By using the website you agree to them. If you do not agree, please do not use the website.',
    sections: [
      LegalSection('1. Use of the website', [
        'You may browse the website and contact us for lawful purposes. You must not misuse it, including by attempting to gain unauthorised access, interfering with its operation, submitting false or misleading information, or sending spam or harmful files through its forms.',
      ]),
      LegalSection('2. Information on the website', [
        'The content is provided for general information about our services. We try to keep it accurate and current, but we do not guarantee that it is complete or free of errors, and we may change it at any time without notice.',
      ]),
      LegalSection('3. Portfolio, demos and concepts', [
        'Projects on the website are labelled Completed, In Progress or Demo. Demo and concept projects are created by YODYNIX to show our capabilities; they are not client work, and any business names, people or data in them are fictional. Interactive demos are for evaluation only and must not be used to store real personal or business data.',
      ]),
      LegalSection('4. Enquiries, quotations and services', [
        'Submitting an enquiry does not create a contract. Any project, price, timeline or deliverable is agreed separately in a written proposal or agreement, which will govern that work.',
      ]),
      LegalSection('5. Careers and internships', [
        'Submitting an application does not guarantee an interview, offer or internship. Please make sure the information you provide is accurate. We handle application data as described in our Privacy Policy.',
      ]),
      LegalSection('6. Intellectual property', [
        'The YODYNIX name, logo, design, text, images, 3D scenes and code of this website belong to YODYNIX or its licensors. You may not copy, reproduce or reuse them without our written permission, except for personal, non-commercial viewing.',
      ]),
      LegalSection('7. Third-party links', [
        'The website links to other sites, such as social media pages and live client websites. We are not responsible for their content, policies or availability.',
      ]),
      LegalSection('8. Limitation of liability', [
        'The website is provided "as is". To the extent permitted by law, YODYNIX is not liable for any loss or damage arising from your use of the website or reliance on its content, including interruptions, errors or viruses beyond our reasonable control.',
      ]),
      LegalSection('9. Governing law', [
        'These terms are governed by the laws of India. Courts in Pune, Maharashtra have exclusive jurisdiction over any dispute arising from them.',
      ]),
      LegalSection('10. Changes and contact', [
        'We may update these terms from time to time; the date at the top of this page shows the latest version. Questions can be sent to hr@yodynix.it.com or +91 97661 82320.',
      ]),
    ],
  );
}
