import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'env.dart';

class ApiException implements Exception {
  ApiException(this.status, this.message);
  final int status;
  final String message;
  @override
  String toString() => message;
}

/// Client for the newsroom gateway. All rules are enforced on the server;
/// the app only hides buttons that would be refused anyway.
class Api {
  Api(this.token);

  final String? token;

  /// Set by the session: called when the server says the sign-in has expired.
  static void Function()? onUnauthorized;

  static final _client = http.Client();

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('${Env.apiBase}$path').replace(queryParameters: query);

  Map<String, String> _headers({bool json = false}) => {
        if (token != null) 'Authorization': 'Bearer $token',
        if (json) 'Content-Type': 'application/json',
      };

  Future<dynamic> get(String path, {Map<String, String>? query}) =>
      _send(() => _client.get(_uri(path, query), headers: _headers()));

  Future<dynamic> post(String path, [Object? body, Duration timeout = const Duration(seconds: 30)]) =>
      _send(() => _client.post(_uri(path), headers: _headers(json: true), body: jsonEncode(body ?? {})), timeout);

  Future<dynamic> patch(String path, Object body) =>
      _send(() => _client.patch(_uri(path), headers: _headers(json: true), body: jsonEncode(body)));

  Future<dynamic> delete(String path) => _send(() => _client.delete(_uri(path), headers: _headers()));

  /// Uploads an image (JPEG/PNG/WebP) and returns its CMS file id.
  Future<String> uploadImage(Uint8List bytes, String filename, String mime) async {
    final safe = filename.replaceAll(RegExp(r'[^A-Za-z0-9._ -]'), '_');
    final data = await _send(
      () => _client.post(
        _uri('/upload'),
        headers: {..._headers(), 'Content-Type': mime, 'X-Filename': safe},
        body: bytes,
      ),
      const Duration(seconds: 90),
    );
    return (data as Map)['id'].toString();
  }

  Future<dynamic> _send(Future<http.Response> Function() call,
      [Duration timeout = const Duration(seconds: 30)]) async {
    http.Response res;
    try {
      res = await call().timeout(timeout);
    } on TimeoutException {
      throw ApiException(0, 'The newsroom server took too long to answer. Please try again.');
    } catch (_) {
      throw ApiException(0, 'No connection to the newsroom server. Check your internet.');
    }
    dynamic body;
    try {
      body = res.body.isEmpty ? null : jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {
      body = null;
    }
    if (res.statusCode >= 400) {
      if (res.statusCode == 401 && token != null) onUnauthorized?.call();
      final msg = body is Map && body['error'] != null ? body['error'].toString() : 'Something went wrong (${res.statusCode}).';
      throw ApiException(res.statusCode, msg);
    }
    return body;
  }
}
