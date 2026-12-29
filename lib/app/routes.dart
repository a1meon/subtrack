/// Route paths (docs/design/04 pages).
abstract final class Routes {
  static const home = '/';
  static const platformDetail = '/platforms/:platformId';
  static const subscriptionNew = '/subscriptions/new';
  static const subscriptionEdit = '/subscriptions/:subscriptionId/edit';
  static const settings = '/settings';
  static const reminderSettings = '/settings/reminders';
  static const syncSettings = '/settings/sync';
  static const macAccount = '/settings/mac-account';
  static const savedLogins = '/settings/logins';
  static const readFlow = '/read';

  /// Platform detail; [accountId] scrolls to and highlights that account.
  static String platform(String platformId, {String? accountId}) => Uri(
    path: '/platforms/$platformId',
    queryParameters: accountId == null ? null : {'account': accountId},
  ).toString();

  /// Read flow (docs/design/04 §4) for [platformId]; [accountId] null
  /// connects a new account; [relogin] skips the intro.
  static String read(
    String platformId, {
    String? accountId,
    bool relogin = false,
  }) => Uri(
    path: readFlow,
    queryParameters: {
      'platform': platformId,
      'account': ?accountId,
      if (relogin) 'relogin': '1',
    },
  ).toString();

  static String editSubscription(String id) => '/subscriptions/$id/edit';

  /// Add form, optionally preselecting a platform and account.
  static String newSubscription({String? platformId, String? accountId}) {
    final query = {'platform': ?platformId, 'account': ?accountId};
    return Uri(
      path: subscriptionNew,
      queryParameters: query.isEmpty ? null : query,
    ).toString();
  }
}
