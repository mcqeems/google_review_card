// Standalone external E2E test server (strictly outside `lib/`).
//
// - Proxies real Google Maps URLs to live `https://productmate.com/api/v1/google-review-link`
//   with CORS headers for browser testing, while supporting deterministic 429/502/504 triggers.
// - Serves a stateful Kutt v2 REST API contract (`/api/v2/links`, PATCH, DELETE, `/stats`)
//   for browser click-through E2E verification before real Kutt credentials are supplied.
//
// Usage:
//   dart run tool/e2e_harness/server.dart --port=4111 --api-key=e2e-test-kutt-key --kutt-delay-ms=0

import 'dart:convert';
import 'dart:io';

class _StoredLink {
  _StoredLink({
    required this.id,
    required this.address,
    required this.target,
    required this.description,
    required this.createdAt,
    required this.updatedAt,
    required this.visitCount,
    required this.lastDayViews,
    required this.lastWeekViews,
    required this.lastMonthViews,
    required this.lastYearViews,
  });

  final String id;
  String address;
  String target;
  String? description;
  final DateTime createdAt;
  DateTime updatedAt;
  int visitCount;
  final List<int> lastDayViews;
  final List<int> lastWeekViews;
  final List<int> lastMonthViews;
  final List<int> lastYearViews;

  Map<String, dynamic> toSanitizedJson(String baseUrl) => {
        'id': id,
        'address': address,
        'banned': false,
        'created_at': createdAt.toUtc().toIso8601String(),
        'updated_at': updatedAt.toUtc().toIso8601String(),
        'description': description,
        'expire_in': null,
        'link': '$baseUrl/$address',
        'password': false,
        'target': target,
        'visit_count': visitCount,
        'domain': null,
      };

  Map<String, dynamic> toStatsJson(String baseUrl) {
    Map<String, dynamic> period(List<int> views) {
      final total = views.fold<int>(0, (sum, v) => sum + v);
      return {
        'views': views,
        'total': total,
        'stats': {
          'browser': [
            {'name': 'Chrome', 'value': (total * 0.65).round()},
            {'name': 'Safari', 'value': total - (total * 0.65).round()},
          ],
          'os': [
            {'name': 'Android', 'value': (total * 0.72).round()},
            {'name': 'iOS', 'value': total - (total * 0.72).round()},
          ],
          'country': [
            {'name': 'ID', 'value': total},
          ],
          'referrer': [
            {'name': 'Direct', 'value': total},
          ],
        },
      };
    }

    return {
      ...toSanitizedJson(baseUrl),
      'updatedAt': updatedAt.toUtc().toIso8601String(),
      'lastDay': period(lastDayViews),
      'lastWeek': period(lastWeekViews),
      'lastMonth': period(lastMonthViews),
      'lastYear': period(lastYearViews),
    };
  }
}

