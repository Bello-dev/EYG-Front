import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/material_symbols_icons.dart';

import '../../../core/di/current_user_provider.dart';
import '../../../core/router/app_router.dart';
import '../../trainning/model/training_models.dart';
import 'home_neo_styles.dart';
import 'maquette_drawer.dart';
import 'maquette_layout.dart';

/// Carte zigzag — reproduction fidèle du `duo-world-map` (Demo.html).
class FormationWindingMap extends ConsumerStatefulWidget {
  const FormationWindingMap({
    super.key,
    required this.course,
    required this.completedModuleIds,
    required this.inProgressModuleIds,
    required this.sectionQuizzesPassed,
    required this.onBack,
  });

  final CourseModel course;
  final Set<String> completedModuleIds;
  final Set<String> inProgressModuleIds;
  final Map<String, bool> sectionQuizzesPassed;
  final VoidCallback onBack;

  @override
  ConsumerState<FormationWindingMap> createState() => _FormationWindingMapState();
}

class _FormationWindingMapState extends ConsumerState<FormationWindingMap> with TickerProviderStateMixin {
  final _mapKey = GlobalKey();
  final _nodeKeys = <GlobalKey>[];
  List<Offset> _nodeCenters = const [];
  List<Rect> _obstacleRects = const [];
  int _activePathIndex = 0;
  List<({bool done, bool active})> _pathMeta = const [];
  final _layoutKeys = <GlobalKey>[];
  int _drawnTunnelSegments = 0;
  int _lastAnimatedTarget = -1;
  var _pathBusy = false;
  var _segmentGrow = 1.0;
  var _segmentWalk = 0.0;
  Offset? _walkerPos;
  var _hideHereToken = false;
  AnimationController? _segAnim;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _measureNodes());
  }

  @override
  void dispose() {
    _segAnim?.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant FormationWindingMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    WidgetsBinding.instance.addPostFrameCallback((_) => _measureNodes());
  }

  void _measureNodes() {
    final mapContext = _mapKey.currentContext;
    if (mapContext == null) return;
    final mapBox = mapContext.findRenderObject() as RenderBox?;
    if (mapBox == null || !mapBox.hasSize) return;
    final origin = mapBox.localToGlobal(Offset.zero);

    final centers = <Offset>[];
    for (final key in _nodeKeys) {
      final ctx = key.currentContext;
      if (ctx == null) continue;
      final box = ctx.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize) continue;
      centers.add(box.localToGlobal(box.size.center(Offset.zero)) - origin);
    }

    var pathEnd = 0;
    for (var i = 0; i < _pathMeta.length; i++) {
      if (_pathMeta[i].done || _pathMeta[i].active) pathEnd = i;
    }

    final rects = <Rect>[];
    for (final key in _layoutKeys) {
      final ctx = key.currentContext;
      if (ctx == null) continue;
      final box = ctx.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize) continue;
      final topLeft = box.localToGlobal(Offset.zero) - origin;
      final bottomRight = topLeft + Offset(box.size.width, box.size.height);
      rects.add(Rect.fromLTRB(topLeft.dx - 8, topLeft.dy - 34, bottomRight.dx + 8, bottomRight.dy + 8));
    }

    if (centers.isNotEmpty || rects.isNotEmpty) {
      final target = pathEnd;
      setState(() {
        _nodeCenters = centers;
        _obstacleRects = rects;
        _activePathIndex = target;
      });
      _scheduleAdvance(target);
    }
  }

  void _scheduleAdvance(int target) {
    if (_pathBusy || _nodeCenters.length < 2) return;
    if (_lastAnimatedTarget == target && _drawnTunnelSegments >= _awaIdx(target)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => _advancePath(target));
  }

  int _awaIdx(int pathEndIndex) {
    return (nodeCentersSafe.length - 1 - pathEndIndex).clamp(0, nodeCentersSafe.length - 1);
  }

  List<Offset> get nodeCentersSafe => _nodeCenters;

  Future<void> _advancePath(int target) async {
    final awaIdx = _awaIdx(target);
    if (_pathBusy || awaIdx <= _drawnTunnelSegments) {
      _lastAnimatedTarget = target;
      return;
    }
    _pathBusy = true;
    setState(() => _hideHereToken = true);
    final reversed = _nodeCenters.reversed.toList();
    for (var i = _drawnTunnelSegments; i < awaIdx && i < reversed.length - 1; i++) {
      final a = reversed[i];
      final b = reversed[i + 1];
      final path = _VillageMapPainter.segPath(a, b);
      final len = path.computeMetrics().first.length;
      final dur = Duration(milliseconds: math.max(1500, (len * 6).round()));
      _segAnim?.dispose();
      _segAnim = AnimationController(vsync: this, duration: dur);
      final controller = _segAnim!;
      setState(() {
        _walkerPos = a;
        _segmentGrow = 0;
        _segmentWalk = 0;
      });
      void tick() {
        final t = controller.value;
        final grow = math.min(1.0, t / 0.6);
        final walk = math.max(0.0, (t - 0.2) / 0.8) * len;
        setState(() {
          _segmentGrow = grow;
          _segmentWalk = walk;
          _walkerPos = path.computeMetrics().first.getTangentForOffset(walk.clamp(0, len))?.position ?? a;
        });
      }

      controller.addListener(tick);
      await controller.forward(from: 0);
      controller.removeListener(tick);
      setState(() {
        _drawnTunnelSegments = i + 1;
        _segmentGrow = 1;
        _segmentWalk = 0;
      });
    }

    setState(() {
      _walkerPos = null;
      _hideHereToken = false;
      _pathBusy = false;
      _lastAnimatedTarget = target;
    });
  }

  GlobalKey _layoutKey() {
    final key = GlobalKey();
    _layoutKeys.add(key);
    return key;
  }

  @override
  Widget build(BuildContext context) {
    final sections = [...widget.course.sections]..sort((a, b) => b.orderIndex.compareTo(a.orderIndex));
    final progress = _MapProgress(
      course: widget.course,
      completedModuleIds: widget.completedModuleIds,
      inProgressModuleIds: widget.inProgressModuleIds,
      sectionQuizzesPassed: widget.sectionQuizzesPassed,
    );
    final activeSectionNum = progress.currentSectionNumber;
    final learner = ref.watch(currentUserProvider).valueOrNull?.firstName?.trim();
    final hereLabel = (learner != null && learner.isNotEmpty) ? '$learner est ici !' : 'Vous êtes ici !';

    _nodeKeys.clear();
    _layoutKeys.clear();
    final pathMeta = <({bool done, bool active})>[];
    var nodeIndex = 0;

    GlobalKey registerNode({required bool done, required bool active}) {
      pathMeta.add((done: done, active: active));
      while (_nodeKeys.length <= nodeIndex) {
        _nodeKeys.add(GlobalKey());
      }
      return _nodeKeys[nodeIndex++];
    }

    final mapChildren = <Widget>[];

    for (var si = 0; si < sections.length; si++) {
      final section = sections[si];
      final sectionNum = progress.sectionNumber(section);
      final locked = progress.isSectionLocked(section);
      final current = progress.isCurrentSection(section);
      final done = progress.isSectionComplete(section);
      if (si > 0) {
        mapChildren.add(
          KeyedSubtree(
            key: _layoutKey(),
            child: _ModuleBridge3D(unlocked: progress.isSectionComplete(sections[si])),
          ),
        );
      }

      mapChildren.add(
        Opacity(
          opacity: locked && !current ? 0.6 : 1,
          child: Padding(
            padding: EdgeInsets.only(top: current ? 8 : 0),
            child: Column(
            children: [
              KeyedSubtree(
                key: _layoutKey(),
                child: _ModuleArchway(
                  title: 'Module $sectionNum : ${section.title}${current ? ' (En cours)' : done ? ' (Validé)' : ''}',
                  active: current,
                  done: done,
                  locked: locked && !current,
                ),
              ),
              if (section.quiz != null) ...[
                const SizedBox(height: 16),
                _PathRow(
                  align: _PathAlign.center,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _TreasureChest3D(
                        key: registerNode(
                          done: widget.sectionQuizzesPassed[section.id] == true,
                          active: current && widget.sectionQuizzesPassed[section.id] != true,
                        ),
                        child: _TreasureChest3DBody(
                          opened: widget.sectionQuizzesPassed[section.id] == true,
                          onTap: () {
                            if (locked) {
                              _toast(context, 'Complétez les modules précédents');
                              return;
                            }
                            if (!progress.canOpenSectionQuiz(section)) {
                              _toast(context, 'Terminez les leçons du module d’abord.');
                              return;
                            }
                            showMaquetteSectionQuizDrawer(
                              context,
                              sectionNum: sectionNum,
                              section: section,
                              rewardGerms: 0,
                              onStartQuiz: () => context.push(RoutePaths.quizPath(widget.course.id, sectionId: section.id)),
                            );
                          },
                        ),
                      ),
                      if (current) ...[
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF3C7),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFFCD34D)),
                            boxShadow: const [BoxShadow(color: Color(0xFFC5D0E0), offset: Offset(0, 2.5))],
                          ),
                          child: Text(
                            'Quiz du Module $sectionNum',
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF92400E),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              ..._moduleRows(
                section: section,
                sectionNum: sectionNum,
                progress: progress,
                registerNode: registerNode,
                hereLabel: hereLabel,
                onLocked: (msg) => _toast(context, msg),
                onOpenModule: (module) => context.push(
                  RoutePaths.moduleDetailPath(widget.course.id, module.id, sectionId: section.id),
                ),
              ),
            ],
            ),
          ),
        ),
      );
    }

    _pathMeta = pathMeta;
    WidgetsBinding.instance.addPostFrameCallback((_) => _measureNodes());

    return ListView(
      padding: MaquetteLayout.scrollPaddingFor(context),
      children: [
        _MapTopBar(
          moduleLabel: 'Module $activeSectionNum/${sections.length}',
          onBack: widget.onBack,
        ),
        const SizedBox(height: 14),
        Container(
          key: _mapKey,
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(12, 18, 12, 30),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFE8F5DF), Color(0xFFD7EDC9)],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFB5D8A3), width: 2),
            boxShadow: const [BoxShadow(color: Color(0xFF9CC589), offset: Offset(0, 4))],
          ),
          child: CustomPaint(
            painter: _VillageMapPainter(
              nodeCenters: _nodeCenters,
              pathEndIndex: _activePathIndex,
              obstacleRects: _obstacleRects,
              tunnelSegmentsComplete: _pathBusy ? _drawnTunnelSegments : _awaIdx(_activePathIndex),
              animatingTunnel: _pathBusy,
              segmentGrow: _segmentGrow,
              segmentWalk: _segmentWalk,
              walkerPos: _walkerPos,
              walkerLetter: (learner != null && learner.isNotEmpty) ? learner[0].toUpperCase() : 'V',
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                for (var i = 0; i < mapChildren.length; i++) ...[
                  if (i > 0) const SizedBox(height: MaquetteLayout.mapModuleGap),
                  mapChildren[i],
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _moduleRows({
    required SectionModel section,
    required int sectionNum,
    required _MapProgress progress,
    required GlobalKey Function({required bool done, required bool active}) registerNode,
    required String hereLabel,
    required void Function(String message) onLocked,
    required void Function(ModuleModel module) onOpenModule,
  }) {
    final modules = [...section.modules]..sort((a, b) => b.orderIndex.compareTo(a.orderIndex));
    final rows = <Widget>[];
    for (var mi = 0; mi < modules.length; mi++) {
      final module = modules[mi];
      final align = switch (mi % 3) {
        0 => _PathAlign.right,
        1 => _PathAlign.left,
        _ => _PathAlign.center,
      };
      final state = progress.moduleState(section, module);
      final subLabel = '${sectionNum}.${modules.length - mi} ${_moduleSubShort(module.title)}';
      rows.add(
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: _PathRow(
            align: align,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (align == _PathAlign.right) Expanded(child: _nodeInfo(module, state, align)),
                _DuoNodeButtonBody(
                  key: registerNode(
                    done: state == _NodeState.done,
                    active: state == _NodeState.active,
                  ),
                  state: state,
                  module: module,
                  hereLabel: state == _NodeState.active && !_hideHereToken ? hereLabel : null,
                  subLabel: subLabel,
                  onTap: () {
                    if (state == _NodeState.locked) {
                      onLocked('Complétez la leçon précédente pour débloquer celle-ci.');
                      return;
                    }
                    onOpenModule(module);
                  },
                ),
                if (align != _PathAlign.right) Expanded(child: _nodeInfo(module, state, align)),
              ],
            ),
          ),
        ),
      );
    }
    return rows;
  }

  Widget _nodeInfo(ModuleModel module, _NodeState state, _PathAlign align) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: _NodeInfoCard(
        title: module.title,
        subtitle: _moduleSubtitle(module, state),
        state: state,
        sideRight: align == _PathAlign.center || align == _PathAlign.left,
      ),
    );
  }

  void _toast(BuildContext context, String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }
}

