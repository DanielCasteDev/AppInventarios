import 'package:flutter/material.dart';
import '/app_state.dart';
import '/flutter_flow/flutter_flow_theme.dart';

class DocumentPartnerHeader extends StatelessWidget {
  const DocumentPartnerHeader({super.key, required this.docInterno});
  final String? docInterno;

  @override
  Widget build(BuildContext context) {
    final socio = FFAppState().socioDocumento(docInterno);
    if (socio.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Align(
        alignment: Alignment.center,
        child: Tooltip(message: socio, child: Text(socio,
          textAlign: TextAlign.center,
          style: TextStyle(color: FlutterFlowTheme.of(context).primaryText,
            fontSize: 14, fontWeight: FontWeight.bold))),
      ),
    );
  }
}
