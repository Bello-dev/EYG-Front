import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import 'neo_drawer.dart';
import 'neo_form.dart';
import 'neo_primitives.dart';
import 'neo_tokens.dart';

/// En-tête commun des tiroirs : poignée, sur-titre, fermeture, titre, texte.
class NeoDrawerHeader extends StatelessWidget {
  const NeoDrawerHeader({
    super.key,
    required this.title,
    this.eyebrow,
    this.message,
    this.eyebrowColor = NeoColors.accent,
  });

  final String title;
  final String? eyebrow;
  final String? message;
  final Color eyebrowColor;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      const MaquetteDrawerHandle(),
      Row(
        children: [
          Expanded(
            child: Text(
              (eyebrow ?? '').toUpperCase(),
              style: NeoText.eyebrow.copyWith(color: eyebrowColor),
            ),
          ),
          const MaquetteDrawerIconClose(),
        ],
      ),
      Text(title, style: NeoText.heading.copyWith(fontSize: 16)),
      if ((message ?? '').isNotEmpty)
        Text(message!, style: NeoText.muted.copyWith(fontSize: 12)),
      const SizedBox(height: 12),
    ],
  );
}

/// Tiroir de confirmation ; renvoie `true` si confirmé.
Future<bool> showNeoConfirm(
  BuildContext context, {
  required String title,
  String? message,
  String? confirmLabel,
  String? cancelLabel,
  bool danger = false,
  IconData icon = Icons.help_outline,
}) async {
  final result = await showMaquetteDrawer<bool>(
    context,
    builder: (ctx) => MaquetteDrawerCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          NeoDrawerHeader(
            title: title,
            message: message,
            eyebrow: context.tr(
              danger ? 'common.warning' : 'common.confirmation',
            ),
          ),
          LedgeButton(
            expand: true,
            icon: danger ? Icons.delete_outline : icon,
            label: confirmLabel ?? context.tr('common.confirm'),
            color: danger ? NeoColors.accent : NeoColors.primary,
            ledge: danger ? NeoColors.ledgeOrange : NeoColors.ledgeBlue,
            onPressed: () => Navigator.pop(ctx, true),
          ),
          const SizedBox(height: 10),
          NeoChip(
            label: cancelLabel ?? context.tr('common.cancel'),
            wide: true,
            onTap: () => Navigator.pop(ctx, false),
          ),
        ],
      ),
    ),
  );
  return result ?? false;
}

/// Tiroir de saisie d’un texte libre (note, commentaire). `null` si annulé.
Future<String?> showNeoTextPrompt(
  BuildContext context, {
  required String title,
  String? message,
  String? eyebrow,
  String hint = '',
  String? confirmLabel,
  String initial = '',
  int minLength = 0,
  bool multiline = true,
  Color color = NeoColors.primary,
  Color ledge = NeoColors.ledgeBlue,
}) => showMaquetteDrawer<String>(
  context,
  builder: (ctx) => _TextPromptBody(
    title: title,
    message: message,
    eyebrow: eyebrow,
    hint: hint,
    confirmLabel: confirmLabel ?? context.tr('common.confirm'),
    initial: initial,
    minLength: minLength,
    multiline: multiline,
    color: color,
    ledge: ledge,
  ),
);

class _TextPromptBody extends StatefulWidget {
  const _TextPromptBody({
    required this.title,
    required this.hint,
    required this.confirmLabel,
    required this.initial,
    required this.minLength,
    required this.multiline,
    required this.color,
    required this.ledge,
    this.message,
    this.eyebrow,
  });

  final String title;
  final String? message;
  final String? eyebrow;
  final String hint;
  final String confirmLabel;
  final String initial;
  final int minLength;
  final bool multiline;
  final Color color;
  final Color ledge;

  @override
  State<_TextPromptBody> createState() => _TextPromptBodyState();
}

