import '../../reader/rule_store.dart';
import '../repositories/app_update_models.dart';
import 'multi_source_release_client.dart';

/// Fetches double-signed `rules-latest.json` (`schema: 2`) from P1 CNB ->
/// P2 Gitee -> P3 GitHub using [MultiSourceReleaseClient]
/// (docs/architecture.md §3.3, §11.2).
class MultiSourceRuleBundleFetcher implements RemoteRuleBundleFetcher {
  const MultiSourceRuleBundleFetcher(
    this._releaseClient, {
    this.assetName = 'rules-latest.json',
  });

  final MultiSourceReleaseClient _releaseClient;
  final String assetName;

  @override
  Future<RuleBundleFetchOutcome> fetchVerifiedBundle({
    required RuleBundleValidation Function(String rawBody) validateOuterBundle,
    Map<String, String> etagsBySource = const {},
  }) async {
    final mappedEtags = <UpdateSource, String?>{
      for (final source in UpdateSource.values)
        source: ?etagsBySource[source.name],
    };

    final result = await _releaseClient.fetchAssetWithFallback<String>(
      assetName: assetName,
      etags: mappedEtags,
      maxBytes: 5 * 1024 * 1024,
      validate: (source, body, etag) {
        final verdict = validateOuterBundle(body);
        if (verdict.isValid) {
          return SourcePayloadAccepted<String>(body);
        }
        return SourcePayloadRejected<String>(
          verdict.rejectionReason ?? 'rules-latest.json rejected',
          isVerificationFailure: verdict.isVerificationFailure,
        );
      },
    );

    return switch (result) {
      MultiSourceFetchSuccess<String>(
        :final source,
        :final rawBody,
        :final etag,
      ) =>
        RuleBundleFetched(body: rawBody, sourceName: source.name, etag: etag),
      MultiSourceFetchNotModified<String>(:final source, :final etag) =>
        RuleBundleNotModified(sourceName: source.name, etag: etag),
      MultiSourceFetchFailure<String>(
        :final hadVerificationFailure,
        :final hadNetworkOrHttpFailure,
        :final allSourcesNotFound,
        :final summary,
      ) =>
        RuleBundleFetchFailed(
          allFailedVerification:
              hadVerificationFailure && !hadNetworkOrHttpFailure,
          allSourcesNotFound: allSourcesNotFound,
          detail: summary,
        ),
    };
  }
}
