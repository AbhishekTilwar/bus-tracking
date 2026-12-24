class FirestorePaths {
  static String school(String schoolId) => 'schools/$schoolId';

  static String busesCollection(String schoolId) => 'schools/$schoolId/buses';
  static String bus(String schoolId, String busId) =>
      'schools/$schoolId/buses/$busId';

  static String driversCollection(String schoolId) =>
      'schools/$schoolId/drivers';
  static String driver(String schoolId, String driverId) =>
      'schools/$schoolId/drivers/$driverId';

  static String parentsCollection(String schoolId) =>
      'schools/$schoolId/parents';
  static String parent(String schoolId, String parentId) =>
      'schools/$schoolId/parents/$parentId';

  static String childrenCollection(String schoolId) =>
      'schools/$schoolId/children';
  static String child(String schoolId, String childId) =>
      'schools/$schoolId/children/$childId';

  static String liveLocationsCollection(String schoolId) =>
      'schools/$schoolId/live_locations';
  static String liveLocation(String schoolId, String busId) =>
      'schools/$schoolId/live_locations/$busId';
}
