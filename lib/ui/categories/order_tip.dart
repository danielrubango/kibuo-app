import 'package:flutter/material.dart';
import 'package:kibuo/data/category_repository.dart';
import 'package:kibuo/l10n/app_localizations.dart';
import 'package:kibuo/ui/categories/category_labels.dart';
import 'package:kibuo/ui/kit/buttons.dart';
import 'package:kibuo/ui/kit/page_veil.dart';
import 'package:kibuo/ui/theme/kibuo_colors.dart';
import 'package:kibuo/ui/theme/kibuo_theme.dart';

/// The long press of Plus › Catégories, shown once, on the first visit
/// (canvas OrdreAstuce; DIRECTION, « Ranger les catégories »): under the
/// veil, a small list where Courses is held, goes up past Transport and
/// comes back down, in a loop of 3.2 s; still, lifted, for those who asked
/// the phone for less motion. « Compris » or a touch beside it ends it.
class OrderTip extends StatefulWidget {
  const OrderTip({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<OrderTip> createState() => _OrderTipState();
}

class _OrderTipState extends State<OrderTip>
    with SingleTickerProviderStateMixin {
  late final _loop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (MediaQuery.disableAnimationsOf(context)) {
        _loop.value = .3;
      } else {
        _loop.repeat();
      }
    });
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    // Above the page's Scaffold: its texts need a Material of their own.
    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          Positioned.fill(child: PageVeil(onTap: widget.onDone)),
          Positioned(
            left: 16,
            right: 16,
            bottom: MediaQuery.paddingOf(context).bottom + 96,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: KibuoColors.surface,
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x590E1320),
                    blurRadius: 50,
                    offset: Offset(0, 20),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ExcludeSemantics(child: _HeldList(loop: _loop)),
                  const SizedBox(height: 14),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.categoriesOrderTipTitle,
                          style: KibuoType.cardTitle,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l.categoriesOrderTipText,
                          style: KibuoType.body.copyWith(
                            color: KibuoColors.inkSecondary,
                            height: 20 / 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  KibuoButton(
                    label: l.plusHoldTipDone,
                    onPressed: widget.onDone,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Repas, Transport and Courses; Courses held, lifted, slid up past
/// Transport, then back.
class _HeldList extends StatelessWidget {
  const _HeldList({required this.loop});

  final Animation<double> loop;

  static const _row = 44.0;

  static double _ease(double x) => Curves.easeInOut.transform(x.clamp(0, 1));

  /// How far Courses has gone up, from 0 to 1.
  static double _up(double t) {
    if (t < .12) return 0;
    if (t < .36) return _ease((t - .12) / .24);
    if (t < .56) return 1;
    if (t < .80) return 1 - _ease((t - .56) / .24);
    return 0;
  }

  /// How lifted it is, from 0 to 1: lifted while it moves.
  static double _lift(double t) {
    double ramp(double from, double to) =>
        ((t - from) / (to - from)).clamp(0, 1);
    if (t < .36) return ramp(.06, .12);
    if (t < .50) return 1 - ramp(.36, .42);
    if (t < .80) return ramp(.50, .56);
    return 1 - ramp(.80, .86);
  }

  /// The finger: there a little before the line lifts, gone after.
  static double _finger(double t) {
    double ramp(double from, double to) =>
        ((t - from) / (to - from)).clamp(0, 1);
    if (t < .36) return ramp(.04, .10);
    if (t < .48) return 1 - ramp(.36, .42);
    if (t < .80) return ramp(.48, .54);
    return 1 - ramp(.80, .86);
  }

  static CategoryInfo _sample(String key, String icon, CategoryColor color) =>
      CategoryInfo(
        id: key,
        kind: CategoryKind.out,
        icon: icon,
        removed: false,
        key: key,
        color: color,
      );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final food = _sample('food', 'forkKnife', CategoryColor.rose);
    final transport = _sample('transport', 'car', CategoryColor.blue);
    final groceries = _sample(
      'groceries',
      'shoppingCart',
      CategoryColor.apricot,
    );
    Widget line(CategoryInfo c) => SizedBox(
      height: _row,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Row(
          children: [
            CategoryTile(category: c, size: 24, colored: true),
            const SizedBox(width: 8),
            Text(
              categoryName(l, c),
              style: KibuoType.body.copyWith(fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 190,
        color: KibuoColors.background,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 34),
        child: AnimatedBuilder(
          animation: loop,
          builder: (context, _) {
            final t = loop.value;
            final up = _up(t) * _row;
            final lift = _lift(t);
            return Container(
              height: _row * 3 + 8,
              decoration: BoxDecoration(
                color: KibuoColors.surface,
                borderRadius: BorderRadius.circular(KibuoTheme.radiusTile),
              ),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(left: 0, right: 0, top: 4, child: line(food)),
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 4 + _row + up,
                    child: line(transport),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 4 + 2 * _row - up,
                    child: Transform.scale(
                      scale: 1 + .04 * lift,
                      child: Container(
                        decoration: BoxDecoration(
                          // Raised like the bottom bar at night (SYSTEM).
                          color: lift > 0
                              ? KibuoColors.bar
                              : KibuoColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: KibuoColors.isNight && lift > 0
                              ? Border.all(color: KibuoColors.barEdge)
                              : null,
                          boxShadow: [
                            BoxShadow(
                              color:
                                  (KibuoColors.isNight
                                          ? KibuoColors.bottomBarShadow
                                          : const Color(0x380E1320))
                                      .withValues(alpha: .22 * lift),
                              blurRadius: 24,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: line(groceries),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 110,
                    top: 4 + 2 * _row - up + (_row - 40) / 2,
                    child: Opacity(
                      opacity: _finger(t),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: KibuoColors.ink.withValues(alpha: .18),
                          border: Border.all(
                            color: KibuoColors.surface.withValues(alpha: .85),
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
