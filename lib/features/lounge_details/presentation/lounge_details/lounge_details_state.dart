import 'package:equatable/equatable.dart';
import 'package:kazmo/art_core/models/time_range.dart';
import 'package:kazmo/features/lounge_details/data/models/extra_model.dart';
import 'package:kazmo/features/lounge_details/data/models/room_model.dart';
import 'package:kazmo/features/lounge_details/data/models/review_model.dart';
import 'package:kazmo/features/lounge_details/domain/entities/lounge_operating_status.dart';
import 'package:kazmo/features/home/data/models/category_model.dart';
import 'package:kazmo/features/home/data/models/lounge_model.dart';
import 'package:kazmo/features/tournaments/domain/entities/tournament_entity.dart';

enum LoungeDetailsStatus { initial, loading, success, error }

class LoungeDetailsState extends Equatable {
  final LoungeDetailsStatus status;
  final bool isDateLoading;
  final bool availabilityLoadFailed;
  final List<RoomModel> rooms;
  final List<ExtraModel> extras;
  final List<ReviewModel> reviews;
  final bool reviewsFailed;

  /// Empty key holds a basket browsed before the first room is selected.
  final Map<String, Map<String, int>> roomExtras;
  Map<String, int> extrasFor(String? id) =>
      roomExtras[id ?? selectedRoomIds.firstOrNull ?? ''] ?? const {};
  Map<String, int> get selectedExtras {
    final totals = <String, int>{};
    for (final basket in roomExtras.values) {
      for (final item in basket.entries) {
        totals[item.key] = (totals[item.key] ?? 0) + item.value;
      }
    }
    return totals;
  }

  int get extraCount => selectedExtras.values.fold(0, (total, q) => total + q);
  double get extrasTotal {
    final quantities = selectedExtras;
    return extras
        .where((e) => e.isAvailable)
        .fold(0.0, (total, e) => total + e.price * (quantities[e.id] ?? 0));
  }

  final Set<String> selectedRoomIds;
  final DateTime? selectedDate;
  final List<String> bookedRoomIds;
  final Map<String, List<TimeRange>> bookedSlotsByRoom;
  final List<String> categories;
  final List<CategoryModel> deviceCategories;
  final int availableRoomsCount;
  final String selectedCategory;
  final bool discoverySelectionCleared;
  final String selectedSpaceType;
  final Map<String, String> roomPlayModes; // {roomId: 'single' | 'multi'}
  final Map<String, int> roomExtraControllers; // {roomId: count}
  final LoungeModel? lounge;
  final List<TournamentEntity> tournaments;
  final LoungeOperatingStatus? operatingStatus;

  const LoungeDetailsState({
    this.status = LoungeDetailsStatus.initial,
    this.isDateLoading = false,
    this.availabilityLoadFailed = false,
    this.rooms = const [],
    this.extras = const [],
    this.reviews = const [],
    this.reviewsFailed = false,
    this.roomExtras = const {},
    this.selectedRoomIds = const {},
    String? selectedRoomId,
    this.selectedDate,
    this.bookedRoomIds = const [],
    this.bookedSlotsByRoom = const {},
    this.categories = const [],
    this.deviceCategories = const [],
    this.availableRoomsCount = 0,
    this.selectedCategory = '',
    this.discoverySelectionCleared = false,
    this.selectedSpaceType = 'all',
    this.roomPlayModes = const {},
    this.roomExtraControllers = const {},
    this.lounge,
    this.tournaments = const [],
    this.operatingStatus,
  }) : _initialSelectedRoomId = selectedRoomId;

  final String? _initialSelectedRoomId;

  String? get selectedRoomId => selectedRoomIds.isNotEmpty
      ? selectedRoomIds.first
      : _initialSelectedRoomId;

  List<RoomModel> get selectedRooms =>
      rooms.where((r) => selectedRoomIds.contains(r.id)).toList();

  bool isRoomSelected(String roomId) => selectedRoomIds.contains(roomId);

  int get selectedRoomsCount => selectedRoomIds.length;