class _TextPromptBodyState extends State<_TextPromptBody> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _controller.text.trim();
    if (text.length < widget.minLength) {
      showMaquetteToast(
        context,
        context.tr(
          'common.minimum_characters',
          namedArgs: {'count': '${widget.minLength}'},
        ),
        icon: Icons.info_outline,
      );
      return;
    }
    Navigator.pop(context, text);
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: MaquetteDrawerCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          NeoDrawerHeader(
            title: widget.title,
            message: widget.message,
            eyebrow: widget.eyebrow,
            eyebrowColor: widget.color,
          ),
          NeoTextField(
            controller: _controller,
            hint: widget.hint,
            minLines: widget.multiline ? 3 : 1,
            maxLines: widget.multiline ? 6 : 1,
          ),
          const SizedBox(height: 14),
          LedgeButton(
            expand: true,
            label: widget.confirmLabel,
            color: widget.color,
            ledge: widget.ledge,
            icon: Icons.check,
            onPressed: _submit,
          ),
        ],
      ),
    ),
  );
}

/// Clavier PIN 3D ; renvoie le code saisi ou `null`.
Future<String?> showNeoPinDrawer(
  BuildContext context, {
  String? title,
  String? message,
  int length = 4,
}) => showMaquetteDrawer<String>(
  context,
  builder: (ctx) => _PinBody(
    title: title ?? context.tr('common.admin_pin'),
    message: message ?? context.tr('common.admin_pin_hint'),
    length: length,
  ),
);

class _PinBody extends StatefulWidget {
  const _PinBody({required this.title, required this.length, this.message});

  final String title;
  final String? message;
  final int length;

  @override
  State<_PinBody> createState() => _PinBodyState();
}

class _PinBodyState extends State<_PinBody> {
  var _pin = '';

  void _tap(String digit) {
    if (_pin.length >= widget.length) return;
    HapticFeedback.selectionClick();
    setState(() => _pin += digit);
    if (_pin.length == widget.length) {
      Future<void>.delayed(const Duration(milliseconds: 120), () {
        if (mounted) Navigator.pop(context, _pin);
      });
    }
  }

  void _erase() {
    if (_pin.isEmpty) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    Widget key(String label, {VoidCallback? onTap, IconData? icon}) => Expanded(
      child: Padding(
        padding: const EdgeInsets.all(5),
        child: _PinKey(
          label: label,
          icon: icon,
          onTap: onTap ?? () => _tap(label),
        ),
      ),
    );
    return MaquetteDrawerCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          NeoDrawerHeader(
            title: widget.title,
            message: widget.message,
            eyebrow: context.tr('common.security'),
            eyebrowColor: NeoColors.primary,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < widget.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i < _pin.length ? NeoColors.primary : Colors.white,
                    border: Border.all(
                      color: i < _pin.length
                          ? NeoColors.primary
                          : NeoColors.edge,
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: i < _pin.length
                            ? NeoColors.ledgeBlue
                            : NeoColors.ledge,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          for (final row in const [
            ['1', '2', '3'],
            ['4', '5', '6'],
            ['7', '8', '9'],
          ])
            Row(children: [for (final d in row) key(d)]),
          Row(
            children: [
              const Expanded(child: SizedBox()),
              key('0'),
              key('', icon: Icons.backspace_outlined, onTap: _erase),
            ],
          ),
        ],
      ),
    );
  }
}

class _PinKey extends StatefulWidget {
  const _PinKey({required this.label, required this.onTap, this.icon});

  final String label;
  final IconData? icon;
  final VoidCallback onTap;

  @override
  State<_PinKey> createState() => _PinKeyState();
}

class _PinKeyState extends State<_PinKey> {
  var _down = false;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTapDown: (_) => setState(() => _down = true),
    onTapCancel: () => setState(() => _down = false),
    onTapUp: (_) {
      setState(() => _down = false);
      widget.onTap();
    },
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 70),
      height: 50,
      transform: Matrix4.translationValues(0, _down ? 3 : 0, 0),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: NeoColors.edge, width: 2),
        boxShadow: [
          BoxShadow(
            color: NeoColors.ledge,
            offset: Offset(0, _down ? 0.5 : 3.5),
          ),
        ],
      ),
      child: widget.icon != null
          ? Icon(widget.icon, size: 20, color: NeoColors.ink)
          : Text(
              widget.label,
              style: const TextStyle(
                fontFamily: 'Outfit',
                fontWeight: FontWeight.w800,
                fontSize: 20,
                color: NeoColors.ink,
              ),
            ),
    ),
  );
}

