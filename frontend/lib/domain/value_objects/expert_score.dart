import 'package:equatable/equatable.dart';

final class ExpertScore extends Equatable {
  final double rating;
  final int totalJobs;
  final int completedOnTime;

  const ExpertScore({
    required this.rating,
    this.totalJobs = 0,
    this.completedOnTime = 0,
  });

  double get onTimeRate => totalJobs > 0 ? completedOnTime / totalJobs : 0.0;

  ExpertScore incrementWithCompletion() => ExpertScore(
        rating: rating,
        totalJobs: totalJobs + 1,
        completedOnTime: completedOnTime + 1,
      );

  ExpertScore incrementWithDelay() => ExpertScore(
        rating: rating,
        totalJobs: totalJobs + 1,
        completedOnTime: completedOnTime,
      );

  ExpertScore withNewRating(double newRating) {
    final totalRating = rating * totalJobs + newRating;
    return ExpertScore(
      rating: (totalRating / (totalJobs + 1)).clamp(0.0, 5.0),
      totalJobs: totalJobs + 1,
      completedOnTime: completedOnTime,
    );
  }

  @override
  List<Object?> get props => [rating, totalJobs, completedOnTime];
}