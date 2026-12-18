/// Where a subscription's data came from; matches `subscriptions.source`
/// (`0002` SQL: `manual`, `webReader`, `subUrl`, `apiKey`, `email`).
enum DataSource { manual, webReader, subUrl, apiKey, email }
