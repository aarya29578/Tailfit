import 'dart:io';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import '../models/measurement_model.dart';
import '../models/user_model.dart';

class PdfService {
  Future<File> generateMeasurementPDF({
    required MeasurementModel measurement,
    required UserModel user,
  }) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
            // Header
            pw.Container(
              padding: const pw.EdgeInsets.only(bottom: 20),
              decoration: const pw.BoxDecoration(
                border: pw.Border(
                  bottom: pw.BorderSide(color: PdfColors.blue, width: 2),
                ),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'TailrFit',
                        style: pw.TextStyle(
                          fontSize: 28,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.blue,
                        ),
                      ),
                      pw.SizedBox(height: 5),
                      pw.Text(
                        'Body Measurement Report',
                        style: const pw.TextStyle(
                          fontSize: 14,
                          color: PdfColors.grey,
                        ),
                      ),
                    ],
                  ),
                  pw.Text(
                    'Date: ${measurement.createdAt.toString().split(' ')[0]}',
                    style: const pw.TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 30),

            // User Information
            pw.Container(
              padding: const pw.EdgeInsets.all(15),
              decoration: pw.BoxDecoration(
                color: PdfColors.grey100,
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Customer Information',
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 10),
                  _buildInfoRow('Name:', user.name ?? 'N/A'),
                  _buildInfoRow('Email:', user.email),
                  _buildInfoRow('Gender:', measurement.gender.toUpperCase()),
                  _buildInfoRow('Reference Object:',
                      _formatReferenceObject(measurement.referenceObject)),
                  _buildInfoRow(
                      'Measurement Source:',
                      measurement.source
                          .toString()
                          .split('.')
                          .last
                          .toUpperCase()),
                ],
              ),
            ),
            pw.SizedBox(height: 30),

            // AI Measurements
            pw.Text(
              'AI Measurements',
              style: pw.TextStyle(
                fontSize: 18,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 15),
            _buildMeasurementTable(measurement.measurements),
            pw.SizedBox(height: 30),

            // Manual Measurements (if available)
            if (measurement.manualMeasurements != null) ...[
              pw.Text(
                'Manual Measurements',
                style: pw.TextStyle(
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 15),
              _buildMeasurementTable(measurement.manualMeasurements!),
              pw.SizedBox(height: 30),

              // Comparison
              pw.Text(
                'Comparison Analysis',
                style: pw.TextStyle(
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 15),
              _buildComparisonTable(
                measurement.measurements,
                measurement.manualMeasurements!,
              ),
            ],

            pw.SizedBox(height: 40),

            // Footer
            pw.Container(
              padding: const pw.EdgeInsets.only(top: 20),
              decoration: const pw.BoxDecoration(
                border: pw.Border(
                  top: pw.BorderSide(color: PdfColors.grey300),
                ),
              ),
              child: pw.Column(
                children: [
                  pw.Text(
                    'This report is generated by TailrFit AI Body Measurement System',
                    style: const pw.TextStyle(
                      fontSize: 10,
                      color: PdfColors.grey,
                    ),
                  ),
                  pw.SizedBox(height: 5),
                  pw.Text(
                    'For best results, ensure proper lighting and reference object placement',
                    style: const pw.TextStyle(
                      fontSize: 9,
                      color: PdfColors.grey,
                    ),
                  ),
                ],
              ),
            ),
          ];
        },
      ),
    );

    // Save PDF to device
    final output = await getTemporaryDirectory();
    final file = File(
        '${output.path}/measurement_${DateTime.now().millisecondsSinceEpoch}.pdf');
    await file.writeAsBytes(await pdf.save());
    return file;
  }

  pw.Widget _buildInfoRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 3),
      child: pw.Row(
        children: [
          pw.SizedBox(
            width: 150,
            child: pw.Text(
              label,
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.Text(value),
        ],
      ),
    );
  }

  pw.Widget _buildMeasurementTable(Map<String, MeasurementValue> measurements) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey300),
      children: [
        // Header
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfColors.blue50),
          children: [
            _buildTableCell('Measurement', isHeader: true),
            _buildTableCell('Value', isHeader: true),
            _buildTableCell('Unit', isHeader: true),
            _buildTableCell('Confidence', isHeader: true),
          ],
        ),
        // Data rows
        ...measurements.entries.map((entry) {
          return pw.TableRow(
            children: [
              _buildTableCell(
                  MeasurementFields.fieldLabels[entry.key] ?? entry.key),
              _buildTableCell(entry.value.value.toStringAsFixed(1)),
              _buildTableCell(entry.value.unit),
              _buildTableCell(
                entry.value.confidence != null
                    ? '${(entry.value.confidence! * 100).toStringAsFixed(0)}%'
                    : 'N/A',
              ),
            ],
          );
        }).toList(),
      ],
    );
  }

  pw.Widget _buildComparisonTable(
    Map<String, MeasurementValue> aiMeasurements,
    Map<String, MeasurementValue> manualMeasurements,
  ) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey300),
      children: [
        // Header
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfColors.blue50),
          children: [
            _buildTableCell('Measurement', isHeader: true),
            _buildTableCell('AI Value', isHeader: true),
            _buildTableCell('Manual Value', isHeader: true),
            _buildTableCell('Difference', isHeader: true),
          ],
        ),
        // Data rows
        ...aiMeasurements.entries.map((aiEntry) {
          final manualValue = manualMeasurements[aiEntry.key];
          final difference = manualValue != null
              ? (aiEntry.value.value - manualValue.value).abs()
              : 0.0;

          return pw.TableRow(
            children: [
              _buildTableCell(
                  MeasurementFields.fieldLabels[aiEntry.key] ?? aiEntry.key),
              _buildTableCell(
                  '${aiEntry.value.value.toStringAsFixed(1)} ${aiEntry.value.unit}'),
              _buildTableCell(
                manualValue != null
                    ? '${manualValue.value.toStringAsFixed(1)} ${manualValue.unit}'
                    : 'N/A',
              ),
              _buildTableCell(
                '${difference.toStringAsFixed(1)} ${aiEntry.value.unit}',
                color: difference > 2.0 ? PdfColors.red : PdfColors.green,
              ),
            ],
          );
        }).toList(),
      ],
    );
  }

  pw.Widget _buildTableCell(String text,
      {bool isHeader = false, PdfColor? color}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontWeight: isHeader ? pw.FontWeight.bold : pw.FontWeight.normal,
          fontSize: isHeader ? 12 : 11,
          color: color,
        ),
      ),
    );
  }

  String _formatReferenceObject(String object) {
    switch (object) {
      case 'credit_card':
        return 'Credit Card';
      case 'a4_paper':
        return 'A4 Paper';
      case 'marker_card':
        return 'Marker Card';
      default:
        return object;
    }
  }
}
