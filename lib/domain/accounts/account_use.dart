import 'package:kibuo/domain/transactions/entry_total.dart';

/// A saved operation as the account choices see it: the account it leaves
/// or reaches, a transfer's other account, its kind and date.
typedef AccountUse = ({
  String account,
  String? to,
  EntryKind kind,
  DateTime at,
});

/// How far back use counts (PRODUCT, 28 November 2026).
const useWindow = Duration(days: 90);

/// [accounts], ids in the order of Comptes, the most used over the 90 days
/// before [now] first; equal use keeps the order of Comptes. A transfer
/// counts for both its accounts.
List<String> orderByUse(
  List<String> accounts,
  Iterable<AccountUse> uses,
  DateTime now,
) {
  final since = now.subtract(useWindow);
  final count = <String, int>{};
  for (final u in uses) {
    if (u.at.isBefore(since) || u.at.isAfter(now)) continue;
    count[u.account] = (count[u.account] ?? 0) + 1;
    if (u.to case final to?) count[to] = (count[to] ?? 0) + 1;
  }
  final rank = {for (final (i, id) in accounts.indexed) id: i};
  return [...accounts]..sort((a, b) {
    final used = (count[b] ?? 0) - (count[a] ?? 0);
    return used != 0 ? used : rank[a]! - rank[b]!;
  });
}

/// The account of the latest operation of [kind] up to [now] (a
/// transfer's: the account it left), among [accounts]; none without one.
String? lastUsed(
  EntryKind kind,
  List<String> accounts,
  Iterable<AccountUse> uses,
  DateTime now,
) {
  final offered = accounts.toSet();
  AccountUse? last;
  for (final u in uses) {
    if (u.kind != kind || u.at.isAfter(now) || !offered.contains(u.account)) {
      continue;
    }
    if (last == null || u.at.isAfter(last.at)) last = u;
  }
  return last?.account;
}
