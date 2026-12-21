import 'package:flutter/material.dart';

import '../core/formato.dart';
import '../core/theme.dart';
import '../data/models/enums.dart';
import '../data/models/modelos.dart';

IconData _iconoTipo(TipoMovimiento tipo) {
  switch (tipo) {
    case TipoMovimiento.ingreso:
      return Icons.add_circle_outline_rounded;
    case TipoMovimiento.salida:
      return Icons.logout_rounded;
    case TipoMovimiento.devolucion:
      return Icons.assignment_return_rounded;
    case TipoMovimiento.trasladoSolicitado:
    case TipoMovimiento.trasladoEnviado:
    case TipoMovimiento.trasladoRecibido:
    case TipoMovimiento.trasladoCancelado:
      return Icons.local_shipping_rounded;
    case TipoMovimiento.ajuste:
      return Icons.tune_rounded;
  }
}

Color _colorTipo(TipoMovimiento tipo) {
  switch (tipo) {
    case TipoMovimiento.ingreso:
      return AppColors.success;
    case TipoMovimiento.salida:
      return const Color(0xFF2F6F9F);
    case TipoMovimiento.devolucion:
      return const Color(0xFF7A4E9C);
    case TipoMovimiento.trasladoSolicitado:
    case TipoMovimiento.trasladoEnviado:
    case TipoMovimiento.trasladoRecibido:
    case TipoMovimiento.trasladoCancelado:
      return const Color(0xFF3C7F8C);
    case TipoMovimiento.ajuste:
      return AppColors.orangeDark;
  }
}

/// Entrada del historial de movimientos.
class MovimientoTile extends StatelessWidget {
  const MovimientoTile({
    super.key,
    required this.movimiento,
    this.mostrarHerramienta = false,
  });

  final Movimiento movimiento;
  final bool mostrarHerramienta;

  @override
  Widget build(BuildContext context) {
    final color = _colorTipo(movimiento.tipo);
    final observaciones = movimiento.observaciones?.trim() ?? '';
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withAlpha(26),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(_iconoTipo(movimiento.tipo), color: color, size: 21),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        movimiento.tipo.etiqueta,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      formatearFechaHora(movimiento.fecha),
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
                if (mostrarHerramienta) ...<Widget>[
                  const SizedBox(height: 3),
                  Text(
                    '${movimiento.herramientaCodigo} · ${movimiento.herramientaNombre}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.navy,
                    ),
                  ),
                ],
                const SizedBox(height: 5),
                Text(
                  '${movimiento.origenNombre} → ${movimiento.destinoNombre}',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.ink,
                    height: 1.35,
                  ),
                ),
                if (movimiento.cantidad > 1)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      'Cantidad: ${movimiento.cantidad}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                if (movimiento.trabajadorNombre != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      'Responsable: ${movimiento.trabajadorNombre}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                if (observaciones.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Text(
                      observaciones,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.muted,
                        height: 1.35,
                      ),
                    ),
                  ),
                const SizedBox(height: 6),
                Text(
                  'Registró: ${movimiento.usuarioNombre} '
                  '(${movimiento.usuarioRol.etiqueta})',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
