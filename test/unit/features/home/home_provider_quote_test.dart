import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mentor_her/core/models/core_models.dart';
import 'package:mentor_her/features/home/providers/home_provider.dart';

void main() {
  void setQuotes(ProviderContainer container, List<QuoteModel> quotes) {
    container.read(homeDashboardProvider.notifier).state = HomeState(
      quotes: quotes,
    );
  }

  void advance(ProviderContainer container) =>
      container.read(homeDashboardProvider.notifier).showNextQuote();

  void retreat(ProviderContainer container) =>
      container.read(homeDashboardProvider.notifier).showPreviousQuote();

  group('HomeNotifier quote navigation', () {
    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer();
    });

    tearDown(() {
      container.dispose();
    });

    test('showNextQuote cycles through quotes', () {
      setQuotes(container, const [
        QuoteModel(text: 'One'),
        QuoteModel(text: 'Two'),
        QuoteModel(text: 'Three'),
      ]);
      advance(container);

      expect(container.read(homeDashboardProvider).currentQuoteIndex, 1);
      advance(container);
      expect(container.read(homeDashboardProvider).currentQuoteIndex, 2);

      advance(container);
      expect(container.read(homeDashboardProvider).currentQuoteIndex, 0);
    });

    test('showPreviousQuote cycles backwards', () {
      setQuotes(container, const [
        QuoteModel(text: 'One'),
        QuoteModel(text: 'Two'),
      ]);
      retreat(container);
      expect(container.read(homeDashboardProvider).currentQuoteIndex, 1);
    });
  });
}
