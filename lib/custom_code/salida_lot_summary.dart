import 'quantity_display.dart';
import 'package:flutter/material.dart';
import '/flutter_flow/flutter_flow_theme.dart';

class SalidaLotSummary extends StatelessWidget {
  const SalidaLotSummary({super.key, required this.lot,
    required this.available, required this.warehouse,
    required this.loading, this.showLot = true});

  final String lot;
  final String available;
  final String warehouse;
  final bool loading;
  final bool showLot;

  @override
  Widget build(BuildContext context) {
    if (!loading && lot.isEmpty && available.isEmpty && warehouse.isEmpty) {
      return const SizedBox.shrink();
    }
    final colors = FlutterFlowTheme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 8, 6, 12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colors.primary.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: colors.primary.withValues(alpha: 0.12)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (loading)
              Text('Actualizando lote…',
                style: TextStyle(color: colors.secondaryText, fontSize: 13))
            else ...[
              if (lot.isEmpty || showLot) ...[
                Text(lot.isEmpty ? 'Sin lote disponible' : 'Lote: $lot',
                  style: TextStyle(color: colors.primaryText,
                    fontWeight: FontWeight.w600, fontSize: 14)),
                const SizedBox(height: 8),
              ],
              Wrap(spacing: 24, runSpacing: 8, children: [
                if (available.isNotEmpty)
                  Text('Disponible: ${quantityDisplay(available)}',
                    style: TextStyle(color: colors.primaryText, fontSize: 13)),
                if (warehouse.isNotEmpty)
                  Text('Almacén: $warehouse',
                    style: TextStyle(color: colors.secondaryText, fontSize: 13)),
              ]),
            ],
          ],
        ),
      ),
    );
  }
}
