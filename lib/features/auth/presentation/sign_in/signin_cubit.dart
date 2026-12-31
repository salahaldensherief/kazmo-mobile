import 'dart:async';
import 'package:kazmo/art_core/app_strings.dart';
import 'package:easy_localization/easy_localization.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kazmo/art_core/utils/app_logger.dart';
import 'package:kazmo/core/cache/preference_manager.dart';
import 'package:kazmo/core/di.dart';
import 'package:kazmo/features/auth/data/services/post_auth_location_sync.dart';
import 'package:kazmo/features/profile/data/models/claim_referral_result.dart';
import 'signin_state.dart';

import '../../domain/repositories/auth_repository.dart';
import 'package:kazmo/features/profile/domain/repositories/profile_repository.dart';
import '../../../../core/notifications/push_notification_service.dart';
import '../../../../core/config/local_acceptance.dart';

class SignInCubit extends Cubit<LoginState> {
  final AuthRepository _authRepository;
  final ProfileRepository _profileRepository;

  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final GlobalKey<FormState> formKey = GlobalKey<FormState>();

  SignInCubit(this._authRepository, this._profileRepository)
    : super(LoginState.init());

  Future<void> _syncFcmToken() async {
    try {
      final token = await PushNotificationService.instance.getToken();
      if (token != null && token.isNotEmpty) {
        await _profileRepository.updateFcmToken(token);
      }
    } on Object catch (e) {
      AppLogger.debug('[SignInCubit] Post-login FCM sync skipped: $e');
    }
  }

  Future<void> _claimPendingReferralCode() async {
    try {
      if (!sl.isRegistered<PreferenceManager>()) return;
      final preferences = sl<PreferenceManager>();
      final pendingCode = preferences.getPendingReferralCode();
      if (pendingCode.isEmpty) return;

      final result = await _profileRepository.claimReferralCode(pendingCode);
      await result.fold((_) async {}, (claimResult) async {
        if (claimResult.status == ClaimReferralStatus.success ||
            claimResult.status == ClaimReferralStatus.alreadyClaimed ||
            claimResult.status == ClaimReferralStatus.invalidCode) {
          await preferences.clearPendingReferralCode();
        }
      });
    } on Object catch (e) {
      AppLogger.debug('[SignInCubit] Pending referral claim skipped: $e');
    }
  }

  Future<void> _onLoginSuccess() async {
    if (!localAcceptance) {
      unawaited(_syncFcmToken());
    }
    unawaited(_claimPendingReferralCode());
    if (!localAcceptance) {
      unawaited(PostAuthLocationSync.run(_profileRepository, label: 'login'));
    }
  }

  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) async {
    if (isClosed || state.status == LoginStatus.loading) return;
    emit(state.copyWith(status: LoginStatus.loading));

    try {
      final result = await _authRepository.signInWithEmail(
        email: email,
        password: password,
      );

      if (isClosed) return;

      await result.fold<Future<void>>(
        (failure) async {
          if (!isClosed) {
            emit(
              state.copyWith(
                status: LoginStatus.failure,
                errorMessage: failure.message,
              ),
            );
          }
        },
        (user) async {
          if (!user.isNewUser) await _onLoginSuccess();
          if (!isClosed) {
            emit(
              state.copyWith(
                status: user.isNewUser
                    ? LoginStatus.successSocial
                    : LoginStatus.success,
                params: user,
              ),
            );
          }
        },
      );
    } on Object catch (e) {
      AppLogger.error('SIGNIN_CUBIT_UNEXPECTED_ERROR (Email)', e);
      if (!isClosed) {
        emit(
          state.copyWith(
            status: LoginStatus.failure,
            errorMessage: AppStrings.somethingWentWrong.tr(),
          ),
        );
      }
    }
  }

  Future<void> signInWithGoogle() async {
    if (isClosed || state.status == LoginStatus.loading) return;
    emit(state.copyWith(status: LoginStatus.loading));

    try {
      final result = await _authRepository.signInWithGoogle();

      if (isClosed) return;

      await result.fold<Future<void>>(
        (failure) async {
          if (isClosed) return;
          final lower = failure.message.toLowerCase();
          if (lower.contains('cancelled') ||
              lower.contains('canceled') ||
              failure.message.contains('GoogleSignInCancelledException')) {
            emit(state.copyWith(status: LoginStatus.initial));
          } else {
            emit(
              state.copyWith(
                status: LoginStatus.failure,
                errorMessage: failure.message,
              ),
            );
          }
        },
        (user) async {
          if (!user.isNewUser) await _onLoginSuccess();
          if (!isClosed) {
            emit(
              state.copyWith(
                status: user.isNewUser
                    ? LoginStatus.successSocial
                    : LoginStatus.success,
                params: user,
              ),
            );
          }
        },
      );
    } on Object catch (e) {
      AppLogger.error('SIGNIN_CUBIT_UNEXPECTED_ERROR (Google)', e);
      if (!isClosed) {
        emit(
          state.copyWith(
            status: LoginStatus.failure,
            errorMessage: AppStrings.somethingWentWrong.tr(),
          ),
        );
      }
    }
  }

  Future<void> signInWithFacebook() async {
    if (isClosed || state.status == LoginStatus.loading) return;
    emit(state.copyWith(status: LoginStatus.loading));

    try {
      final result = await _authRepository.signInWithFacebook();

      if (isClosed) return;

      await result.fold<Future<void>>(
        (failure) async {
          if (isClosed) return;
          final lower = failure.message.toLowerCase();
          if (lower.contains('cancelled') || lower.contains('canceled')) {
            emit(state.copyWith(status: LoginStatus.initial));
          } else {
            emit(
              state.copyWith(
                status: LoginStatus.failure,
                errorMessage: failure.message,
              ),
            );
          }
        },
        (user) async {
          if (!user.isNewUser) await _onLoginSuccess();
          if (!isClosed) {
            emit(
              state.copyWith(
                status: user.isNewUser
                    ? LoginStatus.successSocial
                    : LoginStatus.success,
                params: user,
              ),
            );
          }
        },
      );
    } on Object catch (e) {
      AppLogger.error('SIGNIN_CUBIT_UNEXPECTED_ERROR (Facebook)', e);
      if (!isClosed) {
        emit(
          state.copyWith(
            status: LoginStatus.failure,
            errorMessage: AppStrings.somethingWentWrong.tr(),
          ),
        );
      }
    }
  }

  void reset() {
    if (!isClosed) emit(LoginState.init());
  }

  @override
  Future<void> close() {
    emailController.dispose();
    passwordController.dispose();
    return super.close();
  }
}
