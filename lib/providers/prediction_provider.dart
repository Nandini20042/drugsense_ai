import 'package:flutter/material.dart';
import '../models/drug_model.dart';
import '../models/protein_model.dart';
import '../models/prediction_model.dart';
import '../services/api_service.dart';
import '../services/db_service.dart';
import '../services/pdf_service.dart';

class PredictionProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();
  final DbService _dbService = DbService();
  final PdfService _pdfService = PdfService();

  List<PredictionModel> _predictions = [];
  bool _isLoading = false;
  bool _isPredicting = false;
  String _predictionStatus = '';
  String? _errorMessage;

  List<PredictionModel> get predictions => _predictions;
  bool get isLoading => _isLoading;
  bool get isPredicting => _isPredicting;
  String get predictionStatus => _predictionStatus;
  String? get errorMessage => _errorMessage;

  PredictionProvider() {
    loadPredictions();
  }

  Future<void> loadPredictions() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _predictions = _dbService.getPredictions();
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<PredictionModel?> runDtiPrediction({
    required DrugModel drug,
    required ProteinModel protein,
    required String modelName,
    String? customUrl,
    bool forceMock = true,
  }) async {
    _isPredicting = true;
    _errorMessage = null;
    
    // Step-by-step progress simulation
    final statuses = [
      'Validating SMILES & FASTA sequence syntax...',
      'Constructing molecular graph tensors...',
      'Folding target protein representation...',
      'Aligning drug-target cross-attention layers...',
      'Evaluating spatial binding pockets...',
      'Finalizing chemical binding vectors...',
    ];

    int step = 0;
    _predictionStatus = statuses[step++];
    notifyListeners();

    // Create a timer to change prediction status during the API call
    final timer = Stream.periodic(const Duration(milliseconds: 400), (x) => x).listen((ticks) {
      if (step < statuses.length) {
        _predictionStatus = statuses[step++];
        notifyListeners();
      }
    });

    try {
      final prediction = await _apiService.predictDTI(
        drug: drug,
        protein: protein,
        modelName: modelName,
        customUrl: customUrl,
        forceMock: forceMock,
      );

      timer.cancel();
      
      _predictionStatus = 'Saving prediction details...';
      notifyListeners();

      await _dbService.savePrediction(prediction);
      
      // Reload history list
      _predictions = _dbService.getPredictions();
      
      return prediction;
    } catch (e) {
      timer.cancel();
      _errorMessage = e.toString();
      return null;
    } finally {
      _isPredicting = false;
      _predictionStatus = '';
      notifyListeners();
    }
  }

  Future<void> deletePrediction(String id) async {
    try {
      await _dbService.deletePrediction(id);
      _predictions.removeWhere((p) => p.id == id);
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> clearAllPredictions() async {
    try {
      await _dbService.clearAllPredictions();
      _predictions.clear();
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> exportPdfReport(PredictionModel prediction) async {
    try {
      await _pdfService.saveAndShareReport(prediction);
    } catch (e) {
      _errorMessage = 'Failed to export PDF: $e';
      notifyListeners();
    }
  }
}
