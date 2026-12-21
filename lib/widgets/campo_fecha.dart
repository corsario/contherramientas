import 'package:flutter/material.dart';

import '../core/formato.dart';
import '../core/theme.dart';

/// Campo de fecha opcional con selector nativo y botón para limpiar.
class CampoFecha extends StatelessWidget {
  const CampoFecha({
    super.key,
    required this.etiqueta,
    required this.valor,
    required this.onCambiar,
    this.primera,
    this.ultima,
    this.errorTexto,
    this.textoAyuda,
  });

  final String etiqueta;
  final DateTime? valor;
  final ValueChanged<DateTime?> onCambiar;
  final DateTime? primera;
  final DateTime? ultima;
  final String? errorTexto;
  final String? textoAyuda;

  Future<void> _elegir(BuildContext context) async {
    final inicio = primera ?? DateTime(2000);
    final fin = ultima ?? DateTime(2100);
    var inicial = valor ?? DateTime.now();
    if (inicial.isBefore(inicio)) inicial = inicio;
    if (inicial.isAfter(fin)) inicial = fin;
    final elegida = await showDatePicker(
      context: context,
      initialDate: inicial,
      firstDate: inicio,
      lastDate: fin,
      helpText: etiqueta,
    );
    if (elegida != null) {
      onCambiar(DateTime(elegida.year, elegida.month, elegida.day));
    }
  }

  @override
  Widget build(BuildContext context) {
    final decoracion = campoDecoracion(
      etiqueta: etiqueta,
      icono: Icons.calendar_today_outlined,
      textoAyuda: textoAyuda,
      sufijo: valor == null
          ? null
          : IconButton(
              tooltip: 'Quitar fecha',
              onPressed: () => onCambiar(null),
              icon: const Icon(Icons.close_rounded, size: 20),
            ),
    ).copyWith(errorText: errorTexto);

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => _elegir(context),
      child: InputDecorator(
        decoration: decoracion,
        child: Text(
          valor == null ? 'Sin fecha' : formatearFecha(valor),
          style: TextStyle(
            fontSize: 16,
            color: valor == null ? AppColors.muted : AppColors.ink,
          ),
        ),
      ),
    );
  }
}