enum _PathAlign { left, center, right }

enum _NodeState { done, active, locked }

class _MapProgress {
  _MapProgress({
    required this.course,
    required this.completedModuleIds,
    required this.inProgressModuleIds,
    required this.sectionQuizzesPassed,
  });

  final CourseModel course;
  final Set<String> completedModuleIds;
  final Set<String> inProgressModuleIds;
  final Map<String, bool> sectionQuizzesPassed;

  List<SectionModel> get _ordered => [...course.sections]..sort((a, b) => a.orderIndex.compareTo(b.orderIndex));

  int sectionNumber(SectionModel section) {
    final idx = _ordered.indexWhere((s) => s.id == section.id);
    return idx < 0 ? 1 : idx + 1;
  }

  int get currentSectionNumber {
    final current = _ordered.cast<SectionModel?>().firstWhere(
          (s) => s != null && !isSectionComplete(s),
          orElse: () => _ordered.isEmpty ? null : _ordered.last,
        );
    return current == null ? 1 : sectionNumber(current);
  }

  bool isSectionComplete(SectionModel section) {
    if (section.modules.isEmpty) return false;
    final modulesOk = section.modules.every((m) => completedModuleIds.contains(m.id));
    final quizOk = section.quiz == null || sectionQuizzesPassed[section.id] == true;
    return modulesOk && quizOk;
  }

