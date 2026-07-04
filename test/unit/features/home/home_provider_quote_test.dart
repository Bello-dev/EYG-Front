import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mentor_her/core/models/core_models.dart';
import 'package:mentor_her/features/home/providers/home_provider.dart';

void main() {
  group('HomeNotifier quote navigation', () {
    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer();
    });

    tearDown(() {
      container.dispose();
    });

    test('showNextQuote cycles through quotes', () {
      final notifier = container.read(homeDashboardProvider.notifier);
      notifier.state = HomeState(
        quotes: const [
          QuoteModel(text: 'One'),
          QuoteModel(text: 'Two'),
          QuoteModel(text: 'Three'),
        ],
      );

      notifier.showNextQuote();
      expect(container.read(homeDashboardProvider).currentQuoteIndex, 1);

      notifier.showNextQuote();
      expect(container.read(homeDashboardProvider).currentQuoteIndex, 2);

      notifier.showNextQuote();
      expect(container.read(homeDashboardProvider).currentQuoteIndex, 0);
    });

    test('showPreviousQuote cycles backwards', () {
      final notifier = container.read(homeDashboardProvider.notifier);
      notifier.state = const HomeState(
        quotes: [
          QuoteModel(text: 'One'),
          QuoteModel(text: 'Two'),
        ],
        currentQuoteIndex: 0,
      );

      notifier.showPreviousQuote();
      expect(container.read(homeDashboardProvider).currentQuoteIndex, 1);
    });
  });
}
