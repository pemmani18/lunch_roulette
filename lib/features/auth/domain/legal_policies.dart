class LegalPolicy {
  const LegalPolicy({
    required this.key,
    required this.title,
    required this.version,
    required this.summary,
    required this.content,
  });

  final String key;
  final String title;
  final String version;
  final String summary;
  final String content;
}

abstract final class LegalPolicies {
  static const documents = <LegalPolicy>[
    LegalPolicy(
      key: 'privacy_policy',
      title: 'Privacy policy',
      version: '1.0',
      summary: 'What account and poll information the app uses.',
      content: '''
Lunch Roulette uses your email address to create and secure your account. It stores the display name you provide, polls you create or join, your restaurant choices, and in-app notification status so the service can run polls and show your activity.

Poll creators and participants can see poll details, restaurant options, and aggregate vote results. Your email address is not shown to other poll participants. Anyone with a poll invite code can access that poll and its results, so share codes only with people you intend to invite.

The app does not currently sell personal information, serve targeted advertising, or collect payment details. Data is processed by the service providers needed to operate authentication, database, image storage, and hosting. Those providers may process data under their own privacy terms.

Information is retained while needed to provide the service. Deleting your account removes account-linked records where technically and legally possible; poll content may also be removed when its creator deletes the poll. Backups and records that must be retained by law may take longer to expire.

Where applicable, information is processed to provide the service you request, protect accounts and service integrity, and meet legal obligations. Depending on your location, you may have rights to access, correct, delete, export, restrict, or object to certain processing. Contact the publisher for a request or complaint. Lunch Roulette does not sell personal information or share it for cross-context behavioural advertising.

The app's publisher is Anjaneyulu (Sai) Pemmani. For privacy requests or complaints, email pemmani18@gmail.com. This policy may be updated; the app will show the new version and ask you to accept it before continuing.
''',
    ),
    LegalPolicy(
      key: 'terms_of_use',
      title: 'Terms of use',
      version: '1.0',
      summary: 'Rules for using accounts, polls, and the service.',
      content: '''
By creating an account or using Lunch Roulette, you agree to these Terms of Use and the other policies shown in the app. You must provide accurate account information, keep your sign-in credentials secure, and use only accounts you are authorized to control.

You retain rights to content you submit. You give the service permission to host, display, and process that content as needed to provide polls to you and their participants. Do not submit content that infringes another person's rights or that you do not have permission to share.

The service is provided to help groups choose a place to eat. Poll results are based on participant votes and are not a guarantee of availability, quality, safety, or suitability of any restaurant. The app is currently free and does not offer paid subscriptions or in-app purchases.

We may suspend access for abuse, security, legal compliance, or serious violations of these terms. You may stop using the service and request account deletion at any time. We may change or discontinue features; material policy changes will be presented for acceptance before you continue using the app.

Nothing in these terms removes consumer rights that cannot be limited under the laws that apply to you. The publisher is Anjaneyulu (Sai) Pemmani. These terms are intended to be governed by the laws of India, with the courts of Andhra Pradesh as the venue, subject to mandatory consumer protections. Please have this jurisdiction wording reviewed before launch.
''',
    ),
    LegalPolicy(
      key: 'community_guidelines',
      title: 'Community guidelines',
      version: '1.0',
      summary: 'Keep poll participation respectful and safe.',
      content: '''
Treat other participants respectfully. Do not use polls to harass, threaten, discriminate against, impersonate, or target another person. Do not post hateful, sexually exploitative, violent, or otherwise unlawful material in group names, restaurant descriptions, or images.

Do not share another person's private information without their permission. Keep invite codes within the intended group and report misuse to Anjaneyulu (Sai) Pemmani at pemmani18@gmail.com.

The app may remove content or restrict accounts when necessary to protect users, comply with law, or enforce these guidelines. Repeated or serious violations may result in account suspension.
''',
    ),
    LegalPolicy(
      key: 'user_generated_content',
      title: 'User content policy',
      version: '1.0',
      summary: 'Rules for names, descriptions, and uploaded images.',
      content: '''
You are responsible for the group names, restaurant names and descriptions, and images that you add. Only submit content you have permission to share and that is accurate to the best of your knowledge.

Do not upload unlawful, misleading, abusive, hateful, sexually exploitative, threatening, or privacy-invasive content. Do not include personal or sensitive information about another person without their permission. Content must also follow the Community Guidelines and Copyright and Intellectual Property Policy.

The service may store and display your content to people who can access that poll. Poll creators can edit or delete their polls. We may remove content or restrict access when reasonably needed to enforce these policies, respond to a valid rights complaint, protect users, or comply with law. Contact Anjaneyulu (Sai) Pemmani at pemmani18@gmail.com to report abuse.
''',
    ),
    LegalPolicy(
      key: 'acceptable_use',
      title: 'Acceptable use policy',
      version: '1.0',
      summary: 'Prohibited activity and service misuse.',
      content: '''
Use Lunch Roulette only for lawful, personal group meal planning. Do not probe, disrupt, overload, reverse engineer, or attempt unauthorized access to the app, its accounts, storage, or infrastructure. Do not automate sign-ups, scrape personal information, evade access controls, or use another person's credentials.

Do not use the service to facilitate fraud, spam, unlawful discrimination, threats, or other illegal activity. Do not upload malware or content that violates another person's intellectual property, privacy, or publicity rights.

We may investigate reports and restrict activity reasonably believed to violate this policy or threaten the service or its users.
''',
    ),
    LegalPolicy(
      key: 'safety_guidelines',
      title: 'Safety guidelines',
      version: '1.0',
      summary: 'Practical safety when sharing and meeting.',
      content: '''
Only share a poll invite code with the people you want to participate. Invite codes let recipients view poll choices and results. Do not include sensitive personal information in a poll name, restaurant description, or uploaded image.

Use your judgment when meeting others or visiting a restaurant. Confirm opening hours, accessibility, dietary information, and other details directly with the restaurant. Lunch Roulette does not verify restaurant information or arrange in-person meetings.

If someone uses the service to threaten or harass you, stop engaging and contact Anjaneyulu (Sai) Pemmani at pemmani18@gmail.com. Contact local emergency services when there is an immediate danger.
''',
    ),
    LegalPolicy(
      key: 'copyright_and_intellectual_property',
      title: 'Copyright and intellectual property',
      version: '1.0',
      summary: 'Respect rights and report infringing content.',
      content: '''
Respect copyrights, trademarks, privacy, publicity, and other intellectual-property rights. Upload only images and text that you created, are licensed to use, or are otherwise legally permitted to share. Do not use another person's brand or identity in a misleading way.

If you believe content in a poll infringes your rights, contact Anjaneyulu (Sai) Pemmani at pemmani18@gmail.com. Include the content location, identify the right you own or represent, explain the concern, and provide contact details so the report can be reviewed. Do not submit false or misleading complaints.

The publisher may remove or restrict reported content while reviewing a good-faith complaint and may take appropriate action for repeated infringement.
''',
    ),
    LegalPolicy(
      key: 'children_and_age',
      title: 'Children and age notice',
      version: '1.0',
      summary: 'The service is not designed specifically for children.',
      content: '''
Lunch Roulette is a general meal-planning service and is not designed specifically for children. The publisher has not yet set a minimum account age or added an age-verification flow. Do not create an account or provide personal information if you are not permitted to do so under the laws that apply to you; parental authorization may be required in some locations.

If you believe a child has provided personal information without appropriate authorization, contact Anjaneyulu (Sai) Pemmani at pemmani18@gmail.com. The publisher will review the request and take appropriate steps, including deletion where required.
''',
    ),
    LegalPolicy(
      key: 'data_and_account_deletion',
      title: 'Data and account deletion',
      version: '1.0',
      summary: 'How to request account access or deletion.',
      content: '''
You can ask Anjaneyulu (Sai) Pemmani to access, correct, or delete account information by emailing pemmani18@gmail.com. Include the account email address so the request can be verified; never send your password.

Account deletion removes or de-identifies account-linked information where technically and legally possible. Deleting a poll as its creator removes the poll and its associated votes and notifications. Content already copied or shared outside the service cannot be recalled.

Requests may require identity verification. Some information may be retained when required by law, to resolve disputes, or to protect the service and other users.
''',
    ),
    LegalPolicy(
      key: 'tracking_and_cookies',
      title: 'Cookies and tracking notice',
      version: '1.0',
      summary: 'Essential storage and tracking used by the app.',
      content: '''
Lunch Roulette does not currently use advertising cookies, cross-site advertising trackers, or analytics SDKs. The web version and authentication provider may use essential browser storage or similar technologies to keep you signed in, protect sessions, and make the service work.

Blocking essential storage may prevent sign-in or other core features from working. Hosting and service providers may process technical logs needed for security and operation under their own policies. If tracking practices change, this notice will be updated and shown for acceptance where required.
''',
    ),
    LegalPolicy(
      key: 'accessibility',
      title: 'Accessibility statement',
      version: '1.0',
      summary: 'Accessibility support and feedback.',
      content: '''
We aim to make Lunch Roulette usable with assistive technologies, keyboard navigation, readable contrast, and adjustable text where supported by the platform. Some screens or third-party components may not yet meet every accessibility need.

If you encounter an accessibility barrier or need help using a feature, contact Anjaneyulu (Sai) Pemmani at pemmani18@gmail.com and describe the screen and assistive technology involved. We will use the feedback to improve the service.
''',
    ),
    LegalPolicy(
      key: 'payments_and_refunds',
      title: 'Payments and refunds notice',
      version: '1.0',
      summary: 'The app currently has no paid features or subscriptions.',
      content: '''
Lunch Roulette is currently free to use. It does not offer subscriptions, in-app purchases, paid upgrades, or collect payment details, so no refund or cancellation process currently applies.

If paid features are introduced, the applicable prices, subscription terms, cancellation steps, and refund policy will be provided before purchase and this notice will be updated.
''',
    ),
  ];

  static Map<String, String> get versionMap => Map.unmodifiable({
    for (final document in documents) document.key: document.version,
  });
}
