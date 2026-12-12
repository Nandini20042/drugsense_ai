import 'package:hive_flutter/hive_flutter.dart';
import '../models/prediction_model.dart';
import '../models/drug_model.dart';
import '../models/protein_model.dart';
import '../core/constants/app_constants.dart';

class DbService {
  static Future<void> initDb() async {
    await Hive.initFlutter();
    
    // Open boxes for storing data as Maps
    await Hive.openBox(AppConstants.predictionsBox);
    await Hive.openBox(AppConstants.drugsBox);
    await Hive.openBox(AppConstants.proteinsBox);
  }

  // --- Predictions ---
  
  Future<void> savePrediction(PredictionModel prediction) async {
    final box = Hive.box(AppConstants.predictionsBox);
    await box.put(prediction.id, prediction.toMap());
  }

  List<PredictionModel> getPredictions() {
    final box = Hive.box(AppConstants.predictionsBox);
    final List<PredictionModel> list = [];
    
    for (var key in box.keys) {
      final value = box.get(key);
      if (value is Map) {
        try {
          list.add(PredictionModel.fromMap(value));
        } catch (e) {
          // Log or handle corrupt data gracefully
          print("Error reading prediction $key: $e");
        }
      }
    }
    
    // Sort by date descending
    list.sort((a, b) => b.predictionDate.compareTo(a.predictionDate));
    return list;
  }

  Future<void> deletePrediction(String id) async {
    final box = Hive.box(AppConstants.predictionsBox);
    await box.delete(id);
  }

  Future<void> clearAllPredictions() async {
    final box = Hive.box(AppConstants.predictionsBox);
    await box.clear();
  }

  // --- Custom Drugs ---

  Future<void> saveDrug(DrugModel drug) async {
    final box = Hive.box(AppConstants.drugsBox);
    await box.put(drug.id, drug.toMap());
  }

  List<DrugModel> getCustomDrugs() {
    final box = Hive.box(AppConstants.drugsBox);
    final List<DrugModel> list = [];
    
    for (var key in box.keys) {
      final value = box.get(key);
      if (value is Map) {
        list.add(DrugModel.fromMap(value));
      }
    }
    return list;
  }

  // --- Custom Proteins ---

  Future<void> saveProtein(ProteinModel protein) async {
    final box = Hive.box(AppConstants.proteinsBox);
    await box.put(protein.id, protein.toMap());
  }

  List<ProteinModel> getCustomProteins() {
    final box = Hive.box(AppConstants.proteinsBox);
    final List<ProteinModel> list = [];
    
    for (var key in box.keys) {
      final value = box.get(key);
      if (value is Map) {
        list.add(ProteinModel.fromMap(value));
      }
    }
    return list;
  }
}
