import 'dart:io';

import 'package:excel/excel.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/formato.dart';
import '../../data/models/modelos.dart';
import '../../data/models/vistas.dart';

class ReportesService {
  ReportesService._();

  static String _selloTiempo() {
    final ahora = DateTime.now();
    return '${ahora.year}${_dos(ahora.month)}${_dos(ahora.day)}'
        '_${_dos(ahora.hour)}${_dos(ahora.minute)}${_dos(ahora.second)}';
  }

  static String _dos(int valor) => valor.toString().padLeft(2, '0');

  static Future<String> generarPdfHerramientas(
    List<HerramientaVista> herramientas,
  ) async {
    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => <pw.Widget>[
          pw.Text(
            'Reporte de herramientas',
            style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'Generado el ${formatearFechaHora(DateTime.now())}',
            style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
          ),
          pw.SizedBox(height: 12),
          pw.Table.fromTextArray(
            headers: <String>['Código', 'Nombre', 'Estado', 'Ubicación', 'Responsable'],
            data: <List<String>>[
              for (final vista in herramientas)
                <String>[
                  vista.herramienta.codigo,
                  vista.herramienta.nombre,
                  vista.herramienta.estado.etiqueta,
                  vista.ubicacionNombre,
                  vista.trabajadorNombre ?? '—',
                ],
            ],
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
            cellAlignment: pw.Alignment.centerLeft,
          ),
        ],
      ),
    );
    final dir = await getApplicationDocumentsDirectory();
    final archivo = File(p.join(dir.path, 'reporte_herramientas_${_selloTiempo()}.pdf'));
    await archivo.writeAsBytes(await doc.save());
    return archivo.path;
  }

  static Future<String> generarPdfTraslados(List<Traslado> traslados) async {
    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => <pw.Widget>[
          pw.Text(
            'Reporte de traslados',
            style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'Generado el ${formatearFechaHora(DateTime.now())}',
            style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
          ),
          pw.SizedBox(height: 12),
          pw.Table.fromTextArray(
            headers: <String>['Origen', 'Destino', 'Estado', 'Solicitado'],
            data: <List<String>>[
              for (final traslado in traslados)
                <String>[
                  traslado.origenNombre,
                  traslado.destinoNombre,
                  traslado.estado.etiqueta,
                  formatearFecha(traslado.fechaSolicitud),
                ],
            ],
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
            cellAlignment: pw.Alignment.centerLeft,
          ),
        ],
      ),
    );
    final dir = await getApplicationDocumentsDirectory();
    final archivo = File(p.join(dir.path, 'reporte_traslados_${_selloTiempo()}.pdf'));
    await archivo.writeAsBytes(await doc.save());
    return archivo.path;
  }

  static Future<String> generarExcelMovimientos(List<Movimiento> movimientos) async {
    final excel = Excel.createExcel();
    final hoja = excel['Movimientos'];
    hoja.appendRow(<CellValue?>[
      TextCellValue('Fecha'),
      TextCellValue('Herramienta'),
      TextCellValue('Tipo'),
      TextCellValue('Cantidad'),
      TextCellValue('Origen'),
      TextCellValue('Destino'),
      TextCellValue('Responsable'),
      TextCellValue('Registró'),
    ]);
    for (final movimiento in movimientos) {
      hoja.appendRow(<CellValue?>[
        TextCellValue(formatearFechaHora(movimiento.fecha)),
        TextCellValue('${movimiento.herramientaCodigo} · ${movimiento.herramientaNombre}'),
        TextCellValue(movimiento.tipo.etiqueta),
        IntCellValue(movimiento.cantidad),
        TextCellValue(movimiento.origenNombre),
        TextCellValue(movimiento.destinoNombre),
        TextCellValue(movimiento.trabajadorNombre ?? '—'),
        TextCellValue(movimiento.usuarioNombre),
      ]);
    }
    final dir = await getApplicationDocumentsDirectory();
    final archivo = File(p.join(dir.path, 'reporte_movimientos_${_selloTiempo()}.xlsx'));
    final bytes = excel.save();
    if (bytes == null) {
      throw StateError('No se pudo generar el archivo Excel.');
    }
    await archivo.writeAsBytes(bytes);
    return archivo.path;
  }
}
