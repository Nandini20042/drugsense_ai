import 'drug_model.dart';
import 'protein_model.dart';

class PredictionModel {
  final String id;
  final DrugModel drug;
  final ProteinModel protein;
  final double affinityKd;
  final double affinityKi;
  final double affinityIC50;
  final double bindingConfidence;
  final bool isActive;
  final String modelName;
  final DateTime predictionDate;
  final String notes;
  final List<int> bindingSites;

  PredictionModel({
    required this.id,
    required this.drug,
    required this.protein,
    required this.affinityKd,
    required this.affinityKi,
    required this.affinityIC50,
    required this.bindingConfidence,
    required this.isActive,
    required this.modelName,
    required this.predictionDate,
    required this.notes,
    required this.bindingSites,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'drug': drug.toMap(),
      'protein': protein.toMap(),
      'affinityKd': affinityKd,
      'affinityKi': affinityKi,
      'affinityIC50': affinityIC50,
      'bindingConfidence': bindingConfidence,
      'isActive': isActive,
      'modelName': modelName,
      'predictionDate': predictionDate.toIso8601String(),
      'notes': notes,
      'bindingSites': bindingSites,
    };
  }

  factory PredictionModel.fromMap(Map<dynamic, dynamic> map) {
    return PredictionModel(
      id: map['id'] as String? ?? '',
      drug: DrugModel.fromMap(map['drug'] as Map<dynamic, dynamic>? ?? {}),
      protein: ProteinModel.fromMap(map['protein'] as Map<dynamic, dynamic>? ?? {}),
      affinityKd: (map['affinityKd'] as num? ?? 0.0).toDouble(),
      affinityKi: (map['affinityKi'] as num? ?? 0.0).toDouble(),
      affinityIC50: (map['affinityIC50'] as num? ?? 0.0).toDouble(),
      bindingConfidence: (map['bindingConfidence'] as num? ?? 0.0).toDouble(),
      isActive: map['isActive'] as bool? ?? false,
      modelName: map['modelName'] as String? ?? '',
      predictionDate: map['predictionDate'] != null 
          ? DateTime.parse(map['predictionDate'] as String) 
          : DateTime.now(),
      notes: map['notes'] as String? ?? '',
      bindingSites: (map['bindingSites'] as List<dynamic>? ?? []).map((e) => (e as num).toInt()).toList(),
    );
  }
}
