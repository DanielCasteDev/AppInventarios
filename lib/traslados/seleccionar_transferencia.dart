import 'package:flutter/material.dart';
import '/flutter_flow/flutter_flow_theme.dart';

class SeleccionarTransferencia extends StatelessWidget {
  const SeleccionarTransferencia({super.key, required this.onSelected});

  final ValueChanged<bool> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: theme.primary.withValues(alpha: .08),
              borderRadius: BorderRadius.circular(30),
            ),
            child: Text('MOVIMIENTOS ENTRE ALMACENES',
                style: theme.labelSmall.copyWith(
                    color: theme.primary,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1)),
          ),
          const SizedBox(height: 18),
          Text('¿Cómo quieres iniciar?',
              style: theme.headlineMedium.copyWith(
                  fontWeight: FontWeight.w700, letterSpacing: -.7)),
          const SizedBox(height: 10),
          Text('Elige el tipo de transferencia que necesitas realizar.',
              style: theme.bodyMedium.copyWith(
                  color: theme.secondaryText, height: 1.5)),
          const SizedBox(height: 28),
          LayoutBuilder(builder: (context, constraints) {
            final cards = [
              _option(context,
                  direct: true,
                  icon: Icons.swap_horiz_rounded,
                  eyebrow: 'NUEVO MOVIMIENTO',
                  title: 'Transferencia directa',
                  description:
                      'Define el almacén de origen y destino para crear una transferencia sin solicitud previa.',
                  action: 'Crear transferencia',
                  color: Theme.of(context).brightness == Brightness.dark
                      ? const Color(0xFF5ED4C1)
                      : const Color(0xFF087F72)),
              _option(context,
                  direct: false,
                  icon: Icons.assignment_outlined,
                  eyebrow: 'CON SOLICITUD EXISTENTE',
                  title: 'Desde solicitud',
                  description:
                      'Selecciona una solicitud pendiente y continúa con la captura de sus artículos.',
                  action: 'Elegir solicitud',
                  color: theme.primary),
            ];
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                cards[0],
                const SizedBox(height: 16),
                cards[1],
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _option(BuildContext context,
      {required bool direct,
      required IconData icon,
      required String eyebrow,
      required String title,
      required String description,
      required String action,
      required Color color}) {
    final theme = FlutterFlowTheme.of(context);
    return Semantics(
      button: true,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: .04),
                blurRadius: 24,
                offset: const Offset(0, 8)),
          ],
        ),
        child: Material(
          color: theme.secondaryBackground,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
              side: BorderSide(color: color.withValues(alpha: .22))),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => onSelected(direct),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                        color: color.withValues(alpha: .09),
                        borderRadius: BorderRadius.circular(16)),
                    child: Icon(icon, size: 30, color: color),
                  ),
                  const SizedBox(height: 22),
                  Text(eyebrow,
                      style: theme.labelSmall.copyWith(
                          color: color,
                          fontWeight: FontWeight.w700,
                          letterSpacing: .7)),
                  const SizedBox(height: 8),
                  Text(title,
                      style: theme.titleLarge.copyWith(
                          fontSize: 22, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  Text(description,
                      style: theme.bodyMedium.copyWith(
                          color: theme.secondaryText, height: 1.5)),
                  const SizedBox(height: 24),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                        color: color.withValues(alpha: .09),
                        borderRadius: BorderRadius.circular(12)),
                    child: Row(children: [
                      Expanded(
                          child: Text(action,
                              style: theme.bodyMedium.copyWith(
                                  color: color,
                                  fontWeight: FontWeight.w700))),
                      const SizedBox(width: 8),
                      Icon(Icons.arrow_forward_rounded, size: 20, color: color),
                    ]),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
