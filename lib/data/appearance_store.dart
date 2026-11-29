import 'package:kibuo/data/key_vault.dart';
import 'package:kibuo/domain/appearance.dart';

/// Keeps Réglages › Apparence on this phone only (PRODUCT: Thème sombre):
/// in its vault, never in the database, so no backup carries it.
class AppearanceStore {
  const AppearanceStore(this._vault);

  final KeyVault _vault;

  static const _key = 'appearance';

  /// The choice made on this phone; « Comme le téléphone » when none was,
  /// or when the vault cannot be read.
  Future<Appearance> read() async {
    try {
      return Appearance.values.asNameMap()[await _vault.read(_key)] ??
          Appearance.system;
    } on Exception {
      return Appearance.system;
    }
  }

  Future<void> write(Appearance choice) => _vault.write(_key, choice.name);
}
