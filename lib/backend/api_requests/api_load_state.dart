import 'package:flutter/material.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import 'api_manager.dart';

/// Handles loading and failures before a screen reads response fields.
/// An empty successful list is deliberately left to the screen's empty state.
Widget? apiLoadState(
  AsyncSnapshot<dynamic> snapshot, {
  required VoidCallback onRetry,
  bool fullScreen = false,
  String title = 'Consulta',
  bool messageAsTitle = false,
}) {
  final loading = snapshot.connectionState != ConnectionState.done;
  if (loading) {
    // Keep existing content visible while queries refresh silently.
    final data = snapshot.data;
    final usable = !snapshot.hasError && data != null &&
        (data is! ApiCallResponse || !data.hasFailure);
    if (usable) return null;
    return _ApiLoadingView(fullScreen: fullScreen, title: title);
  }
  String? message;
  if (!loading) {
    if (snapshot.hasError) {
      final error = snapshot.error;
      message = error is StateError ? error.message :
          'No se pudo cargar la información. Revisa tu conexión y vuelve a intentar.';
    } else {
      final data = snapshot.data;
      final responses = data is ApiCallResponse
          ? [data]
          : data is List<ApiCallResponse> ? data : <ApiCallResponse>[];
      for (final response in responses) {
        if (response.hasFailure) {
          message = response.userMessage;
          break;
        }
        if (response.jsonBody is! Map && response.jsonBody is! List && response.statusCode != 204) {
          message = 'El servidor devolvió información con un formato no válido. Intenta de nuevo o consulta al administrador.';
          break;
        }
      }
      if (data == null) message = 'No se recibió información del servidor. Vuelve a intentar.';
    }
  }
  if (!loading && message == null) return null;
  final content = Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.cloud_off_outlined, size: 40, color: Colors.redAccent),
          const SizedBox(height: 16),
          Text(messageAsTitle ? message! : 'No se pudo cargar la información',
              textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
          if (!loading) ...[
            const SizedBox(height: 8),
            if (!messageAsTitle) Text(message!, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh), label: const Text('Reintentar')),
          ],
        ]),
      ),
    ),
  );
  return fullScreen
      ? Scaffold(appBar: AppBar(title: Text(title)), body: SafeArea(child: content))
      : content;
}

class _ApiLoadingView extends StatelessWidget {
  const _ApiLoadingView({required this.fullScreen, required this.title});

  final bool fullScreen;
  final String title;

  @override
  Widget build(BuildContext context) {
    final colors = FlutterFlowTheme.of(context);
    final content = Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Semantics(
            liveRegion: true,
            label: 'Cargando información',
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
              decoration: BoxDecoration(
                color: colors.secondaryBackground,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: colors.primary.withValues(alpha: 0.10)),
                boxShadow: [BoxShadow(
                  color: colors.primary.withValues(alpha: 0.06),
                  blurRadius: 28,
                  offset: const Offset(0, 8),
                )],
              ),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  width: 72,
                  height: 72,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: 0.08),
                    shape: BoxShape.circle,
                  ),
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    strokeCap: StrokeCap.round,
                    color: colors.primary,
                    backgroundColor: colors.primary.withValues(alpha: 0.12),
                  ),
                ),
                const SizedBox(height: 24),
                Text('Cargando…', textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600,
                    color: colors.primaryText)),
                const SizedBox(height: 8),
                Text('Estamos preparando tu información.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, height: 1.5,
                    color: colors.secondaryText)),
              ]),
            ),
          ),
        ),
      ),
    );
    if (!fullScreen) return content;
    return Scaffold(
      backgroundColor: colors.primaryBackground,
      appBar: AppBar(
        backgroundColor: colors.primaryBackground,
        foregroundColor: colors.primaryText,
        elevation: 0,
        title: title == 'Consulta' ? null : Text(title),
      ),
      body: SafeArea(child: content),
    );
  }
}