  bool isSectionLocked(SectionModel section) {
    final idx = _ordered.indexWhere((s) => s.id == section.id);
    if (idx <= 0) return false;
    for (var i = 0; i < idx; i++) {
      if (!isSectionComplete(_ordered[i])) return true;
    }
    return false;
  }

  bool isCurrentSection(SectionModel section) {
    final current = _ordered.cast<SectionModel?>().firstWhere(
          (s) => s != null && !isSectionComplete(s),
          orElse: () => null,
        );
    return current?.id == section.id;
  }

  bool canOpenSectionQuiz(SectionModel section) {
    if (isSectionLocked(section)) return false;
    return section.modules.every((m) => completedModuleIds.contains(m.id));
  }

  _NodeState moduleState(SectionModel section, ModuleModel module) {
    if (isSectionLocked(section)) return _NodeState.locked;
    if (completedModuleIds.contains(module.id)) return _NodeState.done;
    final sorted = [...section.modules]..sort((a, b) => a.orderIndex.compareTo(b.orderIndex));
    final firstOpen = sorted.cast<ModuleModel?>().firstWhere(
          (m) => m != null && !completedModuleIds.contains(m.id),
          orElse: () => null,
        );
    if (firstOpen?.id == module.id) return _NodeState.active;
    if (inProgressModuleIds.contains(module.id)) return _NodeState.active;
    return _NodeState.locked;
  }
}

