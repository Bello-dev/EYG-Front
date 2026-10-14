import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/material_symbols_icons.dart';

import '../../../core/di/current_user_provider.dart';
import '../../shop/model/shop_models.dart';
import '../../shop/providers/shop_provider.dart';
import '../../trainning/model/training_models.dart';
import 'home_neo_styles.dart';
import 'maquette_layout.dart';

/// Overlay plein écran + tiroir bas (`drawer-overlay` / `drawer-card` — Demo.html).
Future<T?> showMaquetteDrawer<T>(
  BuildContext context, {
  required Widget Function(BuildContext context) builder,
  bool barrierDismissible = true,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: 'Fermer',
    barrierColor: const Color(0xFF0A2540).withValues(alpha: 0.55),
    transitionDuration: const Duration(milliseconds: 280),
    pageBuilder: (_, __, ___) => const SizedBox.shrink(),
    transitionBuilder: (ctx, anim, _, __) {
      final slide = CurvedAnimation(parent: anim, curve: const Cubic(0.2, 0.9, 0.3, 1));
      return Align(
        alignment: Alignment.bottomCenter,
        child: SlideTransition(
          position: Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero).animate(slide),
          child: builder(ctx),
        ),
      );
    },
  );
}

class MaquetteDrawerCard extends StatelessWidget {
  const MaquetteDrawerCard({super.key, required this.child, this.maxWidth = MaquetteLayout.shellMaxWidth});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Material(
      color: Colors.transparent,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth, maxHeight: MediaQuery.sizeOf(context).height * 0.9),
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.fromLTRB(16, 14, 16, 16 + bottom),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            border: Border.fromBorderSide(BorderSide(color: Color(0xFFE5EAF2), width: 2)),
            boxShadow: [BoxShadow(color: Color(0xFFC5D0E0), offset: Offset(0, -4))],
          ),
          child: SingleChildScrollView(child: child),
        ),
      ),
    );
  }
}

class MaquetteDrawerHandle extends StatelessWidget {
  const MaquetteDrawerHandle({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 40,
        height: 4,
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(color: const Color(0xFFE2E8F0), borderRadius: BorderRadius.circular(999)),
      ),
    );
  }
}

class MaquetteDrawerIconClose extends StatelessWidget {
  const MaquetteDrawerIconClose({super.key});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: () => Navigator.of(context).pop(),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFE5EAF2), width: 2),
            boxShadow: const [BoxShadow(color: Color(0xFFC5D0E0), offset: Offset(0, 2.5))],
          ),
          child: const Icon(Symbols.close, size: 15, color: Color(0xFF0A2540)),
        ),
      ),
    );
  }
}

class MaquetteDrawerIconBadge extends StatelessWidget {
  const MaquetteDrawerIconBadge({super.key, required this.icon, this.iconColor = const Color(0xFF1758A6), this.background = const Color(0xFFEFF6FF)});

  final IconData icon;
  final Color iconColor;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE5EAF2), width: 2),
        boxShadow: const [BoxShadow(color: Color(0xFFC5D0E0), offset: Offset(0, 2.5))],
      ),
      child: Icon(icon, size: 20, color: iconColor),
    );
  }
}

class MaquetteDrawerInfoBlock extends StatelessWidget {
  const MaquetteDrawerInfoBlock({super.key, required this.title, required this.body, required this.icon, this.iconColor = const Color(0xFF259F4A)});

  final String title;
  final String body;
  final IconData icon;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: iconColor),
              const SizedBox(width: 6),
              Text(title, style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w800, fontSize: 12, color: Color(0xFF0A2540))),
            ],
          ),
          const SizedBox(height: 4),
          Text(body, style: const TextStyle(fontFamily: 'Inter', fontSize: 11, height: 1.4, color: Color(0xFF5B6A70))),
        ],
      ),
    );
  }
}

