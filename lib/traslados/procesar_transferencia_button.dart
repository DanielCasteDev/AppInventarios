import 'package:flutter/material.dart';
import '/backend/api_requests/api_calls.dart';
import '/conteos/conteo_data.dart';
import 'traslado_design.dart';

/// Session receipt, retained separately from the now closed capture.
final Map<String, Map<String, String>> transferenciasProcesadas = {};

class ProcesarTransferenciaButton extends StatefulWidget {
  const ProcesarTransferenciaButton(
      {super.key, required this.docCode, required this.onProcessed,
      this.fullWidth = false, this.enabled = true});
  final String docCode;
  final VoidCallback onProcessed;
  final bool fullWidth;
  final bool enabled;
  @override
  State<ProcesarTransferenciaButton> createState() =>
      _ProcesarTransferenciaButtonState();
}

class _ProcesarTransferenciaButtonState
    extends State<ProcesarTransferenciaButton> {
  bool _busy = false;
  bool _closed = false;
  Future<void> _process() async {
    if (_busy || _closed || !widget.enabled) return;
    setState(() => _busy = true);
    try {
      final captured = await WSInventariosGroup.obtenerArticulosCapturadosCall
          .call(docCode: widget.docCode);
      checkConteoResponse(captured);
      if (conteoRows(captured.jsonBody).isEmpty) {
        throw StateError('No hay artículos capturados para procesar.');
      }
      if (!mounted) return;
      final confirmed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
                  title: const Text('Procesar transferencia'),
                  content: const Text(
                      'Se moverá el inventario capturado en SAP. Se permiten transferencias parciales desde solicitud. ¿Deseas continuar?'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Cancelar')),
                    ElevatedButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Confirmar y procesar'))
                  ]));
      if (confirmed != true) return;
      final response = await WSInventariosGroup.procesarTransferenciaCall
          .call(widget.docCode);
      if (!response.succeeded) {
        throw StateError(
            '${response.userMessage}\nEl resultado en SAP podría haberse registrado. Verifica SAP y actualiza documentos abiertos antes de reintentar.');
      }
      checkConteoResponse(response, requireSuccess: true);
      final receipt = {
        'SAPDocNum': conteoText(response.jsonBody, ['SAPDocNum']),
        'SAPDocEntry': conteoText(response.jsonBody, ['SAPDocEntry']),
      };
      transferenciasProcesadas[widget.docCode] = receipt;
      _closed = true;
      if (!mounted) return;
      await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
                  title: const Text('Transferencia creada'),
                  content: Text(
                      'Folio SAP: ${receipt['SAPDocNum']}\nIdentificador SAP: ${receipt['SAPDocEntry']}'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Aceptar'))
                  ]));
      if (mounted) widget.onProcessed();
    } catch (e) {
      if (mounted) {
        await showDialog<void>(
            context: context,
            builder: (ctx) => AlertDialog(
                    title: const Text('No se pudo completar el procesamiento'),
                    content: Text(conteoErrorText(e)),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Aceptar'))
                    ]));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => widget.fullWidth
      ? trasladoCaptureButton(context,
          _busy ? 'Procesando transferencia...' : 'Generar transferencia en SAP',
          _busy || _closed || !widget.enabled ? null : _process)
      : IconButton(
      tooltip: 'Procesar transferencia en SAP',
      onPressed: _busy || _closed || !widget.enabled ? null : _process,
      icon: _busy
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2))
          : const Icon(Icons.check_circle_outline));
}
