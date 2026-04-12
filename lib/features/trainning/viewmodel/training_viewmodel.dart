import 'package:flutter/foundation.dart';

/// Legacy compatibility viewmodel.
///
/// The active LMS flow is now driven by Riverpod state in
/// trainning/providers/training_provider.dart.
///
/// Keep this class only while older UI layers are being phased out.
class TrainingViewModel extends ChangeNotifier {
  String? _errorMessage;

  String? get errorMessage => _errorMessage;

  Future<void> loadTrainingData() async {
    _errorMessage =
        'Deprecated API: use trainingProvider.loadCourses/loadCourseDetail.';
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
