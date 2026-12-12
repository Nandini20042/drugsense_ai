import 'package:flutter/material.dart';
import '../models/chat_history_model.dart';
import '../models/medicine_history_model.dart';
import '../services/backend_api_service.dart';

class HistorySyncProvider with ChangeNotifier {
  final BackendApiService _apiService;

  HistorySyncProvider({BackendApiService? apiService})
      : _apiService = apiService ?? BackendApiService();

  List<ChatHistoryModel> _chatHistory = [];
  List<MedicineHistoryModel> _medicineHistory = [];
  bool _isLoadingChat = false;
  bool _isLoadingMedicine = false;
  String? _chatError;
  String? _medicineError;

  List<ChatHistoryModel> get chatHistory => _chatHistory;
  List<MedicineHistoryModel> get medicineHistory => _medicineHistory;
  bool get isLoadingChat => _isLoadingChat;
  bool get isLoadingMedicine => _isLoadingMedicine;
  String? get chatError => _chatError;
  String? get medicineError => _medicineError;

  void clearLocalState() {
    _chatHistory = [];
    _medicineHistory = [];
    _chatError = null;
    _medicineError = null;
    notifyListeners();
  }

  Future<void> loadAll() async {
    await Future.wait([
      loadChatHistory(),
      loadMedicineHistory(),
    ]);
  }

  // --- Chat History ---

  Future<void> loadChatHistory() async {
    final token = await _apiService.getToken();
    if (token == null) {
      _chatHistory = [];
      notifyListeners();
      return;
    }

    _isLoadingChat = true;
    _chatError = null;
    notifyListeners();

    try {
      _chatHistory = await _apiService.getChatHistory();
    } catch (e) {
      _chatError = e.toString();
    } finally {
      _isLoadingChat = false;
      notifyListeners();
    }
  }

  Future<ChatHistoryModel?> saveChat(String question, String answer) async {
    final token = await _apiService.getToken();
    if (token == null) return null;

    try {
      final saved = await _apiService.saveChatHistory(
        question: question,
        answer: answer,
      );
      _chatHistory.insert(0, saved);
      _chatError = null;
      notifyListeners();
      return saved;
    } catch (e) {
      _chatError = e.toString();
      notifyListeners();
      return null;
    }
  }

  Future<bool> deleteChat(int id) async {
    try {
      await _apiService.deleteChatHistory(id);
      _chatHistory.removeWhere((item) => item.id == id);
      _chatError = null;
      notifyListeners();
      return true;
    } catch (e) {
      _chatError = e.toString();
      notifyListeners();
      return false;
    }
  }

  // --- Medicine History ---

  Future<void> loadMedicineHistory() async {
    final token = await _apiService.getToken();
    if (token == null) {
      _medicineHistory = [];
      notifyListeners();
      return;
    }

    _isLoadingMedicine = true;
    _medicineError = null;
    notifyListeners();

    try {
      _medicineHistory = await _apiService.getMedicineHistory();
    } catch (e) {
      _medicineError = e.toString();
    } finally {
      _isLoadingMedicine = false;
      notifyListeners();
    }
  }

  Future<MedicineHistoryModel?> saveMedicineSearch(
    String medicineName,
    String description,
  ) async {
    final token = await _apiService.getToken();
    if (token == null) return null;

    try {
      final saved = await _apiService.saveMedicineHistory(
        medicineName: medicineName,
        description: description,
      );
      _medicineHistory.insert(0, saved);
      _medicineError = null;
      notifyListeners();
      return saved;
    } catch (e) {
      _medicineError = e.toString();
      notifyListeners();
      return null;
    }
  }

  Future<bool> deleteMedicine(int id) async {
    try {
      await _apiService.deleteMedicineHistory(id);
      _medicineHistory.removeWhere((item) => item.id == id);
      _medicineError = null;
      notifyListeners();
      return true;
    } catch (e) {
      _medicineError = e.toString();
      notifyListeners();
      return false;
    }
  }
}