class _MapTopBar extends StatelessWidget {
  const _MapTopBar({required this.moduleLabel, required this.onBack});

  final String moduleLabel;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5EAF2)),
        boxShadow: const [BoxShadow(color: Color(0x11000000), blurRadius: 4, offset: Offset(0, 2))],
      ),
      child: Row(
        children: [
          NeoChip(
            label: 'Hub Cursus',
            compact: true,
            icon: Icons.arrow_back,
            iconSize: 15,
            onTap: onBack,
          ),
          const Expanded(
            child: Text(
              'Route des modules',
              textAlign: TextAlign.center,
              style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w700, fontSize: 12, color: Color(0xFF1758A6)),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF3C7),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFCD34D)),
            ),
            child: Text(
              moduleLabel,
              style: const TextStyle(fontFamily: 'Inter', fontSize: 10, fontWeight: FontWeight.w800, color: Color(0xFF92400E)),
            ),
          ),
        ],
      ),
    );
  }
}

class _PathRow extends StatelessWidget {
  const _PathRow({required this.align, required this.child});

  final _PathAlign align;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dx = switch (align) {
      _PathAlign.left => -48.0,
      _PathAlign.right => 48.0,
      _ => 0.0,
    };
    return Transform.translate(
      offset: Offset(dx, 0),
      child: SizedBox(width: double.infinity, child: child),
    );
  }
}

class _ModuleArchway extends StatelessWidget {
  const _ModuleArchway({
    required this.title,
    required this.active,
    required this.done,
    required this.locked,
  });

  final String title;
  final bool active;
  final bool done;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final (bg, border, color, icon) = done
        ? (const Color(0xFFECFDF5), const Color(0xFF6EE7B7), const Color(0xFF259F4A), Symbols.verified)
        : active
        ? (const Color(0xFFEFF6FF), const Color(0xFF1758A6), const Color(0xFF1758A6), Symbols.hearing)
        : (Colors.white, const Color(0xFFE5EAF2), const Color(0xFF64748B), Symbols.lock);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border, width: 2),
        boxShadow: const [BoxShadow(color: Color(0xFFC5D0E0), offset: Offset(0, 3))],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w800, fontSize: 11, color: color),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModuleBridge3D extends StatelessWidget {
  const _ModuleBridge3D({required this.unlocked});

  final bool unlocked;

  @override
  Widget build(BuildContext context) {
    if (unlocked) {
      return Container(
        width: double.infinity,
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFFECFDF5),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF259F4A), width: 2),
          boxShadow: const [BoxShadow(color: Color(0xFFBBF7D0), offset: Offset(0, 2.5))],
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(Symbols.verified, size: 15, color: Color(0xFF259F4A)),
            Expanded(
              child: Text(
                'Passerelle franchie avec succès',
                textAlign: TextAlign.center,
                style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w800, fontSize: 10, color: Color(0xFF259F4A)),
              ),
            ),
            Icon(Symbols.check_circle, size: 15, color: Color(0xFF259F4A)),
          ],
        ),
      );
    }
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFEFE6D8),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF92400E), width: 2, strokeAlign: BorderSide.strokeAlignInside),
        boxShadow: const [BoxShadow(color: Color(0xFFCBB99E), offset: Offset(0, 2.5))],
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(Symbols.lock, size: 15, color: Color(0xFF78350F)),
          Expanded(
            child: Text(
              'Passerelle verrouillée · Réussite du Quiz requise',
              textAlign: TextAlign.center,
              style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w800, fontSize: 10, color: Color(0xFF78350F)),
            ),
          ),
          Icon(Symbols.lock, size: 15, color: Color(0xFF78350F)),
        ],
      ),
    );
  }
}

