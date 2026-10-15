import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/neo/neo.dart';
import '../../admin/model/admin_models.dart';
import '../../admin/provider/admin_provider.dart';
import '../hq_common.dart';

/// Citations du jour : ajout, activation et suppression (confirmées par PIN).
class HqQuotesView extends ConsumerStatefulWidget {
  const HqQuotesView({super.key});

  @override
  ConsumerState<HqQuotesView> createState() => _HqQuotesViewState();
}

class _HqQuotesViewState extends ConsumerState<HqQuotesView> {
  String? _busyId;

  Future<void> _toggle(AdminDailyQuoteModel quote, bool active) async {
    final token = await hqStepUp(context, ref, title: active ? 'Activer la citation' : 'Désactiver la citation');
    if (token == null || !mounted) return;
    setState(() => _busyId = quote.id);
    try {
      await ref.read(adminRepositoryProvider).updateDailyQuote(quote.id, isActive: active, stepUpToken: token);
      ref.invalidate(adminDailyQuotesProvider);
    } catch (e) {
      if (mounted) showMaquetteToast(context, 'Action impossible : $e', icon: Icons.error_outline);
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _delete(AdminDailyQuoteModel quote) async {
    final ok = await showNeoConfirm(context, title: 'Supprimer cette citation ?', message: '« ${quote.textContentFr.isEmpty ? quote.textContent : quote.textContentFr} »', danger: true, confirmLabel: 'Supprimer');
    if (!ok || !mounted) return;
    final token = await hqStepUp(context, ref, title: 'Supprimer la citation');
    if (token == null || !mounted) return;
    setState(() => _busyId = quote.id);
    try {
      await ref.read(adminRepositoryProvider).deleteDailyQuote(quote.id, stepUpToken: token);
      ref.invalidate(adminDailyQuotesProvider);
      if (mounted) showMaquetteToast(context, 'Citation supprimée.', icon: Icons.delete_outline);
    } catch (e) {
      if (mounted) showMaquetteToast(context, 'Suppression impossible : $e', icon: Icons.error_outline);
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _add() async {
    final created = await showMaquetteDrawer<bool>(context, builder: (ctx) => const _QuoteFormBody());
    if (created == true) ref.invalidate(adminDailyQuotesProvider);
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(adminDailyQuotesProvider);
    final quotes = async.valueOrNull ?? const <AdminDailyQuoteModel>[];
    return NeoPageScaffold(
      eyebrow: 'Contenus',
      title: 'Citations du jour',
      subtitle: 'Affichées en bas de chaque accueil',
      navIndex: 0,
      onRefresh: () async {
        ref.invalidate(adminDailyQuotesProvider);
        await ref.read(adminDailyQuotesProvider.future);
      },
      actions: [NeoIconButton(icon: Icons.add, tooltip: 'Ajouter', onTap: _add)],
      children: [
        if (async.isLoading && quotes.isEmpty)
          const NeoLoadingState()
        else if (async.hasError && quotes.isEmpty)
          NeoErrorState(message: '${async.error}', onRetry: () => ref.invalidate(adminDailyQuotesProvider))
        else if (quotes.isEmpty)
          NeoEmptyState(
            icon: Icons.format_quote,
            title: 'Aucune citation',
            message: 'Ajoutez une première citation en français et en anglais.',
            action: LedgeButton(label: 'Ajouter une citation', icon: Icons.add, color: NeoColors.primary, ledge: NeoColors.ledgeBlue, onPressed: _add),
          )
        else
          for (final quote in quotes)
            NeoCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('« ${quote.textContentFr.isEmpty ? quote.textContent : quote.textContentFr} »', style: NeoText.body.copyWith(fontStyle: FontStyle.italic, fontWeight: FontWeight.w600)),
                  if (quote.textContentEn.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text('EN · ${quote.textContentEn}', style: NeoText.muted),
                  ],
                  const SizedBox(height: 6),
                  Text(
                    '${quote.author.isEmpty ? 'Omundu' : quote.author} · du ${DateFormat('d MMM', 'fr').format(quote.startsAt.toLocal())} au ${DateFormat('d MMM yyyy', 'fr').format(quote.expiresAt.toLocal())}',
                    style: NeoText.muted.copyWith(fontSize: 10.5),
                  ),
                  const SizedBox(height: 6),
                  if (_busyId == quote.id)
                    const LinearProgressIndicator(minHeight: 3)
                  else
                    Row(
                      children: [
                        NeoStatusPill(
                          label: quote.isExpired ? 'Expirée' : (quote.isActive ? 'Active' : 'Inactive'),
                          tone: quote.isExpired ? NeoTone.neutral : (quote.isActive ? NeoTone.success : NeoTone.warning),
                        ),
                        const Spacer(),
                        Switch.adaptive(value: quote.isActive, activeTrackColor: NeoColors.green, onChanged: (v) => _toggle(quote, v)),
                        NeoIconButton(icon: Icons.delete_outline, color: NeoColors.accent, tooltip: 'Supprimer', onTap: () => _delete(quote)),
                      ],
                    ),
                ],
              ),
            ),
      ],
    );
  }
}

class _QuoteFormBody extends ConsumerStatefulWidget {
  const _QuoteFormBody();

