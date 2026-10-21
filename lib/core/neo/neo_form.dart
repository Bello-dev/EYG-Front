import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'neo_shapes.dart';
import 'neo_tokens.dart';

InputBorder _border(Color color) => NeoInputBorder(
  borderSide: BorderSide(color: color, width: 2),
  ledgeColor: color == NeoColors.primary
      ? NeoColors.blueEdge
      : color == NeoColors.accent
      ? NeoColors.orangeEdge
      : NeoColors.ledge,
);

class NeoFieldLabel extends StatelessWidget {
  const NeoFieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Text(text, style: NeoText.label),
  );
}

/// Champ texte bordé 2px (`input` maquette), multiligne si [minLines] > 1.
class NeoTextField extends StatelessWidget {
  const NeoTextField({
    super.key,
    required this.controller,
    this.label,
    this.hint,
    this.keyboard,
    this.minLines = 1,
    this.maxLines = 1,
    this.obscure = false,
    this.enabled = true,
    this.prefixIcon,
    this.suffix,
    this.validator,
    this.onChanged,
    this.onSubmitted,
    this.inputFormatters,
    this.textInputAction,
    this.autofillHints,
    this.maxLength,
  });

  final TextEditingController controller;
  final String? label;
  final String? hint;
  final TextInputType? keyboard;
  final int minLines;
  final int maxLines;
  final bool obscure;
  final bool enabled;
  final IconData? prefixIcon;
  final Widget? suffix;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final List<TextInputFormatter>? inputFormatters;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final int? maxLength;

  @override
  Widget build(BuildContext context) {
    final multi = minLines > 1 || maxLines > 1;
    final field = TextFormField(
      controller: controller,
      keyboardType: multi ? TextInputType.multiline : keyboard,
      minLines: obscure ? 1 : minLines,
      maxLines: obscure ? 1 : maxLines,
      obscureText: obscure,
      enabled: enabled,
      validator: validator,
      onChanged: onChanged,
      onFieldSubmitted: onSubmitted,
      inputFormatters: inputFormatters,
      textInputAction: textInputAction,
      autofillHints: autofillHints,
      maxLength: maxLength,
      style: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: NeoColors.ink,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(
          fontFamily: 'Inter',
          color: NeoColors.faint,
          fontSize: 12,
        ),
        filled: true,
        fillColor: multi ? NeoColors.soft : Colors.white,
        isDense: true,
        counterText: '',
        prefixIcon: prefixIcon == null
            ? null
            : Icon(prefixIcon, size: 18, color: NeoColors.primary),
        suffixIcon: suffix,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 11,
        ),
        border: _border(NeoColors.edge),
        enabledBorder: _border(NeoColors.edge),
        disabledBorder: _border(NeoColors.edge),
        focusedBorder: _border(NeoColors.primary),
        errorBorder: _border(NeoColors.accent),
        focusedErrorBorder: _border(NeoColors.accent),
        errorStyle: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: NeoColors.accent,
        ),
      ),
    );
    if (label == null) return field;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [NeoFieldLabel(label!), field],
    );
  }
}

/// Recherche avec loupe et effacement.
class NeoSearchField extends StatefulWidget {
  const NeoSearchField({
    super.key,
    required this.onChanged,
    this.hint,
    this.initial = '',
  });

  final ValueChanged<String> onChanged;
  final String? hint;
  final String initial;

  @override
  State<NeoSearchField> createState() => _NeoSearchFieldState();
}

class _NeoSearchFieldState extends State<NeoSearchField> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(12),
      boxShadow: const [
        BoxShadow(color: NeoColors.ledge, offset: Offset(0, 3)),
      ],
    ),
    child: TextField(
      controller: _controller,
      onChanged: (v) {
        setState(() {});
        widget.onChanged(v);
      },
      textInputAction: TextInputAction.search,
      style: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 13,
        color: NeoColors.ink,
      ),
      decoration: InputDecoration(
        hintText: widget.hint ?? context.tr('common.search'),
        hintStyle: const TextStyle(
          fontFamily: 'Inter',
          color: NeoColors.faint,
          fontSize: 12,
        ),
        filled: true,
        fillColor: Colors.white,
        isDense: true,
        prefixIcon: const Icon(
          Icons.search,
          size: 18,
          color: NeoColors.primary,
        ),
        suffixIcon: _controller.text.isEmpty
            ? null
            : IconButton(
                icon: const Icon(Icons.close, size: 16, color: NeoColors.muted),
                onPressed: () {
                  _controller.clear();
                  setState(() {});
                  widget.onChanged('');
                },
              ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
        border: _border(NeoColors.edge),
        enabledBorder: _border(NeoColors.edge),
        focusedBorder: _border(NeoColors.primary),
      ),
    ),
  );
}

