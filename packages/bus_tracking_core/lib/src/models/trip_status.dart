enum TripStatus {
  idle,
  active,
  ended;

  String get value => name;

  String get label {
    switch (this) {
      case TripStatus.idle:
        return 'Not Started';
      case TripStatus.active:
        return 'Trip Active';
      case TripStatus.ended:
        return 'Trip Ended';
    }
  }

  static TripStatus fromString(String? raw) {
    switch (raw?.toLowerCase()) {
      case 'active':
        return TripStatus.active;
      case 'ended':
        return TripStatus.ended;
      default:
        return TripStatus.idle;
    }
  }
}
