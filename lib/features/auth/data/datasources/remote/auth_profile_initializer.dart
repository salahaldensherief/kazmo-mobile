import 'package:playspot/art_core/exceptions/app_exceptions.dart';
import 'package:playspot/art_core/utils/app_logger.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/user_model.dart';

/// Creates a missing profile without replacing customer-managed profile data.
class AuthProfileInitializer {
  const AuthProfileInitializer(this._client);

  final SupabaseClient _client;

  Future<bool> ensureProfile(User user) async {
    try {
      final existing = await _client
          .from('profiles')
          .select('id')
          .eq('id', user.id)
          .maybeSingle();
      if (existing != null) return false;

      final metadata = user.userMetadata ?? {};
      final inserted = await _client
          .from('profiles')
          .upsert(
            {
              'id': user.id,
              'email': user.email,
              'role': 'user',
              'full_name':
                  metadata['full_name'] ??
                  metadata['name'] ??
                  user.email?.split('@').first ??
                  'User',
              'avatar_url': metadata['avatar_url'] ?? metadata['picture'],
            },
            onConflict: 'id',
            ignoreDuplicates: true,
          )
          .select('id');
      return inserted.isNotEmpty;
    } on ProfileInitializationException {
      rethrow;
    } on Object catch (e) {
      throw ProfileInitializationException(
        'Could not finish setting up your profile. Please try signing in again.',
        cause: e,
      );
    }
  }

  /// Hydrates a signed-in [User] with authoritative profile columns
  /// (`is_banned`, `banned_reason`, `phone`, `full_name`, `avatar_url`, `role`)
  /// so post-login guards never rely on stale auth metadata alone.
  Future<UserModel> hydrateUser(User user, {required bool isNewUser}) async {
    final base = UserModel.fromSupabaseUser(
      user.toJson(),
      isNewUser: isNewUser,
    );
    try {
      final profile = await _client
          .from('profiles')
          .select(
            'full_name, phone, avatar_url, role, is_banned, banned_reason, city_id, referral_code',
          )
          .eq('id', user.id)
          .maybeSingle();
      if (profile == null) return base;
      final phone = profile['phone']?.toString().trim();
      final fullName = profile['full_name']?.toString().trim();
      final avatarUrl = profile['avatar_url']?.toString().trim();
      final role = profile['role']?.toString();
      final cityId = profile['city_id']?.toString();
      final referralCode = profile['referral_code']?.toString();
      return UserModel(
        id: base.id,
        name: (fullName != null && fullName.isNotEmpty) ? fullName : base.name,
        email: base.email,
        phone: (phone != null && phone.isNotEmpty) ? phone : base.phone,
        avatarUrl: (avatarUrl != null && avatarUrl.isNotEmpty)
            ? avatarUrl
            : base.avatarUrl,
        referralCode: referralCode ?? base.referralCode,
        cityId: UserModel.isValidUuid(cityId) ? cityId : base.cityId,
        cityNameAr: base.cityNameAr,
        cityNameEn: base.cityNameEn,
        role: role != null ? UserModel.normalizeRole(role) : base.role,
        isBanned: profile['is_banned'] == true,
        bannedReason: profile['banned_reason']?.toString(),
        createdAt: base.createdAt,
        isNewUser: isNewUser,
      );
    } on Object catch (e) {
      AppLogger.debug('AuthProfileInitializer.hydrateUser failed: $e');
      return base;
    }
  }
}