Future<void> main(List<String> args) async {
  var port = 4111;
  var expectedApiKey = 'e2e-test-kutt-key';
  var kuttDelayMs = 0;

  for (final arg in args) {
    if (arg.startsWith('--port=')) {
      port = int.tryParse(arg.substring('--port='.length)) ?? port;
    } else if (arg.startsWith('--api-key=')) {
      expectedApiKey = arg.substring('--api-key='.length);
    } else if (arg.startsWith('--kutt-delay-ms=')) {
      kuttDelayMs =
          int.tryParse(arg.substring('--kutt-delay-ms='.length)) ?? kuttDelayMs;
    }
  }

  final baseUrl = 'http://127.0.0.1:$port';
  final linksById = <String, _StoredLink>{};
  var sequence = 1;
  final proxyHttp = HttpClient();

  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
  stdout.writeln(
    'ReviewCard E2E harness listening on $baseUrl (X-API-Key: $expectedApiKey)',
  );

  await for (final request in server) {
    _addCorsHeaders(request.response);

    if (request.method == 'OPTIONS') {
      request.response
        ..statusCode = HttpStatus.noContent
        ..close();
      continue;
    }

    final path = request.uri.path;
    try {
      if (path == '/api/v1/google-review-link' && request.method == 'POST') {
        await _handleProductmateProxy(request, proxyHttp);
        continue;
      }

      if (path == '/__e2e/state' && request.method == 'GET') {
        await _writeJson(request.response, HttpStatus.ok, {
          'links': linksById.values
              .map((l) => l.toSanitizedJson(baseUrl))
              .toList(),
        });
        continue;
      }

      if (path.startsWith('/__e2e/visit/') &&
          (request.method == 'POST' || request.method == 'GET')) {
        final id = path.substring('/__e2e/visit/'.length);
        final link = linksById[id];
        if (link == null) {
          await _writeJson(request.response, HttpStatus.notFound, {
            'error': 'Link not found',
          });
          continue;
        }
        link.visitCount += 1;
        link.lastDayViews[link.lastDayViews.length - 1] += 1;
        link.lastWeekViews[link.lastWeekViews.length - 1] += 1;
        link.lastMonthViews[link.lastMonthViews.length - 1] += 1;
        link.lastYearViews[link.lastYearViews.length - 1] += 1;
        link.updatedAt = DateTime.now().toUtc();
        await _writeJson(
          request.response,
          HttpStatus.ok,
          link.toSanitizedJson(baseUrl),
        );
        continue;
      }

      if (path.startsWith('/api/v2/links')) {
        final providedKey = request.headers.value('x-api-key')?.trim() ?? '';
        if (providedKey != expectedApiKey) {
          await _writeJson(request.response, HttpStatus.unauthorized, {
            'error': 'Unauthorized: Invalid API key.',
          });
          continue;
        }

        if (path == '/api/v2/links' && request.method == 'POST') {
          final body = await _readJsonMap(request);
          final target = (body['target'] as String?)?.trim() ?? '';
          final customUrl = (body['customurl'] as String?)?.trim() ?? '';
          final description = (body['description'] as String?)?.trim();

          if (target.isEmpty) {
            await _writeJson(request.response, HttpStatus.badRequest, {
              'error': 'Target URL is required.',
            });
            continue;
          }

          final slug = customUrl.isNotEmpty ? customUrl : 'card$sequence';
          final collision = linksById.values.any(
            (l) => l.address.toLowerCase() == slug.toLowerCase(),
          );
          if (collision) {
            await _writeJson(request.response, HttpStatus.internalServerError, {
              'error': 'Custom URL is already in use.',
            });
            continue;
          }

          final now = DateTime.now().toUtc();
          final id = 'e2e-link-${sequence++}';
          final stored = _StoredLink(
            id: id,
            address: slug,
            target: target,
            description: description,
            createdAt: now,
            updatedAt: now,
            visitCount: 24,
            lastDayViews: [
              0, 0, 0, 0, 0, 0, 0, 1, 0, 1, 2, 1,
              0, 2, 1, 0, 1, 2, 1, 0, 1, 0, 1, 2,
            ],
            lastWeekViews: [2, 4, 3, 5, 2, 6, 2],
            lastMonthViews: List<int>.generate(
              30,
              (i) => i >= 23 ? [2, 4, 3, 5, 2, 6, 2][i - 23] : 0,
            ),
            lastYearViews: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 24],
          );
          linksById[id] = stored;
          await _writeJson(
            request.response,
            HttpStatus.created,
            stored.toSanitizedJson(baseUrl),
          );
          continue;
        }

        final statsMatch = RegExp(r'^/api/v2/links/([^/]+)/stats$').firstMatch(
          path,
        );
        if (statsMatch != null && request.method == 'GET') {
          final id = statsMatch.group(1)!;
          final link = linksById[id];
          if (link == null) {
            await _writeJson(request.response, HttpStatus.notFound, {
              'error': 'Link could not be found.',
            });
            continue;
          }
          if (kuttDelayMs > 0) {
            await Future<void>.delayed(Duration(milliseconds: kuttDelayMs));
          }
          await _writeJson(
            request.response,
            HttpStatus.ok,
            link.toStatsJson(baseUrl),
          );
          continue;
        }

        final idMatch = RegExp(r'^/api/v2/links/([^/]+)$').firstMatch(path);
        if (idMatch != null) {
          final id = idMatch.group(1)!;
          final link = linksById[id];
          if (link == null) {
            await _writeJson(request.response, HttpStatus.notFound, {
              'error': 'Link could not be found.',
            });
            continue;
          }

          if (request.method == 'PATCH') {
            final body = await _readJsonMap(request);
            final newTarget = (body['target'] as String?)?.trim();
            final newDescription = (body['description'] as String?)?.trim();
            if (newTarget != null && newTarget.isNotEmpty) {
              link.target = newTarget;
            }
            if (newDescription != null && newDescription.isNotEmpty) {
              link.description = newDescription;
            }
            link.updatedAt = DateTime.now().toUtc();
            await _writeJson(
              request.response,
              HttpStatus.ok,
              link.toSanitizedJson(baseUrl),
            );
            continue;
          }

          if (request.method == 'DELETE') {
            linksById.remove(id);
            await _writeJson(request.response, HttpStatus.ok, {
              'message': 'Link has been deleted successfully.',
            });
            continue;
          }
        }
      }

      await _writeJson(request.response, HttpStatus.notFound, {
        'error': 'Route not found: ${request.method} $path',
      });
    } catch (e) {
      await _writeJson(request.response, HttpStatus.internalServerError, {
        'error': 'Harness error: $e',
      });
    }
  }
}

