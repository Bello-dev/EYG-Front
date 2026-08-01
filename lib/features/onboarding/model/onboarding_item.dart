/// Onboarding Item Model
///
/// Plain data class representing an onboarding slide.
class OnboardingItem {
  /// Creates an onboarding item
  const OnboardingItem({
    required this.id,
    required this.title,
    required this.description,
    required this.imagePath,
    this.animationPath,
  });

  /// Unique identifier
  final String id;

  /// Title text displayed on the slide
  final String title;

  /// Description text
  final String description;

  /// Image asset path
  final String imagePath;

  /// Optional animation asset path (Lottie)
  final String? animationPath;

  /// Creates a copy with optional overrides
  OnboardingItem copyWith({
    String? id,
    String? title,
    String? description,
    String? imagePath,
    String? animationPath,
  }) => OnboardingItem(
    id: id ?? this.id,
    title: title ?? this.title,
    description: description ?? this.description,
    imagePath: imagePath ?? this.imagePath,
    animationPath: animationPath ?? this.animationPath,
  );

  @override
  String toString() => 'OnboardingItem(id: $id, title: $title)';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is OnboardingItem && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
