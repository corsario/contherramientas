import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../../data/models/enums.dart';
import '../../../data/models/vistas.dart';
import '../../../widgets/comunes.dart';

IconData _iconoCategoria(CategoriaHerramienta categoria) {
  switch (categoria) {
    case CategoriaHerramienta.manual:
      return Icons.handyman_outlined;
    case CategoriaHerramienta.electrica:
      return Icons.bolt_rounded;
    case CategoriaHerramienta.medicion:
      return Icons.straighten_rounded;
    case CategoriaHerramienta.andamios:
      return Icons.construction_rounded;
    case CategoriaHerramienta.maquinaria:
      return Icons.precision_manufacturing_outlined;
    case CategoriaHerramienta.otra:
      return Icons.category_outlined;
  }
}

/// Tarjeta de herramienta usada en listas, obras y trabajadores.
class HerramientaCard extends StatelessWidget {
  const HerramientaCard({
    super.key,
    required this.vista,
    required this.onTap,
    this.mostrarUbicacion = true,
  });

  final HerramientaVista vista;
  final VoidCallback onTap;
  final bool mostrarUbicacion;

  @override
  Widget build(BuildContext context) {
    final h = vista.herramienta;
    final trabajador = vista.trabajadorNombre;
    return TarjetaLista(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: AppColors.orange.withAlpha(28),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              _iconoCategoria(h.categoria),
              color: AppColors.orangeDark,
              size: 24,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  h.codigo,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.muted,
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  h.nombre,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: <Widget>[
                    Insignia(
                      h.estado.etiqueta,
                      color: colorEstadoHerramienta(h.estado),
                    ),
                    Insignia(h.categoria.etiqueta, color: AppColors.navy),
                    if (h.esPorCantidad)
                      Insignia(
                        'Lote: ${h.cantidad}',
                        color: AppColors.orangeDark,
                        icono: Icons.category_outlined,
                      ),
                    if (mostrarUbicacion)
                      Insignia(
                        vista.ubicacionNombre,
                        color: const Color(0xFF2F6F9F),
                        icono: Icons.place_outlined,
                      ),
                    if (trabajador != null)
                      Insignia(
                        trabajador,
                        color: AppColors.success,
                        icono: Icons.person_outline_rounded,
                      ),
                  ],
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.only(left: 4, top: 2),
            child: Icon(Icons.chevron_right_rounded, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}