class _TreasureChest3D extends StatelessWidget {
  const _TreasureChest3D({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

class _TreasureChest3DBody extends StatefulWidget {
  const _TreasureChest3DBody({required this.opened, required this.onTap});

  final bool opened;
  final VoidCallback onTap;

  @override
  State<_TreasureChest3DBody> createState() => _TreasureChest3DBodyState();
}

class _TreasureChest3DBodyState extends State<_TreasureChest3DBody> with SingleTickerProviderStateMixin {
  late final AnimationController _rumble;

  @override
  void initState() {
    super.initState();
    _rumble = AnimationController(vsync: this, duration: const Duration(milliseconds: 650));
  }

  @override
  void dispose() {
    _rumble.dispose();
    super.dispose();
  }

  void _tap() {
    _rumble.forward(from: 0);
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _tap,
      child: AnimatedBuilder(
        animation: _rumble,
        builder: (context, child) {
          final t = _rumble.value;
          final dx = t <= 0 ? 0.0 : _chestRumbleOffset(t, axis: true);
          final rot = t <= 0 ? 0.0 : _chestRumbleOffset(t, axis: false) * math.pi / 180;
          return Transform.translate(
            offset: Offset(dx, 0),
            child: Transform.rotate(angle: rot, child: child),
          );
        },
        child: Container(
        width: 84,
        height: 72,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: widget.opened
                ? [const Color(0xFF259F4A), const Color(0xFF166534)]
                : [const Color(0xFFD97706), const Color(0xFF92400E)],
          ),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(12), bottom: Radius.circular(8)),
          border: Border.all(color: const Color(0xFFFDE68A), width: 3),
          boxShadow: [
            BoxShadow(
              color: widget.opened ? const Color(0xFF14532D) : const Color(0xFF78350F),
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            const Positioned(left: 14, top: 0, bottom: 0, child: _ChestBand()),
            const Positioned(right: 14, top: 0, bottom: 0, child: _ChestBand()),
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFD97706), width: 2),
                boxShadow: const [BoxShadow(color: Color(0xFFB45309), offset: Offset(0, 2))],
              ),
              child: Icon(widget.opened ? Symbols.lock_open : Symbols.lock, size: 14, color: const Color(0xFF92400E)),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

/// `@keyframes chestRumbleAnim` — Demo.html
double _chestRumbleOffset(double t, {required bool axis}) {
  final pct = t * 100;
  if (axis) {
    if (pct >= 10 && pct < 20) return -2;
    if (pct >= 20 && pct < 30) return 3;
    if (pct >= 30 && pct < 40) return -4;
    if (pct >= 40 && pct < 50) return 4;
    if (pct >= 50 && pct < 60) return -4;
    if (pct >= 60 && pct < 70) return 4;
    if (pct >= 80 && pct < 90) return 3;
    if (pct >= 90) return -2;
    return 0;
  }
  if (pct >= 10 && pct < 20) return -2;
  if (pct >= 20 && pct < 30) return 3;
  if (pct >= 30 && pct < 40) return -3;
  if (pct >= 40 && pct < 50) return 3;
  if (pct >= 50 && pct < 60) return -3;
  if (pct >= 60 && pct < 70) return 3;
  if (pct >= 80 && pct < 90) return 3;
  if (pct >= 90) return -2;
  return 0;
}

double _maquetteStops(double t, List<double> stops, List<double> values) {
  if (t <= stops.first) return values.first;
  for (var i = 1; i < stops.length; i++) {
    if (t <= stops[i]) {
      final span = stops[i] - stops[i - 1];
      final local = span == 0 ? 0.0 : (t - stops[i - 1]) / span;
      return values[i - 1] + (values[i] - values[i - 1]) * local;
    }
  }
  return values.last;
}

class _ChestBand extends StatelessWidget {
  const _ChestBand();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 9,
      decoration: BoxDecoration(
        color: const Color(0xFFF59E0B),
        border: Border.symmetric(
          vertical: BorderSide(color: const Color(0xFFFDE68A).withValues(alpha: 0.9)),
        ),
      ),
    );
  }
}

class _DuoNodeButtonBody extends StatefulWidget {
  const _DuoNodeButtonBody({
    super.key,
    required this.state,
    required this.module,
    required this.onTap,
    this.hereLabel,
    this.subLabel,
  });

  final _NodeState state;
  final ModuleModel module;
  final VoidCallback onTap;
  final String? hereLabel;
  final String? subLabel;

  @override
  State<_DuoNodeButtonBody> createState() => _DuoNodeButtonBodyState();
}

class _DuoNodeButtonBodyState extends State<_DuoNodeButtonBody> with SingleTickerProviderStateMixin {
  late final AnimationController _bounce;

  @override
  void initState() {
    super.initState();
    _bounce = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))
      ..repeat();
  }

  @override
  void dispose() {
    _bounce.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final icon = switch (widget.state) {
      _NodeState.done => Symbols.done,
      _NodeState.active => _moduleIcon(widget.module),
      _ => Symbols.lock,
    };

    final iconColor = widget.state == _NodeState.active ? const Color(0xFF0A2540) : Colors.white;

    Widget nodeCircle({double activeShadowY = 5}) => Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 4),
            gradient: widget.state == _NodeState.done
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF1758A6), Color(0xFF2563EB)],
                  )
                : widget.state == _NodeState.active
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFFFB804), Color(0xFFF59E0B)],
                  )
                : null,
            color: widget.state == _NodeState.locked ? const Color(0xFFCBD5E1) : null,
            boxShadow: [
              BoxShadow(
                color: switch (widget.state) {
                  _NodeState.done => const Color(0xFF0A3A6E),
                  _NodeState.active => const Color(0xFFB45309),
                  _ => const Color(0xFF94A3B8),
                },
                offset: Offset(0, widget.state == _NodeState.active ? activeShadowY : (widget.state == _NodeState.locked ? 4 : 5)),
              ),
            ],
          ),
          child: Icon(icon, size: 34, color: iconColor, fill: widget.state == _NodeState.active ? 1.0 : 0.0),
        );

    Widget node = widget.state == _NodeState.active
        ? AnimatedBuilder(
            animation: _bounce,
            builder: (context, _) {
              final t = _bounce.value;
              const stops = [0.0, 0.70, 0.75, 0.85, 0.92, 1.0];
              final dy = _maquetteStops(t, stops, const [0, 0, -4, 1, -2, 0]);
              final shadowY = _maquetteStops(t, stops, const [5.0, 5.0, 8.0, 5.0, 5.0, 5.0]);
              return Transform.translate(
                offset: Offset(0, dy),
                child: GestureDetector(onTap: widget.onTap, child: nodeCircle(activeShadowY: shadowY)),
              );
            },
          )
        : GestureDetector(onTap: widget.onTap, child: nodeCircle());

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.hereLabel != null) _HereLocatorToken(label: widget.hereLabel!),
        node,
        if (widget.subLabel != null) ...[
          const SizedBox(height: 4),
          Text(
            widget.subLabel!,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 10,
              fontWeight: widget.state == _NodeState.active ? FontWeight.w900 : FontWeight.w600,
              color: widget.state == _NodeState.active ? const Color(0xFF1758A6) : const Color(0xFF64748B),
            ),
          ),
        ],
      ],
    );
  }
}

