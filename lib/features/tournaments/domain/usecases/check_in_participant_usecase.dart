import 'package:dartz/dartz.dart';
import 'package:kazmo/core/error/failures.dart';
import '../entities/tournament_entity.dart';
import '../repositories/tournaments_repository.dart';

class CheckInParticipantUseCase {
  final TournamentsRepository repository;

  CheckInParticipantUseCase(this.repository);

  Future<Either<Failure, TournamentParticipantEntity?>> call(
    String participantId,
  ) {
    return repository.checkInParticipant(participantId);
  }
}
