import 'package:dartz/dartz.dart';
import 'package:kazmo/core/error/failures.dart';
import 'package:kazmo/features/tournaments/domain/entities/tournament_entity.dart';
import 'package:kazmo/features/tournaments/domain/repositories/tournaments_repository.dart';

class GetHomeTournamentUseCase {
  final TournamentsRepository repository;

  GetHomeTournamentUseCase(this.repository);

  Future<Either<Failure, TournamentEntity?>> call() {
    return repository.getHomeTournament();
  }
}