/// Sélection de photos (preuves de séance), vignettes avec suppression.
class NeoPhotoPicker extends StatelessWidget {
  const NeoPhotoPicker({
    super.key,
    required this.files,
    required this.onChanged,
    this.max = 6,
    this.label,
    this.enabled = true,
  });

  final List<XFile> files;
  final ValueChanged<List<XFile>> onChanged;
  final int max;
  final String? label;
  final bool enabled;

  Future<void> _add(BuildContext context) async {
    final remaining = max - files.length;
    if (remaining <= 0) return;
    try {
      final picked = await ImagePicker().pickMultiImage(
        limit: remaining < 2 ? 2 : remaining,
        imageQuality: 80,
        maxWidth: 1920,
      );
      if (picked.isEmpty) return;
      onChanged([...files, ...picked].take(max).toList());
    } catch (e) {
      if (context.mounted) {
        showMaquetteToast(
          context,
          context.tr('common.gallery_open_failed', namedArgs: {'error': '$e'}),
          icon: Icons.error_outline,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      NeoFieldLabel(
        '${label ?? context.tr('common.optional_session_photos')} · ${files.length}/$max',
      ),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (var i = 0; i < files.length; i++)
            _Thumb(
              file: files[i],
              onRemove: enabled
                  ? () => onChanged([...files]..removeAt(i))
                  : null,
            ),
          if (files.length < max && enabled)
            GestureDetector(
              onTap: () => _add(context),
              child: Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: NeoColors.blueSoft,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: NeoColors.blueEdge, width: 2),
                  boxShadow: const [
                    BoxShadow(color: NeoColors.blueEdge, offset: Offset(0, 3)),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.add_a_photo_outlined,
                      size: 22,
                      color: NeoColors.primary,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.tr('common.add'),
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        color: NeoColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    ],
  );
}

class _Thumb extends StatelessWidget {
  const _Thumb({required this.file, this.onRemove});

  final XFile file;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      Container(
        width: 68,
        height: 68,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: NeoColors.edge, width: 2),
          boxShadow: const [
            BoxShadow(color: NeoColors.ledge, offset: Offset(0, 3)),
          ],
        ),
        child: FutureBuilder<Uint8List>(
          future: file.readAsBytes(),
          builder: (context, snapshot) => snapshot.data == null
              ? const ColoredBox(color: NeoColors.soft)
              : Image.memory(snapshot.data!, fit: BoxFit.cover),
        ),
      ),
      if (onRemove != null)
        Positioned(
          top: -6,
          right: -6,
          child: GestureDetector(
            onTap: onRemove,
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: NeoColors.accent,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: const Icon(Icons.close, size: 13, color: Colors.white),
            ),
          ),
        ),
    ],
  );
}

/// Galerie de photos distantes ; appui = plein écran zoomable.
class NeoPhotoGallery extends StatelessWidget {
  const NeoPhotoGallery({super.key, required this.urls, this.size = 92});

  final List<String> urls;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (urls.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final url in urls)
          GestureDetector(
            onTap: () => _open(context, url),
            child: Container(
              width: size,
              height: size,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: NeoColors.edge, width: 2),
                boxShadow: const [
                  BoxShadow(color: NeoColors.ledge, offset: Offset(0, 3)),
                ],
              ),
              child: Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const ColoredBox(
                  color: NeoColors.soft,
                  child: Icon(
                    Icons.broken_image_outlined,
                    color: NeoColors.faint,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  void _open(BuildContext context, String url) {
    showDialog<void>(
      context: context,
      barrierColor: NeoColors.ink.withValues(alpha: 0.9),
      builder: (ctx) => GestureDetector(
        onTap: () => Navigator.pop(ctx),
        child: InteractiveViewer(
          child: Center(
            child: Image.network(
              url,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) =>
                  const Icon(Icons.broken_image_outlined, color: Colors.white),
            ),
          ),
        ),
      ),
    );
  }
}
