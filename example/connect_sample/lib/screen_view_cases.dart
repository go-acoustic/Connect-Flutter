/// The Screen Views cases, as in the test repo's `ScreenViewCases.java` and
/// React Native's `screenViewCases.ts`: ids, names and the way each is sent
/// are byte-identical to both.
library;

/// How a case reaches the SDK: by opening its own screen, by the direct
/// screenview call, or both.
enum CaseVia { nav, direct, both }

class ScreenViewCase {
  const ScreenViewCase(this.id, this.label, this.name, this.via);

  /// Also the suffix of the case's button ids.
  final String id;
  final String label;

  /// The exact screen name the case logs; null on purpose for one case.
  final String? name;
  final CaseVia via;

  bool get navigable => via != CaseVia.direct;
  bool get direct => via != CaseVia.nav;
}

/// The referrer the direct buttons send.
const String directReferrer = 'Screen View Diagnostics';

/// "Lot 4815 " repeated and cut to 300 characters.
final String longName = ('Lot 4815 ' * 34).substring(0, 300);

final List<ScreenViewCase> allCases = [
  const ScreenViewCase('catalog', 'Catalog', 'Catalog', CaseVia.nav),
  const ScreenViewCase(
    'product_details',
    'Product Details',
    'Product Details',
    CaseVia.nav,
  ),
  const ScreenViewCase(
    'bid_confirmation',
    'Bid Confirmation',
    'Bid Confirmation',
    CaseVia.nav,
  ),
  const ScreenViewCase('checkout', 'Checkout', 'Checkout', CaseVia.nav),
  const ScreenViewCase(
    'reserved_chars',
    'URL-reserved characters',
    'Order #4815 & Refund?ref=a/b',
    CaseVia.both,
  ),
  const ScreenViewCase(
    'non_ascii',
    'Non-ASCII + emoji',
    'Płatności ✓ 🛒',
    CaseVia.both,
  ),
  ScreenViewCase('long', '300-character name', longName, CaseVia.both),
  const ScreenViewCase(
    'url_shaped',
    'Already URL-shaped',
    'https://app.example.com/looks-like-a-url',
    CaseVia.both,
  ),
  const ScreenViewCase('whitespace', 'Whitespace only', '   ', CaseVia.both),
  const ScreenViewCase('empty', 'Empty name', '', CaseVia.direct),
  const ScreenViewCase('null', 'Null name', null, CaseVia.direct),
];

final List<ScreenViewCase> navCases = [
  for (final c in allCases)
    if (c.navigable) c,
];

final List<ScreenViewCase> directCases = [
  for (final c in allCases)
    if (c.direct) c,
];

/// The case the quick-visit button opens.
ScreenViewCase get quickVisitCase => navCases.first;

/// The case a case screen pushes next: the first navigable case that is not
/// [after].
ScreenViewCase nextCase(ScreenViewCase after) =>
    navCases.firstWhere((c) => c.id != after.id);

/// [name] shown so that a blank or null name is visible.
String describeName(String? name) {
  if (name == null) {
    return '(null)';
  }
  if (name.isEmpty) {
    return '(empty string)';
  }
  if (name.trim().isEmpty) {
    return '(whitespace ×${name.length})';
  }
  if (name.length > 48) {
    return '${name.substring(0, 45)}… (${name.length} chars)';
  }
  return name;
}
