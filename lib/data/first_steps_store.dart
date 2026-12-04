import 'package:kibuo/data/database.dart';
import 'package:kibuo/data/preference_store.dart';
import 'package:kibuo/domain/start/first_steps.dart';

/// Where « Pour bien démarrer » stands (PRODUCT, 2 December 2026): its
/// steps, fixed when the first launch ends, those ticked, which stay so,
/// and whether the card left for good. An app that never ended its first
/// launch with this card has none.
class FirstStepsStore {
  FirstStepsStore(KibuoDatabase db) : _prefs = PreferenceStore(db);

  final PreferenceStore _prefs;

  static const _steps = 'first_steps';
  static const _ticked = 'first_steps_ticked';
  static const _gone = 'first_steps_gone';

  /// At « Commencer », the end of the first launch.
  Future<void> start({required bool backupOn}) =>
      _prefs.write(_steps, _names(firstStepsAtStart(backupOn: backupOn)));

  /// The card's steps; none once it left, or if it never was.
  Future<List<FirstStep>> steps() async {
    if (await _prefs.read(_gone) == 'true') return const [];
    return _parse(await _prefs.read(_steps));
  }

  Future<Set<FirstStep>> ticked() async =>
      _parse(await _prefs.read(_ticked)).toSet();

  /// Done: ticked for good, even if what was done is undone later.
  Future<void> tick(Set<FirstStep> steps) async =>
      _prefs.write(_ticked, _names({...await ticked(), ...steps}));

  /// « Masquer », the card seen fully ticked, or a restored app: gone.
  Future<void> end() => _prefs.write(_gone, 'true');

  /// « Annuler », a moment after « Masquer ».
  Future<void> bringBack() => _prefs.write(_gone, 'false');

  static String _names(Iterable<FirstStep> steps) =>
      [for (final s in steps) s.name].join(',');

  static List<FirstStep> _parse(String? names) => [
    for (final name in (names ?? '').split(','))
      ?FirstStep.values.asNameMap()[name],
  ];
}
