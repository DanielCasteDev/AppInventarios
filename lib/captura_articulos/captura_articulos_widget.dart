import '/custom_code/quantity_display.dart';
import '/custom_code/document_partner_header.dart';
import '/custom_code/salida_lot_summary.dart';
import '/custom_code/entrada_location.dart';
import '/custom_code/article_description.dart';
import '/custom_code/barcode_quantity.dart';
import '/conteos/conteo_data.dart';
import '/conteos/conteo_capture.dart';
import '/backend/api_requests/capture_save_feedback.dart';
import '/backend/api_requests/api_calls.dart';
import '/flutter_flow/flutter_flow_icon_button.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'dart:ui';
import '/custom_code/actions/index.dart' as actions;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'captura_articulos_model.dart';
export 'captura_articulos_model.dart';

class CapturaArticulosWidget extends StatefulWidget {
  const CapturaArticulosWidget({
    super.key,
    required this.docEntry,
    required this.docInterno,
    this.docNum,
    required this.itemCode,
    required this.nombreArticulo,
    required this.cantidad,
    required this.almacen,
    required this.precio,
    required this.fecha,
    required this.fromButton,
    this.linea,
    this.ubicacion,
    this.codigoBarras,
    this.lote,
  });

  final int? docEntry;
  final String? docInterno;
  // SAP folio for display only; API identifiers remain docEntry/docInterno.
  final String? docNum;
  final String? itemCode;
  final String? nombreArticulo;
  final String? cantidad;
  final String? almacen;
  final double? precio;
  final String? fecha;
  final bool? fromButton;
  final String? linea;
  final String? ubicacion;
  final String? codigoBarras;
  final String? lote;

  static String routeName = 'CapturaArticulos';
  static String routePath = '/capturaArticulos';

  @override
  State<CapturaArticulosWidget> createState() => _CapturaArticulosWidgetState();
}

class _CapturaArticulosWidgetState extends State<CapturaArticulosWidget> {
  late CapturaArticulosModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();
  dynamic _additionalDescriptionArticle;
  Future<String>? _entradaLocation;
  String? _cantidadPendiente;
  bool _pendienteRefreshing = false;
  bool _pendienteError = false;

  bool get _mostrarPendiente => (widget.itemCode ?? '').isNotEmpty &&
      (FFAppState().TipoDoc == 1 || FFAppState().TipoDoc == 2);

  Future<void> _actualizarPendiente() async {
    if (!_mostrarPendiente) return;
    setState(() { _pendienteRefreshing = true; _pendienteError = false; });
    try {
      final response = await WSInventariosGroup.articulosPendientesCall.call(docCode: widget.docInterno);
      if (response.hasFailure) throw StateError(response.userMessage);
      final rows = conteoRows(response.jsonBody);
      final matches = rows.where((row) =>
        conteoText(row, ['itemCode']) == widget.itemCode &&
        ((widget.almacen ?? '').isEmpty || conteoText(row, ['almacen']) == widget.almacen) &&
        ((widget.linea ?? '').isEmpty || conteoText(row, ['lineNum', 'linea']) == widget.linea)).toList();
      if (matches.length > 1) throw StateError('No se pudo identificar la línea de la orden.');
      final quantity = matches.isEmpty ? 0 : conteoValue(matches.single, ['cantidadPendiente']);
      if (quantity == null) throw StateError('La respuesta no incluye la cantidad pendiente.');
      if (mounted) setState(() => _cantidadPendiente = quantityDisplay(quantity));
    } catch (_) {
      if (mounted) setState(() => _pendienteError = true);
    } finally {
      if (mounted) setState(() => _pendienteRefreshing = false);
    }
  }

  String _salidaLote = '';
  String _salidaAlmacen = '';
  String _salidaDisponible = '';
  int _salidaRevision = 0;
  bool _salidaRefreshing = false;

  dynamic _salidaValue(ApiCallResponse? response, String key) {
    final body = response?.jsonBody;
    if (body is! Map) return null;
    final values = body['valores'] ?? body['Valores'];
    if (values is! Map) return null;
    return values[key] ?? values[key[0].toUpperCase() + key.substring(1)];
  }

  void _applySalida(ApiCallResponse? response) {
    if (FFAppState().TipoDoc != 2) return;
    _salidaLote = _salidaValue(response, 'loteSugerido')?.toString() ?? '';
    _salidaAlmacen = _salidaValue(response, 'almacenLoteSugerido')?.toString() ?? '';
    _salidaDisponible = _salidaValue(response, 'cantidadDisponibleLote')?.toString() ?? '';
    _model.loteTextController.text = _salidaLote;
  }

