/// Central named route identifiers and paths (deep-link ready).
abstract final class AppRoutes {
  // App config gates (driven by GET /app/config)
  static const String maintenanceName = 'maintenance';
  static const String maintenancePath = '/maintenance';

  static const String updateRequiredName = 'update-required';
  static const String updateRequiredPath = '/update-required';

  // Public / pre-active routes
  static const String loginName = 'login';
  static const String loginPath = '/login';

  static const String registerName = 'register';
  static const String registerPath = '/register';

  static const String accountStatusName = 'account-status';
  static const String accountStatusPath = '/account-status';

  // Active shell tab routes
  static const String sadhanaName = 'sadhana';
  static const String sadhanaPath = '/sadhana';

  static const String sadhanaEntryName = 'sadhana-entry';
  static const String sadhanaEntryPath = '/sadhana/entry';

  static const String sadhanaHistoryName = 'sadhana-history';
  static const String sadhanaHistoryPath = '/sadhana/history';

  static const String sevaName = 'seva';
  static const String sevaPath = '/seva';

  static const String sevaAssignmentDetailName = 'seva-assignment-detail';
  static const String sevaAssignmentDetailPath = '/seva/assignments/:id';

  static const String sevaDayDetailName = 'seva-day-detail';
  static const String sevaDayDetailPath = '/seva/roster/:date';

  static const String leaderboardsName = 'leaderboards';
  static const String leaderboardsPath = '/leaderboards';

  static const String preacherName = 'preacher';
  static const String preacherPath = '/preacher';

  static const String imName = 'im';
  static const String imPath = '/im';

  static const String profileName = 'profile';
  static const String profilePath = '/profile';

  // Pushed utility routes (accessible to all active roles)
  static const String notificationsName = 'notifications';
  static const String notificationsPath = '/notifications';

  // Branch indices matching StatefulShellRoute.indexedStack order.
  static const int branchSadhana = 0;
  static const int branchSeva = 1;
  static const int branchLeaderboards = 2;
  static const int branchPreacher = 3;
  static const int branchIm = 4;
  static const int branchProfile = 5;
}
