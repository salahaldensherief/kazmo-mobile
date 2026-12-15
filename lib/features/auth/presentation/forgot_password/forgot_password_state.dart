import 'package:equatable/equatable.dart';

enum ForgotPasswordStep { email, otp, reset }

enum ForgotPasswordStatus {
  initial,
  loading,
  emailSent,
  otpVerified,
  success,
  failure,
}

extension ForgotPasswordStatusX on ForgotPasswordStatus {
  bool get isInitial => this == ForgotPasswordStatus.initial;
  bool get isLoading => this == ForgotPasswordStatus.loading;
  bool get isEmailSent => this == ForgotPasswordStatus.emailSent;
  bool get isOtpVerified => this == ForgotPasswordStatus.otpVerified;
  bool get isSuccess => this == ForgotPasswordStatus.success;
  bool get isFailure => this == ForgotPasswordStatus.failure;
}

class ForgotPasswordState extends Equatable {
  final ForgotPasswordStatus status;
  final ForgotPasswordStep step;
  final String? errorMessage;
  final String? email;

  const ForgotPasswordState({
    required this.status,
    this.step = ForgotPasswordStep.email,
    this.errorMessage,
    this.email,
  });

  factory ForgotPasswordState.initial() => const ForgotPasswordState(
    status: ForgotPasswordStatus.initial,
    step: ForgotPasswordStep.email,
  );

  ForgotPasswordState copyWith({
    ForgotPasswordStatus? status,
    ForgotPasswordStep? step,
    String? errorMessage,
    String? email,
  }) {
    return ForgotPasswordState(
      status: status ?? this.status,
      step: step ?? this.step,
      errorMessage: errorMessage ?? this.errorMessage,
      email: email ?? this.email,
    );
  }

  @override
  List<Object?> get props => [status, step, errorMessage, email];
}