/// Toast haut d'écran (`#toast` — Demo.html).
void showMaquetteToast(BuildContext context, String message, {IconData icon = Symbols.check_circle, Color iconColor = const Color(0xFFFFB804)}) {
  final overlay = Overlay.of(context);
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (ctx) {
      return _MaquetteToastLayer(
        message: message,
        icon: icon,
        iconColor: iconColor,
        onDone: () => entry.remove(),
      );
    },
  );
  overlay.insert(entry);
}

class _MaquetteToastLayer extends StatefulWidget {
  const _MaquetteToastLayer({required this.message, required this.icon, required this.iconColor, required this.onDone});

  final String message;
  final IconData icon;
  final Color iconColor;
  final VoidCallback onDone;

  @override
  State<_MaquetteToastLayer> createState() => _MaquetteToastLayerState();
}

class _MaquetteToastLayerState extends State<_MaquetteToastLayer> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 320), reverseDuration: const Duration(milliseconds: 220));

  @override
  void initState() {
    super.initState();
    _controller.forward();
    Future<void>.delayed(const Duration(milliseconds: 2600), () async {
      if (!mounted) return;
      await _controller.reverse();
      widget.onDone();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: Padding(
            padding: const EdgeInsets.only(top: 14),
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                final t = Curves.elasticOut.transform(_controller.value);
                return Transform.translate(
                  offset: Offset(0, -160 * (1 - t)),
                  child: Opacity(opacity: _controller.value.clamp(0, 1), child: child),
                );
              },
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.92),
                child: Material(
                  color: const Color(0xFF0A2540),
                  elevation: 8,
                  shadowColor: Colors.black26,
                  borderRadius: BorderRadius.circular(14),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(widget.icon, size: 17, color: widget.iconColor),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            widget.message,
                            style: const TextStyle(fontFamily: 'Inter', fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

ShopItemModel? _findJokerShopItem(List<ShopItemModel> items) {
  for (final item in items) {
    if (!item.isAvailable) continue;
    final label = '${item.name} ${item.description ?? ''}'.toLowerCase();
    if (label.contains('joker') || label.contains('bouclier') || label.contains('série')) return item;
  }
  for (final item in items) {
    if (item.isAvailable && item.price == 50) return item;
  }
  return null;
}

Future<void> showGermsDrawer(BuildContext context, WidgetRef ref, {VoidCallback? onShop}) {
  return showMaquetteDrawer<void>(
    context,
    builder: (ctx) => _GermsDrawerBody(onShop: onShop),
  );
}

class _GermsDrawerBody extends ConsumerStatefulWidget {
  const _GermsDrawerBody({this.onShop});

  final VoidCallback? onShop;

  @override
  ConsumerState<_GermsDrawerBody> createState() => _GermsDrawerBodyState();
}

class _GermsDrawerBodyState extends ConsumerState<_GermsDrawerBody> {
  var _buyingJoker = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      final shop = ref.read(shopProvider);
      if (shop.items.isEmpty) {
        await ref.read(shopProvider.notifier).loadItems();
      }
    });
  }

  Future<void> _buyJoker() async {
    if (_buyingJoker) return;
    setState(() => _buyingJoker = true);
    var items = ref.read(shopProvider).items;
    if (items.isEmpty) {
      await ref.read(shopProvider.notifier).loadItems();
      items = ref.read(shopProvider).items;
    }
    final joker = _findJokerShopItem(items);
    if (joker == null) {
      if (!mounted) return;
      setState(() => _buyingJoker = false);
      if (widget.onShop != null) {
        Navigator.pop(context);
        widget.onShop!();
      } else {
        showMaquetteToast(context, 'Article joker indisponible — ouvrez la boutique.', icon: Symbols.storefront);
      }
      return;
    }
    final ok = await ref.read(shopProvider.notifier).purchaseItem(joker.id);
    if (!mounted) return;
    setState(() => _buyingJoker = false);
    if (ok) {
      ref.invalidate(currentUserProvider);
      Navigator.pop(context);
      showMaquetteToast(context, 'Joker acheté (-${joker.price} Germs)', icon: Symbols.shield);
    } else {
      final err = ref.read(shopProvider).errorMessage;
      showMaquetteToast(context, err ?? 'Achat impossible.', icon: Symbols.error_outline);
    }
  }

  @override
  Widget build(BuildContext context) {
    final joker = _findJokerShopItem(ref.watch(shopProvider).items);
    final priceLabel = joker != null ? '${joker.price} Germs' : 'Indisponible';

    return MaquetteDrawerCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const MaquetteDrawerHandle(),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const MaquetteDrawerIconBadge(icon: Symbols.eco, iconColor: Color(0xFF259F4A), background: Color(0xFFECFDF5)),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Les Germs Omundu', style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w800, fontSize: 16, color: Color(0xFF0A2540))),
                    Text("Votre monnaie d'impact", style: TextStyle(fontFamily: 'Inter', fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF1758A6))),
                  ],
                ),
              ),
              const MaquetteDrawerIconClose(),
            ],
          ),
          const SizedBox(height: 12),
          const MaquetteDrawerInfoBlock(
            icon: Symbols.psychology,
            title: 'Comment en gagnez-vous ?',
            body: 'Vous gagnez des Germs en validant vos leçons, vos examens et vos rapports hebdomadaires. Le montant exact est celui crédité sur votre solde.',
          ),
          const SizedBox(height: 8),
          const MaquetteDrawerInfoBlock(
            icon: Symbols.storefront,
            iconColor: Color(0xFF1758A6),
            title: 'Financement solidaire',
            body: "Grâce aux partenaires d'EYG, les points Germs accumulés débloquent des kits scolaires réels pour les bénéficiaires et des bourses d'urgence.",
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE5EAF2)),
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('1 Joker de Série', style: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w800, fontSize: 11, color: Color(0xFF0A2540))),
                      Text('Sauve votre série en cas de coupure', style: TextStyle(fontFamily: 'Inter', fontSize: 10, color: Color(0xFF5B6A70))),
                    ],
                  ),
                ),
                NeoChip(
                  label: _buyingJoker ? '…' : priceLabel,
                  compact: true,
                  onTap: _buyingJoker ? null : _buyJoker,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          LedgeButton(
            label: 'FERMER',
            icon: Icons.done,
            color: const Color(0xFF1758A6),
            ledge: const Color(0xFF0A3A6E),
            expand: true,
            onPressed: () => Navigator.pop(context),
          ),
          if (widget.onShop != null) ...[
            const SizedBox(height: 8),
            Center(child: TextButton(onPressed: widget.onShop, child: const Text('Voir toute la boutique'))),
          ],
        ],
      ),
    );
  }
}

