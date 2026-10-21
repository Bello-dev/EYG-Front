import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
    final token = await hqStepUp(
      context,
      ref,
      title: context.tr(
        active ? 'admin.quotes_activate' : 'admin.quotes_deactivate',
      ),
    );
    if (token == null || !mounted) return;
    setState(() => _busyId = quote.id);
    try {
      await ref
          .read(adminRepositoryProvider)
          .updateDailyQuote(quote.id, isActive: active, stepUpToken: token);
      ref.invalidate(adminDailyQuotesProvider);
    } catch (e) {
      if (mounted) {
        showMaquetteToast(
          context,
          context.tr('admin.quotes_action_failed', namedArgs: {'error': '$e'}),
          icon: Icons.error_outline,
        );
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _delete(AdminDailyQuoteModel quote) async {
    final ok = await showNeoConfirm(
      context,
      title: context.tr('admin.quotes_delete_title'),
      message:
          '« ${quote.textContentFr.isEmpty ? quote.textContent : quote.textContentFr} »',
      danger: true,
      confirmLabel: context.tr('common.delete'),
    );
    if (!ok || !mounted) return;
    final token = await hqStepUp(
      context,
      ref,
      title: context.tr('admin.quotes_delete_action'),
    );
    if (token == null || !mounted) return;
    setState(() => _busyId = quote.id);
    try {
      await ref
          .read(adminRepositoryProvider)
          .deleteDailyQuote(quote.id, stepUpToken: token);
      ref.invalidate(adminDailyQuotesProvider);
      if (mounted) {
        showMaquetteToast(
          context,
          context.tr('admin.quotes_deleted'),
          icon: Icons.delete_outline,
        );
      }
    } catch (e) {
      if (mounted) {
        showMaquetteToast(
          context,
          context.tr('admin.quotes_delete_failed', namedArgs: {'error': '$e'}),
          icon: Icons.error_outline,
        );
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _add() async {
    final created = await showMaquetteDrawer<bool>(
      context,
      builder: (ctx) => const _QuoteFormBody(),
    );
    if (created == true) ref.invalidate(adminDailyQuotesProvider);
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(adminDailyQuotesProvider);
    final quotes = async.valueOrNull ?? const <AdminDailyQuoteModel>[];
    return NeoPageScaffold(
      eyebrow: context.tr('admin.courses_eyebrow'),
      title: context.tr('admin.quotes_title'),
      subtitle: context.tr('admin.quotes_subtitle'),
      navIndex: 0,
      onRefresh: () async {
        ref.invalidate(adminDailyQuotesProvider);
        await ref.read(adminDailyQuotesProvider.future);
      },
      actions: [
        NeoIconButton(
          icon: Icons.add,
          tooltip: context.tr('admin.quotes_add'),
          onTap: _add,
        ),
      ],
      children: [
        if (async.isLoading && quotes.isEmpty)
          const NeoLoadingState()
        else if (async.hasError && quotes.isEmpty)
          NeoErrorState(
            message: '${async.error}',
            onRetry: () => ref.invalidate(adminDailyQuotesProvider),
          )
        else if (quotes.isEmpty)
          NeoEmptyState(
            icon: Icons.format_quote,
            title: context.tr('admin.quotes_empty'),
            message: context.tr('admin.quotes_empty_hint'),
            action: LedgeButton(
              label: context.tr('admin.quotes_add'),
              icon: Icons.add,
              color: NeoColors.primary,
              ledge: NeoColors.ledgeBlue,
              onPressed: _add,
            ),
          )
        else
          for (final quote in quotes)
            NeoCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '« ${quote.textContentFr.isEmpty ? quote.textContent : quote.textContentFr} »',
                    style: NeoText.body.copyWith(
                      fontStyle: FontStyle.italic,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (quote.textContentEn.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text('EN · ${quote.textContentEn}', style: NeoText.muted),
                  ],
                  const SizedBox(height: 6),
                  Text(
                    context.tr(
                      'admin.quotes_period',
                      namedArgs: {
                        'author': quote.author.isEmpty
                            ? 'Omundu'
                            : quote.author,
                        'start': DateFormat(
                          'd MMM',
                          context.locale.toString(),
                        ).format(quote.startsAt.toLocal()),
                        'end': DateFormat(
                          'd MMM yyyy',
                          context.locale.toString(),
                        ).format(quote.expiresAt.toLocal()),
                      },
                    ),
                    style: NeoText.muted.copyWith(fontSize: 10.5),
                  ),
                  const SizedBox(height: 6),
                  if (_busyId == quote.id)
                    const LinearProgressIndicator(minHeight: 3)
                  else
                    Row(
                      children: [
                        NeoStatusPill(
                          label: context.tr(
                            quote.isExpired
                                ? 'admin.quotes_expired'
                                : (quote.isActive
                                      ? 'admin.users_status_active'
                                      : 'admin.users_status_inactive'),
                          ),
                          tone: quote.isExpired
                              ? NeoTone.neutral
                              : (quote.isActive
                                    ? NeoTone.success
                                    : NeoTone.warning),
                        ),
                        const Spacer(),
                        Switch.adaptive(
                          value: quote.isActive,
                          activeTrackColor: NeoColors.green,
                          onChanged: (v) => _toggle(quote, v),
                        ),
                        NeoIconButton(
                          icon: Icons.delete_outline,
                          color: NeoColors.accent,
                          tooltip: context.tr('common.delete'),
                          onTap: () => _delete(quote),
                        ),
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
      setState(() => _error = context.tr('admin.quotes_bilingual_required'));
      return;
    }
    if (!_expiresAt.isAfter(_startsAt)) {
      setState(() => _error = context.tr('admin.quotes_invalid_period'));
      return;
    }
    final token = await hqStepUp(
      context,
      ref,
      title: context.tr('admin.quotes_publish'),
    );
    if (token == null || !mounted) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(adminRepositoryProvider)
          .createDailyQuote(
            textContentFr: _fr.text.trim(),
            textContentEn: _en.text.trim(),
            author: _author.text.trim().isEmpty ? null : _author.text.trim(),
            startsAt: _startsAt,
            expiresAt: _expiresAt,
            stepUpToken: token,
          );
      if (mounted) {
        Navigator.pop(context, true);
        showMaquetteToast(
          context,
          context.tr('admin.quotes_published'),
          icon: Icons.format_quote,
        );
      }
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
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
            eyebrow: context.tr('admin.courses_eyebrow'),
            eyebrowColor: NeoColors.primary,
            title: context.tr('admin.quotes_new'),
          ),
          NeoTextField(
            controller: _fr,
            label: context.tr('admin.quotes_text_fr_label'),
            minLines: 2,
            maxLines: 4,
          ),
          const SizedBox(height: 10),
          NeoTextField(
            controller: _en,
            label: context.tr('admin.quotes_text_en_label'),
            minLines: 2,
            maxLines: 4,
          ),
          const SizedBox(height: 10),
          NeoTextField(
            controller: _author,
            label: context.tr('admin.quotes_author_label'),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: NeoDateField(
                  label: context.tr('admin.quotes_start'),
                  value: _startsAt,
                  firstDate: DateTime.now().subtract(const Duration(days: 1)),
                  onChanged: (v) => setState(() => _startsAt = v),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: NeoDateField(
                  label: context.tr('admin.quotes_end'),
                  value: _expiresAt,
                  firstDate: DateTime.now(),
                  onChanged: (v) => setState(() => _expiresAt = v),
                ),
              ),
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
            label: _saving ? '…' : context.tr('admin.quotes_publish'),
            color: NeoColors.primary,
            ledge: NeoColors.ledgeBlue,
            onPressed: _saving ? () {} : _save,
          ),
        ],
      ),
    ),
  );
}
