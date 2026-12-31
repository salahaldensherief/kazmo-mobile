import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/features/auth/domain/repositories/auth_repository.dart';
import 'forgot_password_state.dart';

class ForgotPasswordCubit extends Cubit<ForgotPasswordState> {
  final AuthRepository _authRepository;

  final TextEditingController emailController = TextEditingController();
  final TextEditingController otpController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmPasswordController =
      TextEditingController();

  final GlobalKey<FormState> forgotFormKey = GlobalKey<FormState>();
  final GlobalKey<FormState> otpFormKey = GlobalKey<FormState>();
  final GlobalKey<FormState> resetFormKey = GlobalKey<FormState>();

  ForgotPasswordCubit(this._authRepository)
    : super(ForgotPasswordState.initial());

  Future<void> sendResetEmail() async {
    if (isClosed ||
        state.status.isLoading ||
        state.step != ForgotPasswordStep.email) {
      return;
    }

    final email = emailController.text.trim();
    if (email.isEmpty) return;

    emit(state.copyWith(status: ForgotPasswordStatus.loading));

    final result = await _authRepository.sendPasswordResetEmail(email);

    if (isClosed) return;
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: ForgotPasswordStatus.failure,
          errorMessage: failure.message,
        ),
      ),
      (_) => emit(
        state.copyWith(
          status: ForgotPasswordStatus.emailSent,
          step: ForgotPasswordStep.otp,
          email: email,
        ),
      ),
    );
  }

  Future<void> verifyOTP() async {
    if (isClosed ||
        state.status.isLoading ||
        state.step != ForgotPasswordStep.otp) {
      return;
    }
    final otp = otpController.text.trim();
    final email = state.email;
    if (otp.isEmpty || email == null) return;

    emit(state.copyWith(status: ForgotPasswordStatus.loading));

    final result = await _authRepository.verifyPasswordResetOTP(
      email: email,
      otp: otp,
    );

    if (isClosed) return;
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: ForgotPasswordStatus.failure,
          errorMessage: failure.message,
        ),
      ),
      (_) => emit(
        state.copyWith(
          status: ForgotPasswordStatus.otpVerified,
          step: ForgotPasswordStep.reset,
        ),
      ),
    );
  }

  Future<void> resetPassword() async {
    if (isClosed ||
        state.status.isLoading ||
        state.step != ForgotPasswordStep.reset) {
      return;
    }
    final password = passwordController.text.trim();
    final confirmPassword = confirmPasswordController.text.trim();

    if (password.isEmpty || password != confirmPassword) {
      emit(
        state.copyWith(
          status: ForgotPasswordStatus.failure,
          errorMessage: AppStrings.passwordsDoNotMatch.tr(),
        ),
      );
      return;
    }

    emit(state.copyWith(status: ForgotPasswordStatus.loading));

    final result = await _authRepository.resetPassword(password);

    if (isClosed) return;
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: ForgotPasswordStatus.failure,
          errorMessage: failure.message,
        ),
      ),
      (_) => emit(state.copyWith(status: ForgotPasswordStatus.success)),
    );
  }

  @override
  Future<void> close() {
    emailController.dispose();
    otpController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    return super.close();
  }
}