Future<void> _handleProductmateProxy(
  HttpRequest request,
  HttpClient proxyHttp,
) async {
  final rawBody = await utf8.decoder.bind(request).join();
  final decoded = jsonDecode(rawBody);
  final mapsUrl = decoded is Map<String, dynamic>
      ? (decoded['maps_url'] as String? ?? '')
      : '';

  // Deterministic error-simulation triggers for F9 / T7 / T8 browser E2E.
  if (mapsUrl.contains('e2e-trigger-429')) {
    request.response.headers.set('Retry-After', '60');
    await _writeJson(request.response, HttpStatus.tooManyRequests, {
      'error': {
        'code': 'rate_limited',
        'message': 'Too many requests. Try again in 60 seconds.',
      },
    });
    return;
  }
  if (mapsUrl.contains('e2e-trigger-502')) {
    await _writeJson(request.response, HttpStatus.badGateway, {
      'error': {
        'code': 'short_url_resolution_failed',
        'message': 'Could not resolve short Google Maps URL.',
      },
    });
    return;
  }
  if (mapsUrl.contains('e2e-trigger-504')) {
    await _writeJson(request.response, HttpStatus.gatewayTimeout, {
      'error': {
        'code': 'upstream_timeout',
        'message': 'Upstream request timed out.',
      },
    });
    return;
  }

  // Forward all real URLs directly to live Productmate API.
  final upstreamReq = await proxyHttp.postUrl(
    Uri.parse('https://productmate.com/api/v1/google-review-link'),
  );
  upstreamReq.headers
    ..set(HttpHeaders.contentTypeHeader, 'application/json')
    ..set(HttpHeaders.acceptHeader, 'application/json');
  upstreamReq.write(rawBody);
  final upstreamRes = await upstreamReq.close();
  final upstreamBody = await utf8.decoder.bind(upstreamRes).join();

  request.response
    ..statusCode = upstreamRes.statusCode
    ..headers.contentType = ContentType.json
    ..write(upstreamBody);
  await request.response.close();
}

void _addCorsHeaders(HttpResponse response) {
  response.headers
    ..set('Access-Control-Allow-Origin', '*')
    ..set('Access-Control-Allow-Methods', 'GET, POST, PATCH, DELETE, OPTIONS')
    ..set(
      'Access-Control-Allow-Headers',
      'Content-Type, Accept, X-API-Key',
    )
    ..set('Access-Control-Expose-Headers', 'Retry-After');
}

Future<Map<String, dynamic>> _readJsonMap(HttpRequest request) async {
  final raw = await utf8.decoder.bind(request).join();
  final decoded = jsonDecode(raw);
  return decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
}

Future<void> _writeJson(
  HttpResponse response,
  int statusCode,
  Map<String, dynamic> body,
) async {
  response
    ..statusCode = statusCode
    ..headers.contentType = ContentType.json
    ..write(jsonEncode(body));
  await response.close();
}
