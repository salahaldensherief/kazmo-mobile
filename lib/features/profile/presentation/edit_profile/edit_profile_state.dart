import 'package:equatable/equatable.dart';
import 'package:image_picker/image_picker.dart' show XFile;
import 'package:playspot/features/auth/data/models/user_model.dart';

enum EditProfileStatus {
  initial,
  loading,
  success,
  locationUpdated,
  error,
  accountDeleted,
}

class EditProfileState extends Equatable {
  final EditProfileStatus status;
  final bool isUpdatingLocation;
  final UserModel? user;
  final XFile? avatarFile;
  final String? errorMessage;

  const EditProfileState({
    this.status = EditProfileStatus.initial,
    this.isUpdatingLocation = false,
    this.user,
    this.avatarFile,
    this.errorMessage,
  });

  EditProfileState copyWith({
    EditProfileStatus? status,
    bool? isUpdatingLocation,
    UserModel? user,
    XFile? avatarFile,
    bool clearAvatarFile = false,
    String? errorMessage,
  }) {
    return EditProfileState(
      status: status ?? this.status,
      isUpdatingLocation: isUpdatingLocation ?? this.isUpdatingLocation,
      user: user ?? this.user,
      avatarFile: clearAvatarFile ? null : (avatarFile ?? this.avatarFile),
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [
    status,
    isUpdatingLocation,
    user,
    avatarFile?.path,
    errorMessage,
  ];
}
