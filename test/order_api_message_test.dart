import 'package:astroled_ofc/backend/api_requests/api_load_state.dart';
import 'package:astroled_ofc/backend/api_requests/api_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

void main() {
  testWidgets('HTTP 400 plain text is shown in the app', (tester) async {
    const message = 'No existen órdenes de venta para el usuario indicado';
    final response = ApiCallResponse.fromHttpResponse(
      http.Response.bytes(utf8.encode(message), 400), true, true);
    expect(response.hasFailure, isTrue);
    expect(response.userMessage, message);
    await tester.pumpWidget(MaterialApp(home: apiLoadState(
      AsyncSnapshot.withData(ConnectionState.done, response),
      onRetry: () {}, fullScreen: true, messageAsTitle: true,
    )));
    expect(find.text(message), findsOneWidget);
    expect(find.textContaining('No se pudo completar'), findsNothing);
  });

  test('Plain text fallback excludes HTML and technical errors', () {
    for (final body in ['<html>Bad request</html>', 'Exception: internal error', '{broken']) {
      final response = ApiCallResponse.fromHttpResponse(
        http.Response(body, 400), true, true);
      expect(response.userMessage, isNot(body));
    }
  });

  for (final status in [200, 404]) {
    testWidgets('Order description is visible for HTTP $status', (tester) async {
      const message = 'No existen órdenes de venta para el usuario indicado';
      final response = ApiCallResponse({
        'success': false,
        'error': true,
        'valores': null,
        'codigo': 404,
        'descripcion': message,
        'data': null,
      }, {}, status);
      expect(response.hasFailure, isTrue);
      expect(response.userMessage, message);
      await tester.pumpWidget(MaterialApp(home: apiLoadState(
        AsyncSnapshot.withData(ConnectionState.done, response),
        onRetry: () {},
        fullScreen: true,
        messageAsTitle: true,
      )));
      expect(find.text(message), findsOneWidget);
      expect(find.text('No se pudo cargar la información'), findsNothing);
    });
  }
}
