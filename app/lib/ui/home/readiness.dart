import '../../data/models.dart';

/// One record most families need written down before an emergency.
class Essential {
  const Essential(this.type, this.title, this.why);

  final String type;
  final String title;
  final String why;
}

/// The essentials behind the "family readiness" ring on the Vault tab.
/// Every family has these, unlike a property or a car, so the ring can
/// reach 100%.
const essentials = [
  Essential(
    'read_first',
    'Write "Read this first"',
    'Who to call and where the originals are',
  ),
  Essential(
    'health_insurance',
    'Add health insurance',
    'Policy number and the cashless helpline',
  ),
  Essential(
    'life_insurance',
    'Add life insurance',
    'Insurer, policy number and nominee',
  ),
  Essential(
    'bank_account',
    'Add your main bank account',
    'Account number, branch and nominee',
  ),
  Essential('id_document', 'Add an ID document', 'Aadhaar, PAN or passport'),
  Essential(
    'contact',
    'Add a trusted contact',
    'A doctor, lawyer, CA or relative to call',
  ),
  Essential(
    'login',
    'Save the family email login',
    'So the family can reset everything else',
  ),
];

class Readiness {
  const Readiness(this.done, this.missing);

  final List<Essential> done;
  final List<Essential> missing;

  int get total => done.length + missing.length;
  double get fraction => total == 0 ? 1 : done.length / total;
  bool get complete => missing.isEmpty;
  Essential? get next => missing.isEmpty ? null : missing.first;
}

Readiness readinessOf(Iterable<VaultItem> items) {
  final have = {for (final i in items) i.type};
  return Readiness(
    [
      for (final e in essentials)
        if (have.contains(e.type)) e,
    ],
    [
      for (final e in essentials)
        if (!have.contains(e.type)) e,
    ],
  );
}

/// The most useful thing to show under an item's title in a list, such as
/// the insurer or the bank. Never a secret.
String? itemSummary(VaultItem item) {
  const keys = [
    'insurer',
    'bank',
    'provider',
    'username',
    'website',
    'vehicle',
    'registration',
    'lender',
    'role',
    'name',
    'owners',
    'holder',
    'holders',
    'address',
  ];
  for (final k in keys) {
    final v = item.fields[k]?.trim() ?? '';
    if (v.isNotEmpty) return v.split('\n').first;
  }
  return null;
}