  LoungeDetailsState copyWith({
    LoungeDetailsStatus? status,
    bool? isDateLoading,
    bool? availabilityLoadFailed,
    List<RoomModel>? rooms,
    List<ExtraModel>? extras,
    List<ReviewModel>? reviews,
    bool? reviewsFailed,
    Map<String, Map<String, int>>? roomExtras,
    Set<String>? selectedRoomIds,
    String? selectedRoomId,
    bool clearRoom = false,
    DateTime? selectedDate,
    List<String>? bookedRoomIds,
    Map<String, List<TimeRange>>? bookedSlotsByRoom,
    List<String>? categories,
    List<CategoryModel>? deviceCategories,
    int? availableRoomsCount,
    String? selectedCategory,
    bool? discoverySelectionCleared,
    String? selectedSpaceType,
    Map<String, String>? roomPlayModes,
    Map<String, int>? roomExtraControllers,
    LoungeModel? lounge,
    List<TournamentEntity>? tournaments,
    LoungeOperatingStatus? operatingStatus,
    bool clearOperatingStatus = false,
  }) {
    Set<String> nextSelectedRoomIds = selectedRoomIds ?? this.selectedRoomIds;
    if (clearRoom) {
      nextSelectedRoomIds = const {};
    } else if (selectedRoomId != null) {
      nextSelectedRoomIds = {selectedRoomId};
    }

    final baskets = Map<String, Map<String, int>>.of(
      roomExtras ?? this.roomExtras,
    );
    if (clearRoom) {
      baskets.clear();
    }
    if (nextSelectedRoomIds.isNotEmpty && baskets.containsKey('')) {
      final pending = baskets.remove('');
      if (pending != null) baskets[nextSelectedRoomIds.first] = pending;
    }
    baskets.removeWhere(
      (key, items) =>
          items.isEmpty ||
          (key.isNotEmpty && !nextSelectedRoomIds.contains(key)),
    );
    return LoungeDetailsState(
      status: status ?? this.status,
      isDateLoading: isDateLoading ?? this.isDateLoading,
      availabilityLoadFailed:
          availabilityLoadFailed ?? this.availabilityLoadFailed,
      rooms: rooms ?? this.rooms,
      extras: extras ?? this.extras,
      reviews: reviews ?? this.reviews,
      reviewsFailed: reviewsFailed ?? this.reviewsFailed,
      roomExtras: baskets,
      selectedRoomIds: nextSelectedRoomIds,
      selectedDate: selectedDate ?? this.selectedDate,
      bookedRoomIds: bookedRoomIds ?? this.bookedRoomIds,
      bookedSlotsByRoom: bookedSlotsByRoom ?? this.bookedSlotsByRoom,
      categories: categories ?? this.categories,
      deviceCategories: deviceCategories ?? this.deviceCategories,
      availableRoomsCount: availableRoomsCount ?? this.availableRoomsCount,
      selectedCategory: selectedCategory ?? this.selectedCategory,
      discoverySelectionCleared:
          discoverySelectionCleared ?? this.discoverySelectionCleared,
      selectedSpaceType: selectedSpaceType ?? this.selectedSpaceType,
      roomPlayModes: roomPlayModes ?? this.roomPlayModes,
      roomExtraControllers: roomExtraControllers ?? this.roomExtraControllers,
      lounge: lounge ?? this.lounge,
      tournaments: tournaments ?? this.tournaments,
      operatingStatus: clearOperatingStatus
          ? null
          : (operatingStatus ?? this.operatingStatus),
    );
  }

  bool matchesDiscovery(RoomModel room) {
    final ids = discoverySelectionCleared ? null : lounge?.discoveryActivityIds;
    return ids == null || room.activityOptions.any((a) => ids.contains(a.id));
  }

  List<RoomModel> get filteredRooms {
    final eligible = rooms.where(matchesDiscovery).toList();
    if (selectedSpaceType == 'all') return eligible;

    return eligible.where((r) {
      if (selectedSpaceType == 'simulator') return r.isSimulator;
      if (selectedSpaceType == 'vr') return r.isVR;
      return r.spaceTypeName == selectedSpaceType;
    }).toList();
  }

  String? selectedActivityForRoom(RoomModel room) {
    if (room.activityOptions.any((a) => a.id == selectedCategory)) {
      return selectedCategory;
    }
    if (discoverySelectionCleared) return null;
    final matches = room.activityOptions
        .where((a) => lounge?.discoveryActivityIds?.contains(a.id) == true)
        .toList();
    // Ambiguous matches must be chosen explicitly in the existing booking screen.
    return matches.length == 1 ? matches.single.id : null;
  }

  double get totalPrice {
    double basePrice = 0;
    for (final r in selectedRooms) {
      basePrice += r.hourlyRateSingle;
    }

    double extrasTotal = 0;
    selectedExtras.forEach((id, qty) {
      final extra = extras.where((e) => e.id == id).firstOrNull;
      if (extra != null) {
        extrasTotal += (extra.price * qty);
      }
    });

    return basePrice + extrasTotal;
  }

  @override
  List<Object?> get props => [
    status,
    isDateLoading,
    availabilityLoadFailed,
    rooms,
    extras,
    reviews,
    reviewsFailed,
    roomExtras,
    selectedRoomIds,
    selectedDate,
    bookedRoomIds,
    bookedSlotsByRoom,
    categories,
    deviceCategories,
    availableRoomsCount,
    selectedCategory,
    discoverySelectionCleared,
    selectedSpaceType,
    roomPlayModes,
    roomExtraControllers,
    lounge,
    tournaments,
    operatingStatus,
  ];
}
