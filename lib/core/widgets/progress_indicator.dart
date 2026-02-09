import 'package:flutter/material.dart';

/// Progress Indicator Widget
///
/// Displays a row of dots to indicate progress.
class ProgressIndicatorWidget extends StatelessWidget {
  final int currentStep;
  final int totalSteps;

  const ProgressIndicatorWidget({
    Key? key,
    required this.currentStep,
    required this.totalSteps,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(
        totalSteps,
        (index) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2.0),
          child: Icon(
            Icons.circle,
            size: 8,
            color: index == currentStep ? Colors.blue : Colors.grey,
          ),
        ),
      ),
    );
  }
}