Future<void> showJokerDrawer(BuildContext context, {required bool available, required VoidCallback onUse}) {
  return showMaquetteDrawer<void>(
    context,
    builder: (ctx) => MaquetteDrawerCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const MaquetteDrawerHandle(),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const MaquetteDrawerIconBadge(icon: Symbols.shield),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Bouclier de Série (Joker)', style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w800, fontSize: 16)),
                    Text(
                      available ? '1 joker actif pour ce mois' : 'Le joker de ce mois est déjà utilisé.',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: available ? const Color(0xFF259F4A) : const Color(0xFF5B6A70),
                      ),
                    ),
                  ],
                ),
              ),
              const MaquetteDrawerIconClose(),
            ],
          ),
          const SizedBox(height: 12),
          const MaquetteDrawerInfoBlock(
            icon: Symbols.shield,
            iconColor: Color(0xFF1758A6),
            title: 'Règle officielle Omundu',
            body: "1 joker gratuit par mois pour couvrir les coupures de réseau ou de téléphone au Cameroun sans briser la régularité de l'accompagnement.",
          ),
          const SizedBox(height: 14),
          if (available)
            LedgeButton(
              label: 'UTILISER LE JOKER',
              expand: true,
              color: const Color(0xFF1758A6),
              ledge: const Color(0xFF0A3A6E),
              onPressed: () {
                Navigator.pop(ctx);
                onUse();
              },
            )
          else
            LedgeButton(
              label: "J'AI COMPRIS",
              expand: true,
              color: const Color(0xFF1758A6),
              ledge: const Color(0xFF0A3A6E),
              onPressed: () => Navigator.pop(ctx),
            ),
        ],
      ),
    ),
  );
}

