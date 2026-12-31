import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kazmo/core/error/failures.dart';
import 'package:kazmo/features/auth/domain/repositories/auth_repository.dart';
import 'package:kazmo/features/auth/presentation/forgot_password/forgot_password_cubit.dart';
import 'package:kazmo/features/favorites/domain/repositories/favorites_repository.dart';
import 'package:kazmo/features/favorites/presentation/favorites_cubit.dart';
import 'package:kazmo/features/notifications/presentation/notification_target.dart';
import 'package:mocktail/mocktail.dart';

import 'package:kazmo/features/auth/presentation/sign_up/signup_cubit.dart';
import 'package:kazmo/features/profile/domain/repositories/profile_repository.dart';

class _Profile extends Mock implements ProfileRepository {}

class _Auth extends Mock implements AuthRepository {}

class _Favorites extends Mock implements FavoritesRepository {}

void main() {
  test(
    'OTP resend ignores duplicate taps and can recover from failure',
    () async {
      final repo = _Auth();
      final cubit = SignupCubit(repo, _Profile());
      addTearDown(cubit.close);
      const email = 'otp@example.test';
      cubit.emailController.text = email;
      final pending = Completer<Either<Failure, void>>();
      when(() => repo.resendSignupOTP(email)).thenAnswer((_) => pending.future);
      final first = cubit.resendSignupOTP();
      expect(await cubit.resendSignupOTP(), isFalse);
      pending.complete(const Left(ServerFailure('failed')));
      expect(await first, isFalse);
      when(
        () => repo.resendSignupOTP(email),
      ).thenAnswer((_) async => const Right(null));
      expect(await cubit.resendSignupOTP(), isTrue);
      verify(() => repo.resendSignupOTP(email)).called(2);
    },
  );
  test('ignore malformed targets and prefer explicit identifiers', () {
    const keys = ['booking_id', 'target_id', 'id'];
    expect(
      notificationTarget({
        'booking_id': {},
        'target_id': ' ab-1 ',
        'id': 'other',
      }, keys),
      'ab-1',
    );
    for (final id in [
      '../route',
      'null',
      '  ',
      'x?redirect=1',
      true,
      ['abc'],
    ]) {
      expect(notificationTarget({'booking_id': id}, keys), isEmpty);
    }
  });

  test(
    'OTP submit deduplicates and ignores completion after dismissal',
    () async {
      final repo = _Auth();
      final result = Completer<Either<Failure, void>>();
      when(
        () => repo.sendPasswordResetEmail('a@example.invalid'),
      ).thenAnswer((_) async => const Right(null));
      when(
        () => repo.verifyPasswordResetOTP(
          email: 'a@example.invalid',
          otp: '123456',
        ),
      ).thenAnswer((_) => result.future);
      final cubit = ForgotPasswordCubit(repo);
      cubit.emailController.text = 'a@example.invalid';
      await cubit.sendResetEmail();
      cubit.otpController.text = '123456';
      final first = cubit.verifyOTP();
      await cubit.verifyOTP();
      await cubit.close();
      result.complete(const Right(null));
      await first;
      verify(
        () => repo.verifyPasswordResetOTP(
          email: 'a@example.invalid',
          otp: '123456',
        ),
      ).called(1);
    },
  );

  test(
    'failed removal restores only its own favorite, repeated taps send once',
    () async {
      final repo = _Favorites();
      when(
        repo.getFavoriteIds,
      ).thenAnswer((_) async => const Right(['a', 'b']));
      final result = Completer<Either<Failure, void>>();
      when(() => repo.removeFavorite('a')).thenAnswer((_) => result.future);
      when(
        () => repo.removeFavorite('b'),
      ).thenAnswer((_) async => const Right(null));
      final cubit = FavoritesCubit(repo);
      addTearDown(cubit.close);
      await Future<void>.delayed(Duration.zero);
      final first = cubit.toggleFavorite('a');
      await cubit.toggleFavorite('a');
      await cubit.toggleFavorite('b');
      result.complete(const Left(ServerFailure('failed')));
      await first;
      expect(cubit.state.favoriteIds, ['a']);
      verify(() => repo.removeFavorite('a')).called(1);
      verifyNever(() => repo.addFavorite('a'));
    },
  );
}
