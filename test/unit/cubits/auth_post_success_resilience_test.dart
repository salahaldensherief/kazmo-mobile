import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:playspot/features/auth/data/models/auth_params.dart';
import 'package:playspot/features/auth/data/models/user_model.dart';
import 'package:playspot/features/auth/domain/repositories/auth_repository.dart';
import 'package:playspot/features/auth/presentation/sign_in/signin_cubit.dart';
import 'package:playspot/features/auth/presentation/sign_in/signin_state.dart';
import 'package:playspot/features/auth/presentation/sign_up/signup_cubit.dart';
import 'package:playspot/features/auth/presentation/sign_up/signup_state.dart';
import 'package:playspot/features/profile/domain/repositories/profile_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockProfileRepository extends Mock implements ProfileRepository {}

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    registerFallbackValue(CompleteProfileParams(userId: '', phone: ''));
  });

  const user = UserModel(
    id: 'user-1',
    name: 'Test User',
    email: 'test@kazmo.eg',
    phone: '01012345678',
    isNewUser: false,
  );

  test(
    'SignInCubit emits success even when updateFcmToken throws PGRST202',
    () async {
      final authRepo = _MockAuthRepository();
      final profileRepo = _MockProfileRepository();

      when(
        () => authRepo.signInWithEmail(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenAnswer((_) async => const Right(user));
      when(() => profileRepo.updateFcmToken(any())).thenThrow(
        const PostgrestException(
          message: 'Could not find function register_my_device_token',
          code: 'PGRST202',
        ),
      );

      final cubit = SignInCubit(authRepo, profileRepo);
      addTearDown(cubit.close);

      await cubit.signInWithEmail(
        email: 'test@kazmo.eg',
        password: 'password123',
      );

      expect(cubit.state.status, LoginStatus.success);
      expect(cubit.state.params.id, 'user-1');
    },
  );

  test(
    'SignupCubit.completeProfile emits success even when updateFcmToken throws PGRST202',
    () async {
      final authRepo = _MockAuthRepository();
      final profileRepo = _MockProfileRepository();

      when(
        () => authRepo.completeProfile(any()),
      ).thenAnswer((_) async => const Right(user));
      when(() => profileRepo.updateFcmToken(any())).thenThrow(
        const PostgrestException(
          message: 'Could not find function register_my_device_token',
          code: 'PGRST202',
        ),
      );

      final cubit = SignupCubit(authRepo, profileRepo);
      addTearDown(cubit.close);
      cubit.phoneController.text = '01012345678';

      await cubit.completeProfile(userId: 'user-1');

      expect(cubit.state.status, SignupStatus.success);
      expect(cubit.state.params.id, 'user-1');
    },
  );
}
