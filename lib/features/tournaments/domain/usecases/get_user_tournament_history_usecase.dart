import 'package:dartz/dartz.dart';
import 'package:kazmo/core/error/failures.dart';
import 'package:kazmo/features/tournaments/domain/entities/user_tournament_participation_entity.dart';
import 'package:kazmo/features/tournaments/domain/repositories/tournaments_repository.dart';

class GetUserTournamentHistoryUseCase {
  final TournamentsRepository repository;

  GetUserTournamentHistoryUseCase(this.repository);

  Future<Either<Failure, List<UserTournamentParticipationEntity>>> call(
    String userId,
  ) {
    return repository.getUserTournamentHistory(userId);
  }
}
