import 'package:equatable/equatable.dart';

enum OnboardingTeaserKind { arenaLive, instantSlot, vipRewards }

class OnboardingSlideData extends Equatable {
  final String image;
  final String title;
  final String description;
  final OnboardingTeaserKind teaserKind;

  const OnboardingSlideData({
    required this.image,
    required this.title,
    required this.description,
    required this.teaserKind,
  });

  @override
  List<Object?> get props => [image, title, description, teaserKind];
}