  @override
  ConsumerState<_QuoteFormBody> createState() => _QuoteFormBodyState();
}

class _QuoteFormBodyState extends ConsumerState<_QuoteFormBody> {
  final _fr = TextEditingController();
  final _en = TextEditingController();
  final _author = TextEditingController(text: 'Omundu');
  var _startsAt = DateTime.now();
  var _expiresAt = DateTime.now().add(const Duration(days: 1));
  var _saving = false;
  String? _error;

  @override
  void dispose() {
    _fr.dispose();
    _en.dispose();
    _author.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_fr.text.trim().isEmpty || _en.text.trim().isEmpty) {
      setState(() => _error = 'Le texte français et le texte anglais sont obligatoires.');
      return;
    }
    if (!_expiresAt.isAfter(_startsAt)) {
      setState(() => _error = 'La fin doit être après le début.');
      return;
    }
    final token = await hqStepUp(context, ref, title: 'Publier la citation');
    if (token == null || !mounted) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(adminRepositoryProvider).createDailyQuote(
            textContentFr: _fr.text.trim(),
            textContentEn: _en.text.trim(),
            author: _author.text.trim().isEmpty ? null : _author.text.trim(),
            startsAt: _startsAt,
            expiresAt: _expiresAt,
            stepUpToken: token,
          );
      if (mounted) {
        Navigator.pop(context, true);
        showMaquetteToast(context, 'Citation publiée.', icon: Icons.format_quote);
      }
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: MaquetteDrawerCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const NeoDrawerHeader(eyebrow: 'Contenus', eyebrowColor: NeoColors.primary, title: 'Nouvelle citation'),
            NeoTextField(controller: _fr, label: 'Texte en français :', minLines: 2, maxLines: 4),
            const SizedBox(height: 10),
            NeoTextField(controller: _en, label: 'Texte en anglais :', minLines: 2, maxLines: 4),
            const SizedBox(height: 10),
            NeoTextField(controller: _author, label: 'Auteur :'),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: NeoDateField(label: 'Début :', value: _startsAt, firstDate: DateTime.now().subtract(const Duration(days: 1)), onChanged: (v) => setState(() => _startsAt = v))),
                const SizedBox(width: 8),
                Expanded(child: NeoDateField(label: 'Fin :', value: _expiresAt, firstDate: DateTime.now(), onChanged: (v) => setState(() => _expiresAt = v))),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              NeoStatusPill(label: _error!, tone: NeoTone.danger),
            ],
            const SizedBox(height: 14),
            LedgeButton(
              expand: true,
              icon: Icons.publish,
              label: _saving ? '…' : 'Publier la citation',
              color: NeoColors.primary,
              ledge: NeoColors.ledgeBlue,
              onPressed: _saving ? () {} : _save,
            ),
          ],
        ),
      ),
    );
  }
}
