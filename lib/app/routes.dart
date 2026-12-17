/// Route paths (docs/design/04 pages).
abstract final class Routes {
  static const home = '/';
  static const platformDetail = '/platforms/:platformId';
  static const subscriptionNew = '/subscriptions/new';
  static const subscriptionEdit = '/subscriptions/:subscriptionId/edit';
  static const settings = '/settings';
  static const reminderSettings = '/settings/reminders';

  /// Platform detail; [accountId] scrolls to and highlights that account.
  static String platform(String platformId, {String? accountId}) => Uri(
    path: '/platforms/$platformId',
    queryParameters: accountId == null ? null : {'account': accountId},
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
