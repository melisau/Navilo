import 'dart:convert';
import 'dart:io';
import 'community_session.dart';
import 'local_product_store.dart';
import 'product_repository.dart';
import '../domain/barcode.dart';
import '../domain/catalogue_exclusions.dart';

/// Explicit text-only contributions; never publishes personal photos or profiles.
class CommunitySubmission {
  static final session = CommunitySession(const SecureRefreshTokenStore());

  /// Whether a barcode can ever be accepted by the shared catalogue. A
  /// rejected barcode is a permanent failure, not something to retry.
  static bool accepts(String barcode) =>
      isValidGtin(barcode) && !excludedCatalogueCodes.contains(barcode);

  static Future<void> submit(LocalProduct product,
      {required String language}) async {
    final base = Uri.parse(ProductRepository.catalogUrl);
    if (base.scheme != 'https' ||
        !base.host.endsWith('.supabase.co') ||
        !accepts(product.barcode)) {
      throw const FormatException('Invalid catalogue or barcode');
    }
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    Future<dynamic> post(String path, Map<String, dynamic> body,
        {String? token, Map<String, String>? query}) async {
      final request = await client.postUrl(Uri.https(base.host, path, query));
      request.followRedirects = false;
      request.headers.set('apikey', ProductRepository.catalogKey);
      request.headers.contentType = ContentType.json;
      if (token != null) request.headers.set('Authorization', 'Bearer $token');
      request.write(jsonEncode(body));
      final response = await request.close();
      final text = await response.transform(utf8.decoder).join();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw SubmissionHttpException(response.statusCode);
      }
      return text.isEmpty ? null : jsonDecode(text);
    }

    try {
      await (() async {
        Future<void> send() async {
          final token = await session.accessToken(post);
          await post(
              '/rest/v1/rpc/navilo_submit_submission',
              {
                'p_barcode': product.barcode,
                'p_category': product.category,
                'p_product_name': product.name,
                'p_ingredients': product.ingredients,
                'p_language': language,
                'p_source_note':
                    'User-reviewed package ingredient text. No image submitted.',
              },
              token: token);
        }

        try {
          await send();
        } on SubmissionHttpException catch (error) {
          if (error.statusCode != 401) rethrow;
          session.expireAccessToken();
          await send();
        }
      })()
          .timeout(const Duration(seconds: 20));
    } finally {
      client.close(force: true);
    }
  }
}
