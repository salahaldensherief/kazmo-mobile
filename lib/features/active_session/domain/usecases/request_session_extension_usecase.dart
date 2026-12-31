import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/extension_availability.dart';
import '../repositories/active_session_repository.dart';

class RequestSessionExtensionUseCase {
  final ActiveSessionRepository repository;

  RequestSessionExtensionUseCase(this.repository);

  Future<Either<Failure, void>> call({
    required String bookingId,
    required int requestedMinutes,
  }) {
    return repository.requestExtension(
      bookingId: bookingId,
      requestedMinutes: requestedMinutes,
    );
  }

  Future<Either<Failure, double?>> quote({
    required String bookingId,
    required int requestedMinutes,
  }) {
    return repository.quoteExtension(
      bookingId: bookingId,
      requestedMinutes: requestedMinutes,
    );
  }

  Future<Either<Failure, ExtensionAvailability?>> checkAvailability({
    required String bookingId,
    required int additionalMinutes,
  }) {
    return repository.checkExtensionAvailability(
      bookingId: bookingId,
      additionalMinutes: additionalMinutes,
    );
  }
}