  Future<void> _refreshSalida() async {
    if (FFAppState().TipoDoc != 2) return;
    final revision = ++_salidaRevision;
    final barcode = _model.codigoBarrasTextController.text.trim();
    final location = _model.ubicacionTextController.text.trim();
    setState(() { _applySalida(null); _salidaRefreshing = barcode.isNotEmpty; });
    if (barcode.isEmpty) return;
    try {
      final response = await WSInventariosGroup.leerCodigoBarrasCall.call(
        codigoBarras: barcode, almacen: _requestAlmacen,
        docCode: widget.docInterno, ubicacionO: location,
      );
      if (!mounted || revision != _salidaRevision) return;
      if (_model.codigoBarrasTextController.text.trim() != barcode ||
          _model.ubicacionTextController.text.trim() != location) return;
      if (!captureSaveSucceeded(response)) {
        await showCaptureSaveError(context, response);
        return;
      }
      setState(() { _model.codigobarras = response; _applySalida(response); });
    } catch (_) {
      if (mounted && revision == _salidaRevision) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:
          Text('No se pudo actualizar el lote. Consulta el c\u00f3digo antes de capturar.')));
      }
    } finally {
      if (mounted && revision == _salidaRevision) setState(() => _salidaRefreshing = false);
    }
  }


  void _loadEntradaLocation() {
    if (FFAppState().TipoDoc != 1) return;
    final almacen = (widget.almacen ?? '').trim().isNotEmpty
        ? widget.almacen!.trim() : FFAppState().almacen.trim();
    _entradaLocation = loadEntradaLocation(widget.docInterno, almacen);
    _entradaLocation!.then((value) {
      if (!mounted) return;
      setState(() => _model.ubicacionTextController.text = value);
    }, onError: (Object error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo consultar la ubicación. Vuelve a abrir la captura.')),
      );
    });
  }
  Map<String, dynamic>? _conteoRow;
  String? _conteoBarcode;

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => CapturaArticulosModel());
    _cantidadPendiente = quantityDisplay(widget.cantidad);

    _model.ubicacionTextController ??= TextEditingController();
    _model.ubicacionFocusNode ??= FocusNode();
    _loadEntradaLocation();

    _model.textController2 ??= TextEditingController();
    _model.textFieldFocusNode ??= FocusNode();
    _model.textController2?.text = _requestAlmacen;
    if ((widget.almacen ?? '').trim().isNotEmpty) {
      FFAppState().almacen = widget.almacen!.trim();
    }

    _model.codigoBarrasTextController ??= TextEditingController();
    _model.codigoBarrasFocusNode ??= FocusNode();

    _model.textField1TextController ??= TextEditingController();
    _model.textField1FocusNode ??= FocusNode();

    _model.loteTextController ??= TextEditingController();
    _model.loteFocusNode ??= FocusNode();

    _model.cantidadTextController ??= TextEditingController();
    _model.cantidadFocusNode ??= FocusNode();
    if (FFAppState().TipoDoc == 4) {
      _model.ubicacionTextController.text = widget.ubicacion ?? '';
      _model.codigoBarrasTextController.text = widget.codigoBarras ?? '';
      _model.loteTextController.text = widget.lote ?? '';
      _model.textField1TextController.text = widget.nombreArticulo ?? '';
      _model.nombre = widget.nombreArticulo ?? '';
      _model.articulo = widget.itemCode ?? '';
      if ((widget.linea ?? '').isNotEmpty) {
        _conteoRow = {'lineNum': widget.linea, 'itemCode': widget.itemCode,
          'almacen': widget.almacen, 'ubicacion': widget.ubicacion};
        _conteoBarcode = widget.codigoBarras ?? '';
      }
    }
  }

  Future<void> _leerConteo(String barcode) async {
    if (_model.isLoading || _salidaRefreshing || barcode.trim().isEmpty) return;
    setState(() { _model.isLoading = true; _model.loadingMessage = 'Consultando código...'; });
    _conteoRow = null;
    try {
      final row = await resolverArticuloConteo(context,
          docCode: widget.docInterno ?? '', barcode: barcode, linea: widget.linea ?? '');
      if (!mounted || row == null) return;
      _conteoRow = row; _additionalDescriptionArticle = row;
      _conteoBarcode = barcode.trim();
      _model.codigoBarrasTextController.text = barcode.trim();
      _model.textField1TextController.text = conteoText(row, ['itemName']);
      _model.textController2.text = conteoText(row, ['almacen']);
      _model.ubicacionTextController.text = conteoText(row, ['ubicacion']);
      _model.loteTextController.text = conteoText(row, ['lote']);
      _model.articulo = conteoText(row, ['itemCode']);
      _model.nombre = conteoText(row, ['itemName']);
      final quantity = quantityFromBarcode(barcode);
      if (quantity != null) _model.cantidadTextController.text = quantity.toString();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(conteoErrorText(error))));
      }
    } finally {
      if (mounted) setState(() => _model.isLoading = false);
    }
  }

  Future<void> _capturarConteo() async {
    if (_model.isLoading || _salidaRefreshing) return;
    if (_conteoRow == null || _conteoBarcode != _model.codigoBarrasTextController.text.trim()) {
      await _leerConteo(_model.codigoBarrasTextController.text);
    }
    if (!mounted || _conteoRow == null) return;
    final cantidad = int.tryParse(_model.cantidadTextController.text.trim());
    if (cantidad == null || cantidad < 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:
          Text('Ingresa una cantidad mayor o igual a cero.')));
      return;
    }
    setState(() { _model.isLoading = true; _model.loadingMessage = 'Guardando artículo...'; });
    try {
      final response = await WSInventariosGroup.guardarArticuloCall.call(
        docCode: widget.docInterno, tipoDocumento: '4', usuario: FFAppState().idUsuario,
        codigoArticulo: conteoText(_conteoRow, ['itemCode']), codigoBarras: _model.codigoBarrasTextController.text.trim(),
        linea: conteoText(_conteoRow, ['lineNum']), cantidad: cantidad, almacenD: conteoText(_conteoRow, ['almacen']),
        ubicacionD: conteoText(_conteoRow, ['ubicacion']), lote: _model.loteTextController.text.trim(), unidad: 0,
      );
      checkConteoResponse(response);
      // Clear the submitted quantity before refreshing: every save adds to the total.
      _model.cantidadTextController?.clear();
      final refreshed = await Future.wait([
        WSInventariosGroup.articulosPendientesCall.call(docCode: widget.docInterno),
        WSInventariosGroup.obtenerArticulosPorDocumentoCall.call(docId: widget.docInterno),
      ]);
      for (final result in refreshed) { checkConteoResponse(result); }
      if (!mounted) return;
      context.pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _model.isLoading = false);
      await showDialog<void>(context: context, builder: (context) => AlertDialog(
        title: const Text('Conteo'), content: Text(conteoErrorText(error)),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Entendido'))],
      ));
    } finally { if (mounted) setState(() => _model.isLoading = false); }
  }

  String get _requestAlmacen {
    for (final value in [
      widget.almacen,
      _model.textController2?.text,
      _model.almacen,
      FFAppState().almacen,
    ]) {
      final almacen = (value ?? '').trim();
      if (almacen.isNotEmpty) return almacen;
    }
    return '';
  }

  bool _showBarcodeResult(ApiCallResponse? response) {
    if (!mounted) return false;
    _model.codigobarras = response;
    _applySalida(captureSaveSucceeded(response) ? response : null);
    final itemCode = getJsonField(response?.jsonBody, r'''$.valores.itemCode''')
        ?.toString()
        .trim();
    final success = (FFAppState().TipoDoc != 4 || itemCode == widget.itemCode) && response?.succeeded == true &&
        getJsonField(response?.jsonBody, r'''$.error''') != true &&
        itemCode != null &&
        itemCode.isNotEmpty;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
      backgroundColor: success ? Colors.green.shade700 : Colors.red.shade700,
      duration: const Duration(seconds: 2),
      content: Row(children: [
        Icon(success ? Icons.check_circle : Icons.error_outline,
            color: Colors.white),
        const SizedBox(width: 10),
        Expanded(
            child: Text(
          success ? 'Código leído correctamente' : 'No se pudo leer el código',
          style: const TextStyle(color: Colors.white),
        )),
      ]),
    ));
    return success;
  }

  @override
  void dispose() {
    _model.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    context.watch<FFAppState>();

    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: Scaffold(
        key: scaffoldKey,
        appBar: AppBar(

          backgroundColor: FlutterFlowTheme.of(context).primary,
          automaticallyImplyLeading: false,
          leading: FlutterFlowIconButton(
            borderColor: Colors.transparent,
            borderRadius: 20.0,
            borderWidth: 1.0,
            buttonSize: 40.0,
            icon: Icon(
              Icons.arrow_back_rounded,
              color: FlutterFlowTheme.of(context).primaryBackground,
              size: 24.0,
            ),
            onPressed: () async {
              context.safePop();
            },
          ),
          title: Text(
            'It One - Inventarios Móviles',
            style: FlutterFlowTheme.of(context).titleMedium.override(
                  font: GoogleFonts.readexPro(
                    fontWeight: FontWeight.w600,
                    fontStyle:
                        FlutterFlowTheme.of(context).titleMedium.fontStyle,
                  ),
                  color: FlutterFlowTheme.of(context).primaryBackground,
                  fontSize: 18.0,
                  letterSpacing: 0.0,
                  fontWeight: FontWeight.w600,
                  fontStyle: FlutterFlowTheme.of(context).titleMedium.fontStyle,
                ),
          ),
          actions: const [],
          centerTitle: false,
          elevation: 1.0,
        ),
        body: SafeArea(
          top: true,
          child: Stack(
            children: [
              AbsorbPointer(
                absorbing: _model.isLoading,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.max,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.max,
                        children: [
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsetsDirectional.fromSTEB(
                                  15.0, 15.0, 15.0, 15.0),
                              child: Container(
                                width: 392.1,
                                decoration: BoxDecoration(
                                  color: FlutterFlowTheme.of(context)
                                      .secondaryBackground,
                                  borderRadius: BorderRadius.circular(10.0),
                                  border: Border.all(
                                    color:
                                        FlutterFlowTheme.of(context).alternate,
                                  ),
                                ),
                                child: Padding(
                                  padding: const EdgeInsetsDirectional.fromSTEB(
                                      10.0, 10.0, 10.0, 10.0),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.max,
                                    children: [
                                      Padding(
                                        padding: const EdgeInsetsDirectional
                                            .fromSTEB(0.0, 0.0, 0.0, 10.0),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.max,
                                          children: [
                                            Expanded(
                                              child: Align(
                                                alignment:
                                                    const AlignmentDirectional(
                                                        0.0, 0.0),
                                                child: Text(
                                                  FFAppState().TipoDoc == 2
                                                      ? 'Captura Salida Mercancía'
                                                      : 'Captura Entrada Mercancía',
                                                  style: FlutterFlowTheme.of(
                                                          context)
                                                      .bodyMedium
                                                      .override(
                                                        font: GoogleFonts.inter(
                                                          fontWeight:
                                                              FontWeight.bold,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .bodyMedium
                                                                  .fontStyle,
                                                        ),
                                                        fontSize: 18.0,
                                                        letterSpacing: 0.0,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        fontStyle:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .fontStyle,
                                                        decoration:
                                                            TextDecoration
                                                                .underline,
                                                      ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    DocumentPartnerHeader(docInterno: widget.docInterno),
                                      Row(
                                        mainAxisSize: MainAxisSize.max,
                                        children: [
                                          Text(
                                            'Folio SAP:  ',
                                            style: FlutterFlowTheme.of(context)
                                                .bodyMedium
                                                .override(
                                                  font: GoogleFonts.inter(
                                                    fontWeight: FontWeight.w500,
                                                    fontStyle:
                                                        FlutterFlowTheme.of(
                                                                context)
                                                            .bodyMedium
                                                            .fontStyle,
                                                  ),
                                                  fontSize: 16.0,
                                                  letterSpacing: 0.0,
                                                  fontWeight: FontWeight.w500,
                                                  fontStyle:
                                                      FlutterFlowTheme.of(
                                                              context)
                                                          .bodyMedium
                                                          .fontStyle,
                                                ),
                                          ),
                                          Text(
                                            valueOrDefault<String>(
                                              widget.docNum,
                                              'Sin folio SAP',
                                            ),
                                            style: FlutterFlowTheme.of(context)
                                                .bodyMedium
                                                .override(
                                                  font: GoogleFonts.inter(
                                                    fontWeight: FontWeight.w500,
                                                    fontStyle:
                                                        FlutterFlowTheme.of(
                                                                context)
                                                            .bodyMedium
                                                            .fontStyle,
                                                  ),
                                                  letterSpacing: 0.0,
                                                  fontWeight: FontWeight.w500,
                                                  fontStyle:
                                                      FlutterFlowTheme.of(
                                                              context)
                                                          .bodyMedium
                                                          .fontStyle,
                                                ),
                                          ),
                                        ],
                                      ),
                                      if (widget.fromButton ?? true)
                                        Row(
                                          mainAxisSize: MainAxisSize.max,
                                          children: [
                                            Expanded(
                                              child: Padding(
                                                padding:
                                                    const EdgeInsetsDirectional
                                                        .fromSTEB(
                                                        0.0, 10.0, 0.0, 10.0),
                                                child: Text(
                                                  'Artículo Captura : ',
                                                  style: FlutterFlowTheme.of(
                                                          context)
                                                      .bodyMedium
                                                      .override(
                                                        font: GoogleFonts.inter(
                                                          fontWeight:
                                                              FontWeight.bold,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .bodyMedium
                                                                  .fontStyle,
                                                        ),
                                                        fontSize: 16.0,
                                                        letterSpacing: 0.0,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        fontStyle:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .fontStyle,
                                                      ),
                                                ),
                                              ),
                                            ),
                                            Expanded(
                                              child: Padding(
                                                padding:
                                                    const EdgeInsetsDirectional
                                                        .fromSTEB(
                                                        0.0, 10.0, 0.0, 10.0),
                                                child: Text(
                                                  valueOrDefault<String>(
                                                    widget.itemCode,
                                                    '0',
                                                  ),
                                                  style: FlutterFlowTheme.of(
                                                          context)
                                                      .bodyMedium
                                                      .override(
                                                        font: GoogleFonts.inter(
                                                          fontWeight:
                                                              FontWeight.w500,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .bodyMedium
                                                                  .fontStyle,
                                                        ),
                                                        letterSpacing: 0.0,
                                                        fontWeight:
                                                            FontWeight.w500,
                                                        fontStyle:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .fontStyle,
                                                      ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (FFAppState().TipoDoc == 4 && (widget.linea ?? '').isNotEmpty)
                        Padding(padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Text('Cantidad pendiente: ${quantityDisplay(widget.cantidad ?? '—')}',
                            style: FlutterFlowTheme.of(context).bodyMedium)),
                      SizedBox(
                        child: Padding(
                          padding: const EdgeInsetsDirectional.fromSTEB(
                              20.0, 20.0, 20.0, 10.0),
                          child: Container(
                            decoration: BoxDecoration(
                              color: FlutterFlowTheme.of(context)
                                  .secondaryBackground,
                              borderRadius: BorderRadius.circular(16.0),
                              border: Border.all(
                                color: FlutterFlowTheme.of(context).alternate,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  blurRadius: 6.0,
                                  color: Color(0x1B090F13),
                                  offset: Offset(0.0, 2.0),
                                ),
                              ],
                            ),
                            child: Padding(
                              padding: const EdgeInsetsDirectional.fromSTEB(
                                  10.0, 10.0, 10.0, 0.0),
                              child: Column(
                                mainAxisSize: MainAxisSize.max,
                                children: [
                                  Padding(
                                    padding:
                                        const EdgeInsetsDirectional.fromSTEB(
                                            0.0, 0.0, 0.0, 10.0),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.max,
                                      children: [
                                        Expanded(
                                          child: Align(
                                            alignment:
                                                const AlignmentDirectional(
                                                    -1.0, 0.0),
                                            child: Text(
                                              'Captura Artículo',
                                              style: FlutterFlowTheme.of(
                                                      context)
                                                  .bodyMedium
                                                  .override(
                                                    font: GoogleFonts.inter(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      fontStyle:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .bodyMedium
                                                              .fontStyle,
                                                    ),
                                                    fontSize: 16.0,
                                                    letterSpacing: 0.0,
                                                    fontWeight: FontWeight.bold,
                                                    fontStyle:
                                                        FlutterFlowTheme.of(
                                                                context)
                                                            .bodyMedium
                                                            .fontStyle,
                                                    decoration: TextDecoration
                                                        .underline,
                                                  ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (FFAppState().TipoDoc != 4)
                                    Padding(
                                    padding: const EdgeInsets.all(6.0),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.max,
                                      children: [
                                        Text(
                                          'Ubicacion  ',
                                          style: FlutterFlowTheme.of(context)
                                              .bodyMedium
                                              .override(
                                                font: GoogleFonts.inter(
                                                  fontWeight: FontWeight.w500,
                                                  fontStyle:
                                                      FlutterFlowTheme.of(
                                                              context)
                                                          .bodyMedium
                                                          .fontStyle,
                                                ),
                                                letterSpacing: 0.0,
                                                fontWeight: FontWeight.w500,
                                                fontStyle:
                                                    FlutterFlowTheme.of(context)
                                                        .bodyMedium
                                                        .fontStyle,
                                              ),
                                        ),
                                        Expanded(
                                          child: Container(
                                            child: TextFormField(
                                                  readOnly: FFAppState().TipoDoc == 1 || FFAppState().TipoDoc == 4,
                                              controller: _model
                                                  .ubicacionTextController,
                                              onChanged: (_) { _refreshSalida(); },
                                              focusNode:
                                                  _model.ubicacionFocusNode,
                                              autofocus: FFAppState().TipoDoc != 1,
                                              enabled: !_model.isLoading,
                                              obscureText: false,
                                              decoration: InputDecoration(
                                                isDense: true,
                                                labelStyle:
                                                    FlutterFlowTheme.of(context)
                                                        .labelMedium
                                                        .override(
                                                          font:
                                                              GoogleFonts.inter(
                                                            fontWeight:
                                                                FlutterFlowTheme.of(
                                                                        context)
                                                                    .labelMedium
                                                                    .fontWeight,
                                                            fontStyle:
                                                                FlutterFlowTheme.of(
                                                                        context)
                                                                    .labelMedium
                                                                    .fontStyle,
                                                          ),
                                                          letterSpacing: 0.0,
                                                          fontWeight:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .labelMedium
                                                                  .fontWeight,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .labelMedium
                                                                  .fontStyle,
                                                        ),
                                                hintStyle:
                                                    FlutterFlowTheme.of(context)
                                                        .labelMedium
                                                        .override(
                                                          font:
                                                              GoogleFonts.inter(
                                                            fontWeight:
                                                                FlutterFlowTheme.of(
                                                                        context)
                                                                    .labelMedium
                                                                    .fontWeight,
                                                            fontStyle:
                                                                FlutterFlowTheme.of(
                                                                        context)
                                                                    .labelMedium
                                                                    .fontStyle,
                                                          ),
                                                          letterSpacing: 0.0,
                                                          fontWeight:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .labelMedium
                                                                  .fontWeight,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .labelMedium
                                                                  .fontStyle,
                                                        ),
                                                enabledBorder:
                                                    OutlineInputBorder(
                                                  borderSide: BorderSide(
                                                    color: FlutterFlowTheme.of(
                                                            context)
                                                        .alternate,
                                                    width: 1.0,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          8.0),
                                                ),
                                                focusedBorder:
                                                    OutlineInputBorder(
                                                  borderSide: const BorderSide(
                                                    color: Color(0x00000000),
                                                    width: 1.0,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          8.0),
                                                ),
                                                errorBorder: OutlineInputBorder(
                                                  borderSide: BorderSide(
                                                    color: FlutterFlowTheme.of(
                                                            context)
                                                        .error,
                                                    width: 1.0,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          8.0),
                                                ),
                                                focusedErrorBorder:
                                                    OutlineInputBorder(
                                                  borderSide: BorderSide(
                                                    color: FlutterFlowTheme.of(
                                                            context)
                                                        .error,
                                                    width: 1.0,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          8.0),
                                                ),
                                                filled: true,
                                                fillColor: FFAppState().TipoDoc == 1
                                                    ? FlutterFlowTheme.of(context).alternate
                                                    : FlutterFlowTheme.of(context).secondaryBackground,
                                              ),
                                              style:
                                                  FlutterFlowTheme.of(context)
                                                      .bodyMedium
                                                      .override(
                                                        font: GoogleFonts.inter(
                                                          fontWeight:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .bodyMedium
                                                                  .fontWeight,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .bodyMedium
                                                                  .fontStyle,
                                                        ),
                                                        letterSpacing: 0.0,
                                                        fontWeight:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .fontWeight,
                                                        fontStyle:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .fontStyle,
                                                      ),
                                              keyboardType:
                                                  TextInputType.text,
                                              cursorColor:
                                                  FlutterFlowTheme.of(context)
                                                      .primaryText,
                                              enableInteractiveSelection: true,
                                              validator: _model
                                                  .ubicacionTextControllerValidator
                                                  .asValidator(context),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.all(6.0),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.max,
                                      children: [
                                        Text(
                                          'Almacén    ',
                                          style: FlutterFlowTheme.of(context)
                                              .bodyMedium
                                              .override(
                                                font: GoogleFonts.inter(
                                                  fontWeight: FontWeight.w500,
                                                  fontStyle:
                                                      FlutterFlowTheme.of(
                                                              context)
                                                          .bodyMedium
                                                          .fontStyle,
                                                ),
                                                letterSpacing: 0.0,
                                                fontWeight: FontWeight.w500,
                                                fontStyle:
                                                    FlutterFlowTheme.of(context)
                                                        .bodyMedium
                                                        .fontStyle,
                                              ),
                                        ),
                                        Expanded(
                                          child: Container(
                                            child: TextFormField(
                                                  readOnly: FFAppState().TipoDoc == 4,
                                              controller:
                                                  _model.textController2,
                                              focusNode:
                                                  _model.textFieldFocusNode,
                                              autofocus: false,
                                              enabled: false,
                                              obscureText: false,
                                              decoration: InputDecoration(
                                                isDense: true,
                                                labelStyle:
                                                    FlutterFlowTheme.of(context)
                                                        .labelMedium
                                                        .override(
                                                          font:
                                                              GoogleFonts.inter(
                                                            fontWeight:
                                                                FlutterFlowTheme.of(
                                                                        context)
                                                                    .labelMedium
                                                                    .fontWeight,
                                                            fontStyle:
                                                                FlutterFlowTheme.of(
                                                                        context)
                                                                    .labelMedium
                                                                    .fontStyle,
                                                          ),
                                                          letterSpacing: 0.0,
                                                          fontWeight:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .labelMedium
                                                                  .fontWeight,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .labelMedium
                                                                  .fontStyle,
                                                        ),
                                                hintStyle:
                                                    FlutterFlowTheme.of(context)
                                                        .labelMedium
                                                        .override(
                                                          font:
                                                              GoogleFonts.inter(
                                                            fontWeight:
                                                                FlutterFlowTheme.of(
                                                                        context)
                                                                    .labelMedium
                                                                    .fontWeight,
                                                            fontStyle:
                                                                FlutterFlowTheme.of(
                                                                        context)
                                                                    .labelMedium
                                                                    .fontStyle,
                                                          ),
                                                          letterSpacing: 0.0,
                                                          fontWeight:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .labelMedium
                                                                  .fontWeight,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .labelMedium
                                                                  .fontStyle,
                                                        ),
                                                enabledBorder:
                                                    OutlineInputBorder(
                                                  borderSide: const BorderSide(
                                                    color: Color(0x00000000),
                                                    width: 1.0,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          8.0),
                                                ),
                                                focusedBorder:
                                                    OutlineInputBorder(
                                                  borderSide: const BorderSide(
                                                    color: Color(0x00000000),
                                                    width: 1.0,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          8.0),
                                                ),
                                                errorBorder: OutlineInputBorder(
                                                  borderSide: BorderSide(
                                                    color: FlutterFlowTheme.of(
                                                            context)
                                                        .error,
                                                    width: 1.0,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          8.0),
                                                ),
                                                focusedErrorBorder:
                                                    OutlineInputBorder(
                                                  borderSide: BorderSide(
                                                    color: FlutterFlowTheme.of(
                                                            context)
                                                        .error,
                                                    width: 1.0,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          8.0),
                                                ),
                                                filled: true,
                                                fillColor:
                                                    FlutterFlowTheme.of(context)
                                                        .alternate,
                                              ),
                                              style:
                                                  FlutterFlowTheme.of(context)
                                                      .bodyMedium
                                                      .override(
                                                        font: GoogleFonts.inter(
                                                          fontWeight:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .bodyMedium
                                                                  .fontWeight,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .bodyMedium
                                                                  .fontStyle,
                                                        ),
                                                        letterSpacing: 0.0,
                                                        fontWeight:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .fontWeight,
                                                        fontStyle:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .fontStyle,
                                                      ),
                                              cursorColor:
                                                  FlutterFlowTheme.of(context)
                                                      .primaryText,
                                              enableInteractiveSelection: true,
                                              validator: _model
                                                  .textController2Validator
                                                  .asValidator(context),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.all(6.0),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.max,
                                      children: [
                                        Text(
                                          'Artículo      ',
                                          style: FlutterFlowTheme.of(context)
                                              .bodyMedium
                                              .override(
                                                font: GoogleFonts.inter(
                                                  fontWeight: FontWeight.w500,
                                                  fontStyle:
                                                      FlutterFlowTheme.of(
                                                              context)
                                                          .bodyMedium
                                                          .fontStyle,
                                                ),
                                                letterSpacing: 0.0,
                                                fontWeight: FontWeight.w500,
                                                fontStyle:
                                                    FlutterFlowTheme.of(context)
                                                        .bodyMedium
                                                        .fontStyle,
                                              ),
                                        ),
                                        Expanded(
                                          child: Container(
                                            child: TextFormField(
                                              controller: _model
                                                  .codigoBarrasTextController,
                                              focusNode:
                                                  _model.codigoBarrasFocusNode,
                                              // Keep scanner Enter from closing the input connection.
                                              onEditingComplete: () {},
                                              keyboardType: TextInputType.text,
                                              autocorrect: false,
                                              enableSuggestions: false,
                                              onFieldSubmitted: (_) async {
                                                if (_model.isLoading || _salidaRefreshing) return;
                                                if (FFAppState().TipoDoc == 4) {
                                                  await _leerConteo(_model.codigoBarrasTextController.text);
                                                  return;
                                                }
                                                final requestAlmacen =
                                                    _requestAlmacen;
                                                if (requestAlmacen.isEmpty) {
                                                  ScaffoldMessenger.of(context)
                                                      .showSnackBar(
                                                    SnackBar(
                                                      content: Text(
                                                        'Selecciona un almacen antes de leer el codigo.',
                                                        style: TextStyle(
                                                          color: FlutterFlowTheme
                                                                  .of(context)
                                                              .info,
                                                        ),
                                                      ),
                                                      duration: const Duration(
                                                          milliseconds: 2500),
                                                      backgroundColor:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .error,
                                                    ),
                                                  );
                                                  return;
                                                }
                                                FFAppState().almacen =
                                                    requestAlmacen;
                                                _model.loadingMessage =
                                                    'Consultando código...';
                                                _model.codigoEscaneado = _model
                                                    .codigoBarrasTextController
                                                    .text
                                                    .trim();
                                                _model.isLoading = true;
                                                safeSetState(() {});

                                                try {
                                                  _model.codigobarras =
                                                      await WSInventariosGroup
                                                          .leerCodigoBarrasCall
                                                          .call(
                                                    codigoBarras: _model
                                                        .codigoBarrasTextController
                                                        .text,
                                                    almacen: requestAlmacen,
                                                    docCode: FFAppState().TipoDoc == 2 ? widget.docInterno : null,
                                                    ubicacionO: FFAppState().TipoDoc == 2 ? _model.ubicacionTextController.text.trim() : null,
                                                  );
                                                } finally {
                                                  _model.isLoading = false;
                                                  _model.codigoEscaneado = null;
                                                  safeSetState(() {});
                                                }

                                                if (_showBarcodeResult(
                                                    _model.codigobarras)) {
                                                  final barcodeQuantity =
                                                      quantityFromBarcode(_model
                                                          .codigoBarrasTextController
                                                          .text);
                                                  if (barcodeQuantity != null) {
                                                    _model.cantidadTextController
                                                            .text =
                                                        barcodeQuantity
                                                            .toString();
                                                  }
                                                  _model.almacen =
                                                      requestAlmacen;
                                                  safeSetState(() {});
                                                  _model.nombre = getJsonField(
                                                    (_model.codigobarras
                                                            ?.jsonBody ??
                                                        ''),
                                                    r'''$.valores.itemName''',
                                                  ).toString();
 _additionalDescriptionArticle = getJsonField(_model.codigobarras?.jsonBody, r'''$.valores''');
                                                  safeSetState(() {});
                                                  FFAppState().unidad =
                                                      getJsonField(
                                                    (_model.codigobarras
                                                            ?.jsonBody ??
                                                        ''),
                                                    r'''$.valores.unidad''',
                                                  );
                                                  safeSetState(() {});
                                                  safeSetState(() {
                                                    _model.textController2
                                                        ?.text = requestAlmacen;
                                                  });
                                                  safeSetState(() {
                                                    _model
                                                        .textField1TextController
                                                        ?.text = getJsonField(
                                                      (_model.codigobarras
                                                              ?.jsonBody ??
                                                          ''),
                                                      r'''$.valores.itemName''',
                                                    ).toString();
                                                  });
                                                  if (FFAppState().TipoDoc == 2 || FFAppState().TipoDoc == 4) {
                                                    safeSetState(() {
                                                      _model.loteTextController?.text =
                                                          _salidaValue(_model.codigobarras, 'loteSugerido')?.toString() ??
                                                              '';
                                                    });
                                                  }
                                                  HapticFeedback.lightImpact();
                                                  if (mounted && FFAppState().TipoDoc == 2) {
                                                    _model.cantidadFocusNode?.requestFocus();
                                                  }
                                                } else {
                                                  await showDialog(
                                                    context: context,
                                                    builder:
                                                        (alertDialogContext) {
                                                      return AlertDialog(
                                                        title: const Text(
                                                            'Lectura fallida'),
                                                        content:
                                                            Text(getJsonField(
                                                          (_model.codigobarras
                                                                  ?.jsonBody ??
                                                              ''),
                                                          r'''$.descripcion''',
                                                        ).toString()),
                                                        actions: [
                                                          TextButton(
                                                            onPressed: () =>
                                                                Navigator.pop(
                                                                    alertDialogContext),
                                                            child: const Text(
                                                                'Ok'),
                                                          ),
                                                        ],
                                                      );
                                                    },
                                                  );
                                                }

                                                safeSetState(() {});
                                              },
                                              autofocus: FFAppState().TipoDoc == 1,
                                              enabled: true,
                                              obscureText: false,
                                              decoration: InputDecoration(
                                                isDense: true,
                                                labelStyle:
                                                    FlutterFlowTheme.of(context)
                                                        .labelMedium
                                                        .override(
                                                          font:
                                                              GoogleFonts.inter(
                                                            fontWeight:
                                                                FlutterFlowTheme.of(
                                                                        context)
                                                                    .labelMedium
                                                                    .fontWeight,
                                                            fontStyle:
                                                                FlutterFlowTheme.of(
                                                                        context)
                                                                    .labelMedium
                                                                    .fontStyle,
                                                          ),
                                                          letterSpacing: 0.0,
                                                          fontWeight:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .labelMedium
                                                                  .fontWeight,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .labelMedium
                                                                  .fontStyle,
                                                        ),
                                                hintText: 'Código Barras',
                                                hintStyle:
                                                    FlutterFlowTheme.of(context)
                                                        .labelMedium
                                                        .override(
                                                          font:
                                                              GoogleFonts.inter(
                                                            fontWeight:
                                                                FlutterFlowTheme.of(
                                                                        context)
                                                                    .labelMedium
                                                                    .fontWeight,
                                                            fontStyle:
                                                                FlutterFlowTheme.of(
                                                                        context)
                                                                    .labelMedium
                                                                    .fontStyle,
                                                          ),
                                                          letterSpacing: 0.0,
                                                          fontWeight:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .labelMedium
                                                                  .fontWeight,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .labelMedium
                                                                  .fontStyle,
                                                        ),
                                                enabledBorder:
                                                    OutlineInputBorder(
                                                  borderSide: BorderSide(
                                                    color: FlutterFlowTheme.of(
                                                            context)
                                                        .alternate,
                                                    width: 1.0,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          8.0),
                                                ),
                                                focusedBorder:
                                                    OutlineInputBorder(
                                                  borderSide: const BorderSide(
                                                    color: Color(0x00000000),
                                                    width: 1.0,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          8.0),
                                                ),
                                                errorBorder: OutlineInputBorder(
                                                  borderSide: BorderSide(
                                                    color: FlutterFlowTheme.of(
                                                            context)
                                                        .error,
                                                    width: 1.0,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          8.0),
                                                ),
                                                focusedErrorBorder:
                                                    OutlineInputBorder(
                                                  borderSide: BorderSide(
                                                    color: FlutterFlowTheme.of(
                                                            context)
                                                        .error,
                                                    width: 1.0,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          8.0),
                                                ),
                                                filled: true,
                                                fillColor:
                                                    FlutterFlowTheme.of(context)
                                                        .secondaryBackground,
                                              ),
                                              style:
                                                  FlutterFlowTheme.of(context)
                                                      .bodyMedium
                                                      .override(
                                                        font: GoogleFonts.inter(
                                                          fontWeight:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .bodyMedium
                                                                  .fontWeight,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .bodyMedium
                                                                  .fontStyle,
                                                        ),
                                                        letterSpacing: 0.0,
                                                        fontWeight:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .fontWeight,
                                                        fontStyle:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .fontStyle,
                                                      ),
                                              cursorColor:
                                                  FlutterFlowTheme.of(context)
                                                      .primaryText,
                                              enableInteractiveSelection: true,
                                              validator: _model
                                                  .codigoBarrasTextControllerValidator
                                                  .asValidator(context),
                                            ),
                                          ),
                                        ),
                                        Padding(
                                          padding: const EdgeInsetsDirectional
                                              .fromSTEB(7.0, 0.0, 0.0, 0.0),
                                          child: FlutterFlowIconButton(
                                            borderRadius: 8.0,
                                            buttonSize: 40.0,
                                            fillColor:
                                                FlutterFlowTheme.of(context)
                                                    .primary,
                                            icon: Icon(
                                              Icons.camera_alt,
                                              color:
                                                  FlutterFlowTheme.of(context)
                                                      .info,
                                              size: 24.0,
                                            ),
                                            onPressed: () async {
                                              if (_model.isLoading || _salidaRefreshing) return;
                                              if (FFAppState().TipoDoc == 4) {
                                                await actions.scanBarcode(context);
                                                if (mounted) await _leerConteo(FFAppState().globalBarcode);
                                                return;
                                              }
                                              final requestAlmacen =
                                                  _requestAlmacen;
                                              if (requestAlmacen.isEmpty) {
                                                ScaffoldMessenger.of(context)
                                                    .showSnackBar(
                                                  SnackBar(
                                                    content: Text(
                                                      'Selecciona un almacen antes de leer el codigo.',
                                                      style: TextStyle(
                                                        color:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .info,
                                                      ),
                                                    ),
                                                    duration: const Duration(
                                                        milliseconds: 2500),
                                                    backgroundColor:
                                                        FlutterFlowTheme.of(
                                                                context)
                                                            .error,
                                                  ),
                                                );
                                                return;
                                              }
                                              FFAppState().almacen =
                                                  requestAlmacen;
                                              await actions.scanBarcode(
                                                context,
                                              );
                                              if (!mounted) return;
                                              final scannedCode = FFAppState()
                                                  .globalBarcode
                                                  .trim();
                                              if (scannedCode.isEmpty) {
                                                return;
                                              }

                                              _model.loadingMessage =
                                                  'Consultando código...';
                                              _model.codigoEscaneado =
                                                  scannedCode;
                                              _model.isLoading = true;
                                              safeSetState(() {});

                                              try {
                                                _model.codigobar =
                                                    await WSInventariosGroup
                                                        .leerCodigoBarrasCall
                                                        .call(
                                                  codigoBarras: scannedCode,
                                                  almacen: requestAlmacen,
                                                  docCode: FFAppState().TipoDoc == 2 ? widget.docInterno : null,
                                                  ubicacionO: FFAppState().TipoDoc == 2 ? _model.ubicacionTextController.text.trim() : null,
                                                );
                                              } finally {
                                                _model.isLoading = false;
                                                _model.codigoEscaneado = null;
                                                safeSetState(() {});
                                              }

                                              if (_showBarcodeResult(
                                                  _model.codigobar)) {
                                                final barcodeQuantity =
                                                    quantityFromBarcode(
                                                        scannedCode);
                                                if (barcodeQuantity != null) {
                                                  _model.cantidadTextController
                                                          .text =
                                                      barcodeQuantity
                                                          .toString();
                                                }
                                                FFAppState().unidad =
                                                    getJsonField(
                                                  (_model.codigobar?.jsonBody ??
                                                      ''),
                                                  r'''$.valores.unidad''',
                                                );
                                                safeSetState(() {});
                                                _model.almacen = requestAlmacen;
                                                safeSetState(() {});
                                                _model.nombre = getJsonField(
                                                  (_model.codigobar?.jsonBody ??
                                                      ''),
                                                  r'''$.valores.itemName''',
                                                ).toString();
 _additionalDescriptionArticle = getJsonField(_model.codigobar?.jsonBody, r'''$.valores''');
                                                safeSetState(() {});
                                                safeSetState(() {
                                                  _model.textController2?.text =
                                                      requestAlmacen;
                                                });
                                                safeSetState(() {
                                                  _model.codigoBarrasTextController
                                                          ?.text =
                                                      FFAppState()
                                                          .globalBarcode;
                                                });
                                                if (FFAppState().TipoDoc == 2 || FFAppState().TipoDoc == 4) {
                                                  safeSetState(() {
                                                    _model.loteTextController?.text =
                                                        _salidaValue(_model.codigobar, 'loteSugerido')?.toString() ??
                                                            '';
                                                  });
                                                }
                                                HapticFeedback.lightImpact();
                                                if (mounted && FFAppState().TipoDoc == 2) {
                                                  _model.cantidadFocusNode?.requestFocus();
                                                }
                                              } else {
                                                await showDialog(
                                                  context: context,
                                                  builder:
                                                      (alertDialogContext) {
                                                    return AlertDialog(
                                                      title: const Text(
                                                          'Lectura fallida'),
                                                      content:
                                                          Text(getJsonField(
                                                        (_model.codigobar
                                                                ?.jsonBody ??
                                                            ''),
                                                        r'''$.descripcion''',
                                                      ).toString()),
                                                      actions: [
                                                        TextButton(
                                                          onPressed: () =>
                                                              Navigator.pop(
                                                                  alertDialogContext),
                                                          child:
                                                              const Text('Ok'),
                                                        ),
                                                      ],
                                                    );
                                                  },
                                                );
                                              }

                                              safeSetState(() {});
                                            },
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (FFAppState().TipoDoc == 2)
                                    Padding(
                                      padding: const EdgeInsets.all(6.0),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.max,
                                        children: [
                                          SizedBox(
                                            width: 71.0,
                                            child: Text(
                                              'Lote sugerido',
                                              style:
                                                  FlutterFlowTheme.of(context)
                                                      .bodyMedium
                                                      .override(
                                                        font: GoogleFonts.inter(
                                                          fontWeight:
                                                              FontWeight.w500,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .bodyMedium
                                                                  .fontStyle,
                                                        ),
                                                        letterSpacing: 0.0,
                                                        fontWeight:
                                                            FontWeight.w500,
                                                        fontStyle:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .fontStyle,
                                                      ),
                                            ),
                                          ),
                                          Expanded(
                                            child: TextFormField(
                                              controller:
                                                  _model.loteTextController,
                                              focusNode: _model.loteFocusNode,
                                              autofocus: false,
                                              enabled: false,
                                              readOnly: true,
                                              obscureText: false,
                                              decoration: InputDecoration(
                                                isDense: true,
                                                hintText: 'Lote sugerido',
                                                disabledBorder: OutlineInputBorder(
                                                  borderSide: const BorderSide(color: Color(0x00000000)),
                                                  borderRadius: BorderRadius.circular(8.0),
                                                ),
                                                enabledBorder:
                                                    OutlineInputBorder(
                                                  borderSide: BorderSide(
                                                    color: FlutterFlowTheme.of(
                                                            context)
                                                        .alternate,
                                                    width: 1.0,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          8.0),
                                                ),
                                                focusedBorder:
                                                    OutlineInputBorder(
                                                  borderSide: BorderSide(
                                                    color: FlutterFlowTheme.of(
                                                            context)
                                                        .primary,
                                                    width: 1.0,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          8.0),
                                                ),
                                                filled: true,
                                                fillColor:
                                                    FlutterFlowTheme.of(context)
                                                        .alternate,
                                              ),
                                              style:
                                                  FlutterFlowTheme.of(context)
                                                      .bodyMedium
                                                      .override(
                                                        font:
                                                            GoogleFonts.inter(),
                                                        letterSpacing: 0.0,
                                                      ),
                                              cursorColor:
                                                  FlutterFlowTheme.of(context)
                                                      .primaryText,
                                              enableInteractiveSelection: true,
                                              validator: _model
                                                  .loteTextControllerValidator
                                                  .asValidator(context),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  if (FFAppState().TipoDoc == 2)
                                    SalidaLotSummary(lot: _salidaLote,
                                      available: _salidaDisponible,
                                      warehouse: _salidaAlmacen,
                                      loading: _salidaRefreshing,
                                      showLot: false),
                                  Padding(
                                    padding: const EdgeInsets.all(6.0),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.max,
                                      children: [
                                        Text(
                                          'Nombre      ',
                                          style: FlutterFlowTheme.of(context)
                                              .bodyMedium
                                              .override(
                                                font: GoogleFonts.inter(
                                                  fontWeight: FontWeight.w500,
                                                  fontStyle:
                                                      FlutterFlowTheme.of(
                                                              context)
                                                          .bodyMedium
                                                          .fontStyle,
                                                ),
                                                letterSpacing: 0.0,
                                                fontWeight: FontWeight.w500,
                                                fontStyle:
                                                    FlutterFlowTheme.of(context)
                                                        .bodyMedium
                                                        .fontStyle,
                                              ),
                                        ),
                                        Expanded(
                                          child: Container(
                                            child: TextFormField(
                                              controller: _model
                                                  .textField1TextController,
                                              focusNode:
                                                  _model.textField1FocusNode,
                                              autofocus: false,
                                              enabled: false,
                                              obscureText: false,
                                              decoration: InputDecoration(
                                                isDense: true,
                                                labelStyle:
                                                    FlutterFlowTheme.of(context)
                                                        .labelMedium
                                                        .override(
                                                          font:
                                                              GoogleFonts.inter(
                                                            fontWeight:
                                                                FlutterFlowTheme.of(
                                                                        context)
                                                                    .labelMedium
                                                                    .fontWeight,
                                                            fontStyle:
                                                                FlutterFlowTheme.of(
                                                                        context)
                                                                    .labelMedium
                                                                    .fontStyle,
                                                          ),
                                                          letterSpacing: 0.0,
                                                          fontWeight:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .labelMedium
                                                                  .fontWeight,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .labelMedium
                                                                  .fontStyle,
                                                        ),
                                                hintStyle:
                                                    FlutterFlowTheme.of(context)
                                                        .labelMedium
                                                        .override(
                                                          font:
                                                              GoogleFonts.inter(
                                                            fontWeight:
                                                                FlutterFlowTheme.of(
                                                                        context)
                                                                    .labelMedium
                                                                    .fontWeight,
                                                            fontStyle:
                                                                FlutterFlowTheme.of(
                                                                        context)
                                                                    .labelMedium
                                                                    .fontStyle,
                                                          ),
                                                          letterSpacing: 0.0,
                                                          fontWeight:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .labelMedium
                                                                  .fontWeight,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .labelMedium
                                                                  .fontStyle,
                                                        ),
                                                enabledBorder:
                                                    OutlineInputBorder(
                                                  borderSide: const BorderSide(
                                                    color: Color(0x00000000),
                                                    width: 1.0,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          8.0),
                                                ),
                                                focusedBorder:
                                                    OutlineInputBorder(
                                                  borderSide: const BorderSide(
                                                    color: Color(0x00000000),
                                                    width: 1.0,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          8.0),
                                                ),
                                                errorBorder: OutlineInputBorder(
                                                  borderSide: BorderSide(
                                                    color: FlutterFlowTheme.of(
                                                            context)
                                                        .error,
                                                    width: 1.0,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          8.0),
                                                ),
                                                focusedErrorBorder:
                                                    OutlineInputBorder(
                                                  borderSide: BorderSide(
                                                    color: FlutterFlowTheme.of(
                                                            context)
                                                        .error,
                                                    width: 1.0,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          8.0),
                                                ),
                                                filled: true,
                                                fillColor:
                                                    FlutterFlowTheme.of(context)
                                                        .alternate,
                                              ),
                                              style:
                                                  FlutterFlowTheme.of(context)
                                                      .bodyMedium
                                                      .override(
                                                        font: GoogleFonts.inter(
                                                          fontWeight:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .bodyMedium
                                                                  .fontWeight,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .bodyMedium
                                                                  .fontStyle,
                                                        ),
                                                        letterSpacing: 0.0,
                                                        fontWeight:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .fontWeight,
                                                        fontStyle:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .fontStyle,
                                                      ),
                                              cursorColor:
                                                  FlutterFlowTheme.of(context)
                                                      .primaryText,
                                              enableInteractiveSelection: true,
                                              validator: _model
                                                  .textField1TextControllerValidator
                                                  .asValidator(context),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  ArticleDescription(_additionalDescriptionArticle),
                                  if (_mostrarPendiente)
                                    Padding(
                                      padding: const EdgeInsets.all(6),
                                      child: _pendienteError
                                          ? TextButton(onPressed: _actualizarPendiente,
                                              child: const Text('Actualizar cantidad pendiente'))
                                          : Text(_pendienteRefreshing
                                              ? 'Actualizando cantidad pendiente…'
                                              : 'Cantidad pendiente: ${_cantidadPendiente?.isNotEmpty == true ? _cantidadPendiente : '—'}',
                                              style: FlutterFlowTheme.of(context).bodyMedium),
                                    ),
                                  Padding(
                                    padding: const EdgeInsets.all(6.0),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.max,
                                      children: [
                                        Text(
                                          'Cantidad    ',
                                          style: FlutterFlowTheme.of(context)
                                              .bodyMedium
                                              .override(
                                                font: GoogleFonts.inter(
                                                  fontWeight: FontWeight.w500,
                                                  fontStyle:
                                                      FlutterFlowTheme.of(
                                                              context)
                                                          .bodyMedium
                                                          .fontStyle,
                                                ),
                                                letterSpacing: 0.0,
                                                fontWeight: FontWeight.w500,
                                                fontStyle:
                                                    FlutterFlowTheme.of(context)
                                                        .bodyMedium
                                                        .fontStyle,
                                              ),
                                        ),
                                        Expanded(
                                          child: Container(
                                            child: TextFormField(
                                              controller:
                                                  _model.cantidadTextController,
                                              focusNode:
                                                  _model.cantidadFocusNode,
                                              autofocus: false,
                                              enabled: true,
                                              obscureText: false,
                                              decoration: InputDecoration(
                                                isDense: true,
                                                labelStyle:
                                                    FlutterFlowTheme.of(context)
                                                        .labelMedium
                                                        .override(
                                                          font:
                                                              GoogleFonts.inter(
                                                            fontWeight:
                                                                FlutterFlowTheme.of(
                                                                        context)
                                                                    .labelMedium
                                                                    .fontWeight,
                                                            fontStyle:
                                                                FlutterFlowTheme.of(
                                                                        context)
                                                                    .labelMedium
                                                                    .fontStyle,
                                                          ),
                                                          letterSpacing: 0.0,
                                                          fontWeight:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .labelMedium
                                                                  .fontWeight,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .labelMedium
                                                                  .fontStyle,
                                                        ),
                                                hintStyle:
                                                    FlutterFlowTheme.of(context)
                                                        .labelMedium
                                                        .override(
                                                          font:
                                                              GoogleFonts.inter(
                                                            fontWeight:
                                                                FlutterFlowTheme.of(
                                                                        context)
                                                                    .labelMedium
                                                                    .fontWeight,
                                                            fontStyle:
                                                                FlutterFlowTheme.of(
                                                                        context)
                                                                    .labelMedium
                                                                    .fontStyle,
                                                          ),
                                                          letterSpacing: 0.0,
                                                          fontWeight:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .labelMedium
                                                                  .fontWeight,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .labelMedium
                                                                  .fontStyle,
                                                        ),
                                                enabledBorder:
                                                    OutlineInputBorder(
                                                  borderSide: BorderSide(
                                                    color: FlutterFlowTheme.of(
                                                            context)
                                                        .alternate,
                                                    width: 1.0,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          8.0),
                                                ),
                                                focusedBorder:
                                                    OutlineInputBorder(
                                                  borderSide: const BorderSide(
                                                    color: Color(0x00000000),
                                                    width: 1.0,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          8.0),
                                                ),
                                                errorBorder: OutlineInputBorder(
                                                  borderSide: BorderSide(
                                                    color: FlutterFlowTheme.of(
                                                            context)
                                                        .error,
                                                    width: 1.0,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          8.0),
                                                ),
                                                focusedErrorBorder:
                                                    OutlineInputBorder(
                                                  borderSide: BorderSide(
                                                    color: FlutterFlowTheme.of(
                                                            context)
                                                        .error,
                                                    width: 1.0,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          8.0),
                                                ),
                                                filled: true,
                                                fillColor:
                                                    FlutterFlowTheme.of(context)
                                                        .secondaryBackground,
                                              ),
                                              style:
                                                  FlutterFlowTheme.of(context)
                                                      .bodyMedium
                                                      .override(
                                                        font: GoogleFonts.inter(
                                                          fontWeight:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .bodyMedium
                                                                  .fontWeight,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .bodyMedium
                                                                  .fontStyle,
                                                        ),
                                                        letterSpacing: 0.0,
                                                        fontWeight:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .fontWeight,
                                                        fontStyle:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .fontStyle,
                                                      ),
                                              keyboardType:
                                                  TextInputType.number,
                                              cursorColor:
                                                  FlutterFlowTheme.of(context)
                                                      .primaryText,
                                              enableInteractiveSelection: true,
                                              validator: _model
                                                  .cantidadTextControllerValidator
                                                  .asValidator(context),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.max,
                        children: [
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsetsDirectional.fromSTEB(
                                  24.0, 15.0, 15.0, 15.0),
                              child: FFButtonWidget(
                                showLoadingIndicator: FFAppState().TipoDoc != 4,
                                onPressed: () async {
                                  if (FFAppState().TipoDoc == 4) {
                                    await _capturarConteo();
                                    return;
                                  }
                                  if (_model.isLoading || _salidaRefreshing || _pendienteRefreshing) return;
                                  final requestAlmacen = _requestAlmacen;
                                  if (requestAlmacen.isEmpty) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                            'Selecciona un almacen antes de capturar.'),
                                      ),
                                    );
                                    return;
                                  }
                                  _model.loadingMessage =
                                      'Guardando artículo...';
                                  _model.codigoEscaneado = null;
                                  _model.isLoading = true;
                                  safeSetState(() {});

                                  try {
                                    _model.resultadoGuardarArticulo =
                                        await WSInventariosGroup
                                            .guardarArticuloCall
                                            .call(
                                      codigoArticulo: getJsonField(
                                        (_model.codigobarras?.jsonBody ??
                                            _model.codigobar?.jsonBody ??
                                            ''),
                                        r'''$.valores.itemCode''',
                                      ).toString(),
                                      nombre: getJsonField(
                                        (_model.codigobarras?.jsonBody ??
                                            _model.codigobar?.jsonBody ??
                                            ''),
                                        r'''$.valores.itemName''',
                                      ).toString(),
                                      docCode: widget.docInterno,
                                      codigoBarras: _model
                                          .codigoBarrasTextController.text,
                                      cantidad: int.tryParse(
                                          _model.cantidadTextController.text),
                                      lote: FFAppState().TipoDoc == 2
                                          ? _model.loteTextController.text
                                          : '',
                                      almacenO: FFAppState().TipoDoc == 2
                                          ? (_salidaAlmacen.isNotEmpty ? _salidaAlmacen : requestAlmacen)
                                          : '',
                                      almacenD: FFAppState().TipoDoc == 2
                                          ? ''
                                          : requestAlmacen,
                                      usuario: FFAppState().idUsuario,
                                      tipoDocumento:
                                          FFAppState().TipoDoc.toString(),
                                      precio: widget.precio,
                                      fecha: getCurrentTimestamp.toString(),
                                      unidad: FFAppState().unidad,
                                      ubicacionO: FFAppState().TipoDoc == 2
                                          ? _model.ubicacionTextController.text
                                          : '',
                                      ubicacionD: FFAppState().TipoDoc == 2
                                          ? ''
                                          : FFAppState().TipoDoc == 1
                                              ? await _entradaLocation!
                                              : _model.ubicacionTextController.text,
                                    );
                                  } finally {
                                    _model.isLoading = false;
                                    safeSetState(() {});
                                  }

                                  if (!mounted) return;
                                  if (captureSaveSucceeded(
                                      _model.resultadoGuardarArticulo)) {
                                    await _actualizarPendiente();
                                    if (!mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Artículo capturado',
                                          style: TextStyle(
                                            color: FlutterFlowTheme.of(context)
                                                .info,
                                          ),
                                        ),
                                        duration:
                                            const Duration(milliseconds: 2000),
                                        backgroundColor:
                                            FlutterFlowTheme.of(context)
                                                .success,
                                      ),
                                    );
                                    if (FFAppState().TipoDoc == 2) {
                                      _model.cantidadTextController?.clear();
                                      await _refreshSalida();
                                      return;
                                    }
                                    safeSetState(() {
                                      _model.textController2?.text =
                                          requestAlmacen;
                                    });
                                    safeSetState(() {
                                      _model.codigoBarrasTextController?.text =
                                          '';
                                    });
                                    safeSetState(() {
                                      _model.cantidadTextController?.text = '';
                                    });
                                    safeSetState(() {
                                      _model.loteTextController?.text = '';
                                      _model.textField1TextController?.clear();
                                      _model.nombre = '';
 _additionalDescriptionArticle = null;
                                      _model.articulo = '';
                                      _model.cantidad = '';
                                      _model.codigobarras = null;
                                      _model.codigobar = null;
                                    });
                                    if (FFAppState().TipoDoc == 1) {
                                      _model.codigoBarrasFocusNode?.requestFocus();
                                    }
                                  } else {
                                    await showCaptureSaveError(context,
                                        _model.resultadoGuardarArticulo);
                                  }

                                  safeSetState(() {});
                                },
                                text: 'Capturar',
                                options: FFButtonOptions(
                                  height: 40.0,
                                  padding: const EdgeInsetsDirectional.fromSTEB(
                                      16.0, 0.0, 16.0, 0.0),
                                  iconPadding:
                                      const EdgeInsetsDirectional.fromSTEB(
                                          0.0, 0.0, 0.0, 0.0),
                                  color: FlutterFlowTheme.of(context).accent1,
                                  textStyle: FlutterFlowTheme.of(context)
                                      .titleSmall
                                      .override(
                                        font: GoogleFonts.inter(
                                          fontWeight: FontWeight.bold,
                                          fontStyle:
                                              FlutterFlowTheme.of(context)
                                                  .titleSmall
                                                  .fontStyle,
                                        ),
                                        color: FlutterFlowTheme.of(context)
                                            .primaryText,
                                        letterSpacing: 0.0,
                                        fontWeight: FontWeight.bold,
                                        fontStyle: FlutterFlowTheme.of(context)
                                            .titleSmall
                                            .fontStyle,
                                      ),
                                  elevation: 0.0,
                                  borderSide: BorderSide(
                                    color: FlutterFlowTheme.of(context)
                                        .secondaryText,
                                  ),
                                  borderRadius: BorderRadius.circular(8.0),
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsetsDirectional.fromSTEB(
                                  15.0, 15.0, 25.0, 15.0),
                              child: FFButtonWidget(
                                onPressed: () async {
                                  _model.codigobarras = null;
                                  _model.codigobar = null;
                                  _model.nombre = '';
 _additionalDescriptionArticle = null;
                                  _model.almacen = '';
                                  safeSetState(() {
                                    if (FFAppState().TipoDoc != 1) _model.ubicacionTextController?.text = '';
                                    _model.textController2?.text = '';
                                  });
                                  safeSetState(() {
                                    _model.codigoBarrasTextController?.text =
                                        '';
                                  });
                                  safeSetState(() {
                                    _model.textField1TextController?.text = '';
                                  });
                                  safeSetState(() {
                                    _model.cantidadTextController?.text = '';
                                  });
                                  safeSetState(() {
                                    _model.loteTextController?.text = '';
                                  });
                                },
                                text: 'Limpiar Pantalla',
                                options: FFButtonOptions(
                                  height: 40.0,
                                  padding: const EdgeInsetsDirectional.fromSTEB(
                                      16.0, 0.0, 16.0, 0.0),
                                  iconPadding:
                                      const EdgeInsetsDirectional.fromSTEB(
                                          0.0, 0.0, 0.0, 0.0),
                                  color: FlutterFlowTheme.of(context).alternate,
                                  textStyle: FlutterFlowTheme.of(context)
                                      .titleSmall
                                      .override(
                                        font: GoogleFonts.inter(
                                          fontWeight: FontWeight.bold,
                                          fontStyle:
                                              FlutterFlowTheme.of(context)
                                                  .titleSmall
                                                  .fontStyle,
                                        ),
                                        color: FlutterFlowTheme.of(context)
                                            .primaryText,
                                        letterSpacing: 0.0,
                                        fontWeight: FontWeight.bold,
                                        fontStyle: FlutterFlowTheme.of(context)
                                            .titleSmall
                                            .fontStyle,
                                      ),
                                  elevation: 0.0,
                                  borderSide: BorderSide(
                                    color: FlutterFlowTheme.of(context)
                                        .secondaryText,
                                  ),
                                  borderRadius: BorderRadius.circular(8.0),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              if (_model.isLoading)
                Positioned(
                  top: 8,
                  left: 16,
                  right: 16,
                  child: IgnorePointer(
                    child: Material(
                      elevation: 2,
                      borderRadius: BorderRadius.circular(8),
                      color: FlutterFlowTheme.of(context).secondaryBackground,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: FlutterFlowTheme.of(context).primary,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _model.loadingMessage ?? 'Procesando código...',
                                style: FlutterFlowTheme.of(context).bodyMedium,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
