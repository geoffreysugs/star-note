import '../../core/plan/tonight_plan.dart';

/// `ngc 0224` and `NGC224` compare equal, as do `Orion Nebula` and
/// `orion nebula`.
String _key(String s) => s
    .toUpperCase()
    .replaceAll(RegExp(r'[\s\-_]+'), '')
    .replaceAllMapped(
      RegExp(r'^(M|NGC|IC|C)0+(?=\d)'),
      (Match m) => m.group(1)!,
    );

/// Whether [name] is one of the designations or names of [c].
bool candidateMatches(CatalogCandidate c, String name) {
  final String wanted = _key(name);
  if (wanted.isEmpty) return false;
  return <String?>[
    c.designation,
    c.secondaryDesignation,
    c.englishName,
    c.chineseName,
    c.messierNumber == null ? null : 'M${c.messierNumber}',
    c.caldwellNumber == null ? null : 'C${c.caldwellNumber}',
    c.solarSystemBody?.name,
  ].any((String? s) => s != null && _key(s) == wanted);
}

PlannedTarget? findNamedTarget(List<PlannedTarget> targets, String name) {
  for (final PlannedTarget t in targets) {
    if (candidateMatches(t.candidate, name)) return t;
  }
  return null;
}