/// Liste déroulante à rebord bleu (`select` maquette).
class NeoDropdown<T> extends StatelessWidget {
  const NeoDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    this.labelBuilder,
    this.hint,
    this.label,
  });

  final T? value;
  final List<T> items;
  final ValueChanged<T?>? onChanged;
  final String Function(T value)? labelBuilder;
  final String? hint;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final box = Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: NeoColors.edge, width: 2),
        boxShadow: const [
          BoxShadow(color: NeoColors.ledge, offset: Offset(0, 3)),
        ],
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: items.contains(value) ? value : null,
          isExpanded: true,
          borderRadius: BorderRadius.circular(12),
          hint: hint == null
              ? null
              : Text(
                  hint!,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    color: NeoColors.faint,
                  ),
                ),
          items: [
            for (final item in items)
              DropdownMenuItem(
                value: item,
                child: Text(
                  labelBuilder?.call(item) ?? '$item',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: NeoColors.ink,
                  ),
                ),
              ),
          ],
          onChanged: onChanged,
        ),
      ),
    );
    if (label == null) return box;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [NeoFieldLabel(label!), box],
    );
  }
}

/// Sélecteur de date (et d’heure si [withTime]) au style chip.
class NeoDateField extends StatelessWidget {
  const NeoDateField({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
    this.firstDate,
    this.lastDate,
    this.withTime = false,
    this.hint,
  });

  final DateTime? value;
  final ValueChanged<DateTime> onChanged;
  final String? label;
  final DateTime? firstDate;
  final DateTime? lastDate;
  final bool withTime;
  final String? hint;

  Future<void> _pick(BuildContext context) async {
    final now = DateTime.now();
    final initial = value ?? now;
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: firstDate ?? DateTime(now.year - 5),
      lastDate: lastDate ?? DateTime(now.year + 5),
    );
    if (date == null || !context.mounted) return;
    if (!withTime) {
      onChanged(date);
      return;
    }
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    onChanged(
      DateTime(
        date.year,
        date.month,
        date.day,
        time?.hour ?? initial.hour,
        time?.minute ?? initial.minute,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = value == null
        ? (hint ?? context.tr('common.choose_date'))
        : DateFormat(
            withTime ? 'EEE d MMM yyyy HH:mm' : 'EEE d MMM yyyy',
            context.locale.toString(),
          ).format(value!);
    final box = GestureDetector(
      onTap: () => _pick(context),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: NeoColors.edge, width: 2),
          boxShadow: const [
            BoxShadow(color: NeoColors.ledge, offset: Offset(0, 3)),
          ],
        ),
        child: Row(
          children: [
            const Icon(Icons.event, size: 17, color: NeoColors.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: value == null ? NeoColors.faint : NeoColors.ink,
                ),
              ),
            ),
            const Icon(Icons.expand_more, size: 18, color: NeoColors.muted),
          ],
        ),
      ),
    );
    if (label == null) return box;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [NeoFieldLabel(label!), box],
    );
  }
}

/// Boutons radio côte à côte (`radio-tile` maquette).
class NeoSegmented<T> extends StatelessWidget {
  const NeoSegmented({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
    this.compact = false,
  });

  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final entries = options.entries.toList();
    return Row(
      children: [
        for (var i = 0; i < entries.length; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: NeoRadioTile(
              label: entries[i].value,
              selected: entries[i].key == value,
              compact: compact || entries.length > 2,
              onTap: () => onChanged(entries[i].key),
            ),
          ),
        ],
      ],
    );
  }
}

class NeoRadioTile extends StatelessWidget {
  const NeoRadioTile({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.compact = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 8,
        vertical: compact ? 8 : 10,
      ),
      decoration: BoxDecoration(
        color: selected ? const Color(0xFFF5F9FF) : NeoColors.soft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: selected ? NeoColors.blueEdge : NeoColors.edge,
          width: selected ? 2 : 1,
        ),
      ),
      child: Row(
        mainAxisAlignment: compact
            ? MainAxisAlignment.center
            : MainAxisAlignment.start,
        children: [
          Icon(
            selected ? Icons.radio_button_checked : Icons.radio_button_off,
            size: 16,
            color: NeoColors.primary,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: compact ? 11 : 12,
                fontWeight: FontWeight.w600,
                color: NeoColors.ink,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Ligne cochable (présences, options).
class NeoCheckTile extends StatelessWidget {
  const NeoCheckTile({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  final String label;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => onChanged(!value),
    child: Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: value ? NeoColors.greenSoft : NeoColors.soft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: value ? NeoColors.greenEdge : NeoColors.edge),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: NeoColors.ink,
                  ),
                ),
                if ((subtitle ?? '').isNotEmpty)
                  Text(subtitle!, style: NeoText.muted),
              ],
            ),
          ),
          Checkbox(
            value: value,
            onChanged: (v) => onChanged(v ?? false),
            activeColor: NeoColors.green,
          ),
        ],
      ),
    ),
  );
}

/// Interrupteur ligne (paramètres).
class NeoSwitchRow extends StatelessWidget {
  const NeoSwitchRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.icon,
  });

  final String label;
  final String? subtitle;
  final IconData? icon;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        if (icon != null) ...[
          Icon(icon, size: 20, color: NeoColors.primary),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: NeoText.strong),
              if ((subtitle ?? '').isNotEmpty)
                Text(subtitle!, style: NeoText.muted),
            ],
          ),
        ),
        Switch.adaptive(
          value: value,
          onChanged: onChanged,
          activeTrackColor: NeoColors.green,
        ),
      ],
    ),
  );
}
