/// Route paths (docs/design/04 pages).
abstract final class Routes {
  static const home = '/';
  static const platformDetail = '/platforms/:platformId';
  static const subscriptionNew = '/subscriptions/new';
  static const subscriptionEdit = '/subscriptions/:subscriptionId/edit';
  static const settings = '/settings';
  static const reminderSettings = '/settings/reminders';

  static String platform(String platformId) => '/platforms/$platformId';
  static String editSubscription(String id) => '/subscriptions/$id/edit';
}
