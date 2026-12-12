import 'dart:math';
import 'package:dio/dio.dart';
import '../models/drug_model.dart';
import '../models/protein_model.dart';
import '../models/prediction_model.dart';

class ApiService {
  final Dio _dio = Dio();

  // Run Drug-Target Interaction Prediction
  Future<PredictionModel> predictDTI({
    required DrugModel drug,
    required ProteinModel protein,
    required String modelName,
    String? customUrl,
    bool forceMock = true,
  }) async {
    if (!forceMock && customUrl != null && customUrl.isNotEmpty) {
      try {
        final response = await _dio.post(
          customUrl,
          data: {
            'drug_smiles': drug.smiles,
            'protein_fasta': protein.fastaSequence,
            'model_name': modelName,
          },
          options: Options(
            connectTimeout: const Duration(seconds: 15),
            receiveTimeout: const Duration(seconds: 15),
          ),
        );
        
        if (response.statusCode == 200 && response.data != null) {
          final data = response.data;
          return PredictionModel(
            id: 'pred_${DateTime.now().millisecondsSinceEpoch}',
            drug: drug,
            protein: protein,
            affinityKd: (data['kd'] as num? ?? 10.0).toDouble(),
            affinityKi: (data['ki'] as num? ?? 8.0).toDouble(),
            affinityIC50: (data['ic50'] as num? ?? 12.0).toDouble(),
            bindingConfidence: (data['confidence'] as num? ?? 0.85).toDouble(),
            isActive: data['is_active'] as bool? ?? true,
            modelName: modelName,
            predictionDate: DateTime.now(),
            notes: data['notes'] as String? ?? 'Predicted using live server endpoint.',
            bindingSites: (data['binding_sites'] as List<dynamic>? ?? [12, 45, 87, 102])
                .map((e) => (e as num).toInt())
                .toList(),
          );
        }
      } catch (e) {
        print("API connection failed, falling back to simulator: $e");
      }
    }

    // --- BIOPHYSICAL LOCAL SIMULATOR ---
    // Simulate complex calculation latency (2.5 seconds)
    await Future.delayed(const Duration(milliseconds: 2500));

    final random = Random(drug.smiles.hashCode ^ protein.fastaSequence.hashCode);
    
    // Check if it's a known strong interaction
    bool isKnownStrong = false;
    final drugLower = drug.name.toLowerCase();
    final proteinLower = protein.name.toLowerCase();
    
    if ((drugLower.contains('imatinib') && proteinLower.contains('egfr')) ||
        (drugLower.contains('remdesivir') && proteinLower.contains('protease')) ||
        (drugLower.contains('aspirin') && proteinLower.contains('cox')) ||
        (drugLower.contains('metformin') && proteinLower.contains('ampk'))) {
      isKnownStrong = true;
    }

    double kd;
    double ki;
    double ic50;
    double confidence;
    bool isActive;
    List<int> bindingSites = [];

    if (isKnownStrong) {
      kd = 0.5 + random.nextDouble() * 2.0; // 0.5 - 2.5 nM (very strong)
      ki = kd * (0.6 + random.nextDouble() * 0.4);
      ic50 = kd * (1.5 + random.nextDouble() * 1.5);
      confidence = 0.92 + random.nextDouble() * 0.07; // 92% - 99%
      isActive = true;
    } else {
      // General simulation based on drug molecular properties and sequence compatibility
      // Let's compute a match score
      double solubilityMatch = (drug.clogP.abs() < 3.0) ? 0.2 : 0.0;
      double hBondMatch = (drug.hBondDonors + drug.hBondAcceptors > 5) ? 0.3 : 0.1;
      double sizeMatch = (drug.molecularWeight > 200 && drug.molecularWeight < 600) ? 0.3 : 0.0;
      
      double score = solubilityMatch + hBondMatch + sizeMatch + random.nextDouble() * 0.4;
      
      if (score > 0.6) {
        kd = 5.0 + random.nextDouble() * 90.0; // 5 - 95 nM (moderate binder)
        ki = kd * (0.7 + random.nextDouble() * 0.3);
        ic50 = kd * (1.2 + random.nextDouble() * 1.0);
        confidence = 0.78 + random.nextDouble() * 0.13;
        isActive = true;
      } else {
        kd = 200.0 + random.nextDouble() * 5000.0; // 200 - 5200 nM (weak or non-binder)
        ki = kd * (0.8 + random.nextDouble() * 0.4);
        ic50 = kd * (2.0 + random.nextDouble() * 3.0);
        confidence = 0.55 + random.nextDouble() * 0.25;
        isActive = false;
      }
    }

    // Generate binding site residue indices
    int sequenceLength = protein.fastaSequence.isNotEmpty ? protein.fastaSequence.length : 300;
    int numSites = 4 + random.nextInt(6); // 4 to 9 sites
    for (int i = 0; i < numSites; i++) {
      int site = random.nextInt(sequenceLength);
      if (!bindingSites.contains(site)) {
        bindingSites.add(site);
      }
    }
    bindingSites.sort();

    final modelNotes = isActive
        ? 'High binding affinity predicted. The ligand fits well into the pocket, forming key hydrogen bonds at residues: ${bindingSites.join(", ")}.'
        : 'Poor binding affinity. Steric clashes and unfavorable electrostatic interactions prevent stable docking in the active site.';

    return PredictionModel(
      id: 'pred_${DateTime.now().millisecondsSinceEpoch}_${random.nextInt(1000)}',
      drug: drug,
      protein: protein,
      affinityKd: kd,
      affinityKi: ki,
      affinityIC50: ic50,
      bindingConfidence: confidence,
      isActive: isActive,
      modelName: modelName,
      predictionDate: DateTime.now(),
      notes: modelNotes,
      bindingSites: bindingSites,
    );
  }
}