Future<void> showMaquetteSectionQuizDrawer(
  BuildContext context, {
  required int sectionNum,
  required SectionModel section,
  required int rewardGerms,
  required VoidCallback onStartQuiz,
}) {
  final quiz = section.quiz!;
  final preview = quiz.questions.isNotEmpty ? quiz.questions.first : null;

  return showMaquetteDrawer<void>(
    context,
    builder: (ctx) => MaquetteDrawerCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const MaquetteDrawerHandle(),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Module $sectionNum · ${quiz.quizTypeDisplay.isNotEmpty ? quiz.quizTypeDisplay : 'Évaluation de validation'}',
                  style: const TextStyle(fontFamily: 'Inter', fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 0.4, color: Color(0xFF1758A6)),
                ),
              ),
              const MaquetteDrawerIconClose(),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(color: const Color(0xFFFEF3C7), borderRadius: BorderRadius.circular(999)),
                alignment: Alignment.center,
                child: const Icon(Symbols.lock_open, size: 20, color: Color(0xFFD97706)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Déverrouiller le Coffre du Module $sectionNum',
                  style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w800, fontSize: 16, height: 1.25, color: Color(0xFF0A2540)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Réussissez ce test (score minimal ${quiz.minPassScore}%) pour débloquer le trésor de Germs et ouvrir l\'accès vers le module suivant.',
            style: const TextStyle(fontFamily: 'Inter', fontSize: 12, height: 1.4, color: Color(0xFF5B6A70)),
          ),
          if (preview != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE5EAF2), width: 2),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    preview.questionText,
                    style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w700, fontSize: 11.5, height: 1.35, color: Color(0xFF0A2540)),
                  ),
                  const SizedBox(height: 8),
                  for (final entry in [
                    ('A', preview.optionA),
                    ('B', preview.optionB),
                    if (preview.optionC.isNotEmpty) ('C', preview.optionC),
                    if (preview.optionD.isNotEmpty) ('D', preview.optionD),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE5EAF2)),
                        ),
                        child: Text(
                          '${entry.$1}. ${entry.$2}',
                          style: const TextStyle(fontFamily: 'Inter', fontSize: 11, height: 1.25, color: Color(0xFF0A2540)),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ] else if (quiz.questionCount > 0) ...[
            const SizedBox(height: 12),
            Text(
              '${quiz.questionCount} question${quiz.questionCount > 1 ? 's' : ''} · score minimal ${quiz.minPassScore}%',
              style: const TextStyle(fontFamily: 'Inter', fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF5B6A70)),
            ),
          ],
          const SizedBox(height: 14),
          LedgeButton(
            label: 'VALIDER ET DÉVERROUILLER LE COFFRE',
            icon: Icons.verified,
            expand: true,
            color: const Color(0xFF1758A6),
            ledge: const Color(0xFF0A3A6E),
            onPressed: () {
              Navigator.pop(ctx);
              onStartQuiz();
            },
          ),
          if (rewardGerms > 0)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Center(
                child: Text(
                  '+$rewardGerms Germs si réussite',
                  style: const TextStyle(fontFamily: 'Inter', fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFF92400E)),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

Future<void> showGermsSheet(BuildContext context, WidgetRef ref, {VoidCallback? onShop}) =>
    showGermsDrawer(context, ref, onShop: onShop);

Future<void> showJokerSheet(BuildContext context, {required bool available, required VoidCallback onUse}) =>
    showJokerDrawer(context, available: available, onUse: onUse);