class _HereLocatorToken extends StatelessWidget {
  const _HereLocatorToken({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
          decoration: BoxDecoration(
            color: const Color(0xFF1758A6),
            borderRadius: BorderRadius.circular(999),
            boxShadow: const [BoxShadow(color: Color(0xFF073D77), offset: Offset(0, 2.5))],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label, style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w800, fontSize: 9, color: Colors.white)),
              const SizedBox(width: 4),
              Container(width: 6, height: 6, decoration: const BoxDecoration(color: Color(0xFF34D399), shape: BoxShape.circle)),
            ],
          ),
        ),
        CustomPaint(painter: _TokenTailPainter(), size: const Size(8, 4)),
        const SizedBox(height: 4),
      ],
    );
  }
}

class _TokenTailPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width / 2 - 4, 0)
      ..lineTo(size.width / 2 + 4, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0xFF1758A6));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _NodeInfoCard extends StatelessWidget {
  const _NodeInfoCard({
    required this.title,
    required this.subtitle,
    required this.state,
    this.sideRight = false,
  });

  final String title;
  final String subtitle;
  final _NodeState state;
  final bool sideRight;

  @override
  Widget build(BuildContext context) {
    final active = state == _NodeState.active;
    final locked = state == _NodeState.locked;
    return Opacity(
      opacity: locked ? 0.7 : 1,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(
          color: active ? const Color(0xFFF5F9FF) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: active ? const Color(0xFFBFDBFE) : const Color(0xFFE5EAF2), width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: sideRight ? CrossAxisAlignment.start : CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontWeight: FontWeight.w800,
                fontSize: 11,
                color: active ? const Color(0xFF1758A6) : const Color(0xFF0A2540),
              ),
            ),
            Text(
              subtitle,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: state == _NodeState.done ? const Color(0xFF259F4A) : const Color(0xFF5B6A70),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Générateur LCG identique à Demo.html (`seed = 20241`).
class _MaquetteRng {
  _MaquetteRng() : _seed = 20241;

  int _seed;

  double next() {
    _seed = (_seed * 1664525 + 1013904223) % 4294967296;
    return _seed / 4294967296;
  }
}

class _SceneryPlacement {
  _SceneryPlacement({required this.kind, required this.x, required this.y, required this.r});

  final String kind;
  final double x;
  final double y;
  final double r;
}

class _VillageMapPainter extends CustomPainter {
  _VillageMapPainter({
    required this.nodeCenters,
    required this.pathEndIndex,
    required this.obstacleRects,
    required this.tunnelSegmentsComplete,
    required this.animatingTunnel,
    required this.segmentGrow,
    required this.segmentWalk,
    required this.walkerPos,
    required this.walkerLetter,
  });

  final List<Offset> nodeCenters;
  final int pathEndIndex;
  final List<Rect> obstacleRects;
  final int tunnelSegmentsComplete;
  final bool animatingTunnel;
  final double segmentGrow;
  final double segmentWalk;
  final Offset? walkerPos;
  final String walkerLetter;

  static const _flowerColors = [Color(0xFFFF8FA3), Color(0xFFFFFFFF), Color(0xFFC4A1FF), Color(0xFFFFD166)];

  static Path segPath(Offset a, Offset b) {
    final midY = (a.dy + b.dy) / 2;
    return Path()
      ..moveTo(a.dx, a.dy)
      ..cubicTo(a.dx, midY, b.dx, midY, b.dx, b.dy);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final reversed = nodeCenters.length >= 2 ? nodeCenters.reversed.toList() : <Offset>[];
    _drawScenery(canvas, size, reversed);
    if (reversed.length < 2) return;

    final awaIdx = (nodeCenters.length - 1 - pathEndIndex).clamp(0, reversed.length - 1);
    final complete = tunnelSegmentsComplete.clamp(0, awaIdx);

    for (var i = 0; i < complete && i < reversed.length - 1; i++) {
      _drawTunnelSegment(canvas, reversed[i], reversed[i + 1]);
    }
    if (animatingTunnel && complete < awaIdx && complete < reversed.length - 1) {
      _drawTunnelSegment(
        canvas,
        reversed[complete],
        reversed[complete + 1],
        reveal: segmentGrow,
        walkTo: segmentWalk,
      );
    }
    if (walkerPos != null) {
      _drawWalker(canvas, walkerPos!, walkerLetter);
    }
  }

  void _drawWalker(Canvas canvas, Offset pos, String letter) {
    canvas.drawCircle(
      pos,
      11,
      Paint()
        ..color = const Color(0xFF1758A6)
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      pos,
      11,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
    final tp = TextPainter(
      text: TextSpan(
        text: letter,
        style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w800, fontSize: 11, color: Colors.white),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, pos - Offset(tp.width / 2, tp.height / 2 - 1));
  }

  List<Offset> _tunnelSamplePoints(List<Offset> nodes) {
    final pts = <Offset>[];
    for (var i = 0; i < nodes.length - 1; i++) {
      final a = nodes[i];
      final b = nodes[i + 1];
      final m = (a.dy + b.dy) / 2;
      for (var k = 0; k <= 12; k++) {
        final t = k / 12;
        final u = 1 - t;
        pts.add(
          Offset(
            u * u * u * a.dx + 3 * u * u * t * a.dx + 3 * u * t * t * b.dx + t * t * t * b.dx,
            u * u * u * a.dy + 3 * u * u * t * m + 3 * u * t * t * m + t * t * t * b.dy,
          ),
        );
      }
    }
    return pts;
  }

  List<({double l, double r, double t, double b})> _obstacleRects(Size size) {
    final fromLayout = [
      for (final r in obstacleRects) (l: r.left, r: r.right, t: r.top, b: r.bottom),
    ];
    if (fromLayout.isNotEmpty) return fromLayout;
    return [
      for (final c in nodeCenters)
        (
          l: c.dx - 72,
          r: c.dx + 72,
          t: c.dy - 50,
          b: c.dy + 48,
        ),
    ];
  }

  bool _hitsRect(double x, double y, double r, List<({double l, double r, double t, double b})> rects) {
    for (final q in rects) {
      final dx = math.max(math.max(q.l - x, 0), x - q.r);
      final dy = math.max(math.max(q.t - y, 0), y - q.b);
      if (dx * dx + dy * dy < r * r) return true;
    }
    return false;
  }

  void _drawScenery(Canvas canvas, Size size, List<Offset> pathNodes) {
    final W = size.width;
    final H = size.height;
    final rnd = _MaquetteRng();
    final rects = _obstacleRects(size);
    final pts = _tunnelSamplePoints(pathNodes);

    for (var i = 0; i < 8; i++) {
      final cx = rnd.next() * W;
      final cy = rnd.next() * H;
      final rx = 50 + rnd.next() * 50;
      final ry = 22 + rnd.next() * 20;
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, cy), width: rx * 2, height: ry * 2),
        Paint()..color = const Color(0xFFCBE8B8).withValues(alpha: 0.55),
      );
    }

    const kinds = [
      ('tree', 17.0, 120, 16),
      ('pine', 14.0, 100, 10),
      ('bush', 12.0, 120, 14),
      ('flower', 5.0, 220, 36),
      ('tuft', 5.0, 220, 36),
    ];

    final placed = <_SceneryPlacement>[];
    for (final (kind, radius, tries, maxN) in kinds) {
      var n = 0;
      for (var k = 0; k < tries && n < maxN; k++) {
        final x = 14 + rnd.next() * (W - 28);
        final y = 24 + rnd.next() * (H - 44);
        if (_hitsRect(x, y, radius, rects)) continue;
        if (pts.any((p) => (p - Offset(x, y)).distance < radius + 24)) continue;
        final collide = placed.any((p) {
          final dist = (Offset(p.x, p.y) - Offset(x, y)).distance;
          final factor = (radius < 8 || p.r < 8) ? 0.7 : 1.0;
          return dist < (radius + p.r) * factor;
        });
        if (collide) continue;
        placed.add(_SceneryPlacement(kind: kind, x: x, y: y, r: radius));
        n++;
      }
    }

    placed.sort((a, b) => a.y.compareTo(b.y));
    for (final p in placed) {
      switch (p.kind) {
        case 'tree':
          _drawTree(canvas, p.x, p.y);
        case 'pine':
          _drawPine(canvas, p.x, p.y);
        case 'bush':
          _drawBush(canvas, p.x, p.y);
        case 'flower':
          _drawFlower(canvas, p.x, p.y);
        case 'tuft':
          _drawTuft(canvas, p.x, p.y);
      }
    }
  }

  void _drawTree(Canvas canvas, double x, double y) {
    canvas.drawOval(
      Rect.fromCenter(center: Offset(x, y + 14), width: 26, height: 8),
      Paint()..color = const Color(0xFF2F7D3A).withValues(alpha: 0.2),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(x - 2.5, y + 2, 5, 12), const Radius.circular(2)),
      Paint()..color = const Color(0xFF8B5A2B),
    );
    canvas.drawCircle(Offset(x, y - 5), 14, Paint()..color = const Color(0xFF3FA85A));
    canvas.drawCircle(Offset(x - 5, y - 10), 7, Paint()..color = const Color(0xFF5CC677));
  }

  void _drawPine(Canvas canvas, double x, double y) {
    canvas.drawOval(
      Rect.fromCenter(center: Offset(x, y + 11), width: 22, height: 7),
      Paint()..color = const Color(0xFF2F7D3A).withValues(alpha: 0.2),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(x - 2, y + 4, 4, 7), const Radius.circular(1)),
      Paint()..color = const Color(0xFF8B5A2B),
    );
    final top = Path()
      ..moveTo(x, y - 20)
      ..lineTo(x - 10, y - 4)
      ..lineTo(x + 10, y - 4)
      ..close();
    canvas.drawPath(top, Paint()..color = const Color(0xFF2E8B57));
    final lower = Path()
      ..moveTo(x, y - 12)
      ..lineTo(x - 12, y + 6)
      ..lineTo(x + 12, y + 6)
      ..close();
    canvas.drawPath(lower, Paint()..color = const Color(0xFF37A06A));
  }

  void _drawBush(Canvas canvas, double x, double y) {
    canvas.drawOval(
      Rect.fromCenter(center: Offset(x, y + 7), width: 28, height: 7),
      Paint()..color = const Color(0xFF2F7D3A).withValues(alpha: 0.2),
    );
    canvas.drawCircle(Offset(x - 7, y + 1), 7, Paint()..color = const Color(0xFF3FA85A));
    canvas.drawCircle(Offset(x + 7, y + 1), 7, Paint()..color = const Color(0xFF3FA85A));
    canvas.drawCircle(Offset(x, y - 3), 8, Paint()..color = const Color(0xFF55BE6E));
  }

  void _drawFlower(Canvas canvas, double x, double y) {
    final stem = Paint()
      ..color = const Color(0xFF3FA85A)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(x, y), Offset(x, y + 6), stem);
    final petal = _flowerColors[(x.round() + y.round()) % 4];
    canvas.drawCircle(Offset(x, y), 3.2, Paint()..color = petal);
    canvas.drawCircle(Offset(x, y), 1.2, Paint()..color = const Color(0xFFF59E0B));
  }

  void _drawTuft(Canvas canvas, double x, double y) {
    final paint = Paint()
      ..color = const Color(0xFF3E9B50)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(x - 4, y + 3), Offset(x - 3, y - 3), paint);
    canvas.drawLine(Offset(x, y + 3), Offset(x, y - 5), paint);
    canvas.drawLine(Offset(x + 4, y + 3), Offset(x + 3, y - 3), paint);
  }

  void _drawTunnelSegment(
    Canvas canvas,
    Offset a,
    Offset b, {
    double reveal = 1,
    double walkTo = -1,
  }) {
    final path = segPath(a, b);
    final metrics = path.computeMetrics().first;
    final length = metrics.length;
    final drawLen = length * reveal.clamp(0.001, 1);
    final sub = metrics.extractPath(0, drawLen);

    canvas.save();
    canvas.translate(0, 3);
    canvas.drawPath(
      sub,
      Paint()
        ..color = const Color(0xFFC9BBA3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 32
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();

    canvas.drawPath(
      sub,
      Paint()
        ..color = const Color(0xFFBFAF96)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 32
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      sub,
      Paint()
        ..color = const Color(0xFFF1EADF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 22
        ..strokeCap = StrokeCap.round,
    );

    final footprintEnd = walkTo >= 0 ? walkTo.clamp(0, drawLen) : drawLen;
    for (var dist = 26.0, side = 1.0; dist < footprintEnd - 22; dist += 15, side = -side) {
      _footprint(canvas, metrics, dist, side);
    }
  }

  void _footprint(Canvas canvas, ui.PathMetric metrics, double dist, double side) {
    final tangent = metrics.getTangentForOffset(dist)!;
    final angle = math.atan2(tangent.vector.dy, tangent.vector.dx);
    final ox = -math.sin(angle) * 4.5 * side;
    final oy = math.cos(angle) * 4.5 * side;
    final center = tangent.position + Offset(ox, oy);
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle - math.pi / 2);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 4.8, height: 7.6),
      Paint()..color = const Color(0xFF1758A6).withValues(alpha: 0.5),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _VillageMapPainter oldDelegate) =>
      oldDelegate.nodeCenters != nodeCenters ||
      oldDelegate.pathEndIndex != pathEndIndex ||
      oldDelegate.obstacleRects != obstacleRects ||
      oldDelegate.tunnelSegmentsComplete != tunnelSegmentsComplete ||
      oldDelegate.animatingTunnel != animatingTunnel ||
      oldDelegate.segmentGrow != segmentGrow ||
      oldDelegate.segmentWalk != segmentWalk ||
      oldDelegate.walkerPos != walkerPos;
}

IconData _moduleIcon(ModuleModel module) {
  final type = module.type.toUpperCase();
  if (type.contains('AUDIO')) return Symbols.play_arrow;
  if (type.contains('VIDEO')) return Symbols.quiz;
  if (type.contains('QUIZ')) return Symbols.school;
  return Symbols.article;
}

String _moduleSubShort(String title) {
  final t = title.trim();
  if (t.isEmpty) return '';
  final words = t.split(RegExp(r'\s+'));
  if (words.length == 1) {
    return t.length > 14 ? '${t.substring(0, 14)}…' : t;
  }
  final last = words.last;
  return last.length <= 16 ? last : words.first;
}

String _moduleSubtitle(ModuleModel module, _NodeState state) {
  if (state == _NodeState.done) return '✔ Terminé';
  if (state == _NodeState.locked) return 'Verrouillé';
  final mins = module.durationMinutes;
  if (mins != null && mins > 0) {
    final m = mins % 60;
    final h = mins ~/ 60;
    final dur = h > 0 ? '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}' : '$m:00';
    if (module.type.toUpperCase().contains('AUDIO')) return 'Audio · $dur';
    if (module.type.toUpperCase().contains('VIDEO')) return 'Vidéo · $dur';
  }
  return '';
}
