import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/prediction_model.dart';

class PdfService {
  Future<Uint8List> generatePredictionReport(PredictionModel prediction) async {
    final pdf = pw.Document();

    final primaryColor = PdfColor.fromHex('#0099FF');
    final secondaryColor = PdfColor.fromHex('#0A0E27');

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
            // Title & Header
            pw.Container(
              padding: const pw.EdgeInsets.only(bottom: 15),
              decoration: pw.BoxDecoration(
                border: pw.Border(
                  bottom: pw.BorderSide(color: primaryColor, width: 2),
                ),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'DrugSense AI Report',
                        style: pw.TextStyle(
                          fontSize: 24,
                          fontWeight: pw.FontWeight.bold,
                          color: primaryColor,
                        ),
                      ),
                      pw.Text(
                        'Drug-Target Interaction Analysis',
                        style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey),
                      ),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        'Date: ${prediction.predictionDate.toString().substring(0, 16)}',
                        style: const pw.TextStyle(fontSize: 10),
                      ),
                      pw.Text(
                        'ID: ${prediction.id}',
                        style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 20),

            // Summary Section
            pw.Text(
              'Prediction Summary',
              style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, color: secondaryColor),
            ),
            pw.SizedBox(height: 8),
            pw.Container(
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                color: PdfColors.grey100,
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text('Target Protein: ${prediction.protein.name} (${prediction.protein.uniprotId})'),
                      pw.Text(
                        prediction.isActive ? 'ACTIVE INTERACTION' : 'INACTIVE INTERACTION',
                        style: pw.TextStyle(
                          fontWeight: pw.FontWeight.bold,
                          color: prediction.isActive ? PdfColors.green : PdfColors.red,
                        ),
                      ),
                    ],
                  ),
                  pw.SizedBox(height: 6),
                  pw.Text('Drug Compound: ${prediction.drug.name}'),
                  pw.SizedBox(height: 6),
                  pw.Text('AI Prediction Model: ${prediction.modelName}'),
                ],
              ),
            ),
            pw.SizedBox(height: 20),

            // Binding Metrics Table
            pw.Text(
              'Binding Affinity Parameters',
              style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, color: secondaryColor),
            ),
            pw.SizedBox(height: 8),
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
              children: [
                pw.TableRow(
                  decoration: pw.BoxDecoration(color: PdfColors.grey200),
                  children: [
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(6),
                      child: pw.Text('Parameter', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(6),
                      child: pw.Text('Value', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(6),
                      child: pw.Text('Interpretation', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                    ),
                  ],
                ),
                pw.TableRow(
                  children: [
                    pw.Padding(padding: const pw.EdgeInsets.all(6), child: pw.Text('Dissociation Constant (Kd)')),
                    pw.Padding(padding: const pw.EdgeInsets.all(6), child: pw.Text('${prediction.affinityKd.toStringAsFixed(3)} nM')),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(6),
                      child: pw.Text(prediction.affinityKd < 10.0 ? 'Strong binding' : 'Weak binding'),
                    ),
                  ],
                ),
                pw.TableRow(
                  children: [
                    pw.Padding(padding: const pw.EdgeInsets.all(6), child: pw.Text('Inhibition Constant (Ki)')),
                    pw.Padding(padding: const pw.EdgeInsets.all(6), child: pw.Text('${prediction.affinityKi.toStringAsFixed(3)} nM')),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(6),
                      child: pw.Text(prediction.affinityKi < 10.0 ? 'Strong inhibition' : 'Weak inhibition'),
                    ),
                  ],
                ),
                pw.TableRow(
                  children: [
                    pw.Padding(padding: const pw.EdgeInsets.all(6), child: pw.Text('IC50')),
                    pw.Padding(padding: const pw.EdgeInsets.all(6), child: pw.Text('${prediction.affinityIC50.toStringAsFixed(3)} nM')),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(6),
                      child: pw.Text(prediction.affinityIC50 < 20.0 ? 'Highly active compound' : 'Low activity compound'),
                    ),
                  ],
                ),
                pw.TableRow(
                  children: [
                    pw.Padding(padding: const pw.EdgeInsets.all(6), child: pw.Text('Prediction Confidence')),
                    pw.Padding(padding: const pw.EdgeInsets.all(6), child: pw.Text('${(prediction.bindingConfidence * 100).toStringAsFixed(1)}%')),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(6),
                      child: pw.Text(prediction.bindingConfidence > 0.85 ? 'High confidence prediction' : 'Moderate confidence prediction'),
                    ),
                  ],
                ),
              ],
            ),
            pw.SizedBox(height: 20),

            // Compound Properties
            pw.Text(
              'Chemical Descriptors',
              style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, color: secondaryColor),
            ),
            pw.SizedBox(height: 8),
            pw.Row(
              children: [
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('Formula: ${prediction.drug.formula}'),
                      pw.Text('Molecular Weight: ${prediction.drug.molecularWeight.toStringAsFixed(2)} g/mol'),
                      pw.Text('cLogP: ${prediction.drug.clogP.toStringAsFixed(2)}'),
                    ],
                  ),
                ),
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('H-Bond Donors: ${prediction.drug.hBondDonors}'),
                      pw.Text('H-Bond Acceptors: ${prediction.drug.hBondAcceptors}'),
                      pw.Text('SMILES: ${prediction.drug.smiles.length > 30 ? "${prediction.drug.smiles.substring(0, 27)}..." : prediction.drug.smiles}'),
                    ],
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 20),

            // Protein Target Properties
            pw.Text(
              'Target Sequence Properties',
              style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, color: secondaryColor),
            ),
            pw.SizedBox(height: 8),
            pw.Text('Gene: ${prediction.protein.geneName}  |  UniProt ID: ${prediction.protein.uniprotId}  |  Organism: ${prediction.protein.organism}'),
            pw.SizedBox(height: 5),
            pw.Text('Molecular Weight: ${prediction.protein.molecularWeight.toStringAsFixed(1)} kDa'),
            pw.SizedBox(height: 10),

            // Analysis details
            pw.Text(
              'Docking & Binding Residues',
              style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: secondaryColor),
            ),
            pw.SizedBox(height: 5),
            pw.Text('Key Active Residues: ${prediction.bindingSites.isEmpty ? "None" : prediction.bindingSites.join(", ")}'),
            pw.SizedBox(height: 10),
            pw.Text(
              'Analysis Notes:',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            ),
            pw.Text(prediction.notes, style: pw.TextStyle(fontStyle: pw.FontStyle.italic)),
            
            // Footer spacer
            pw.Spacer(),
            pw.Divider(color: PdfColors.grey300),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('DrugSense AI Suite - Confidential Research Report', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey500)),
                pw.Text('Page 1 of 1', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey500)),
              ],
            ),
          ];
        },
      ),
    );

    return pdf.save();
  }

  Future<void> saveAndShareReport(PredictionModel prediction) async {
    final pdfBytes = await generatePredictionReport(prediction);
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdfBytes,
      name: 'DrugSenseAI_${prediction.drug.name}_${prediction.protein.name}_Report.pdf',
    );
  }
}
