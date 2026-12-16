import 'package:flutter/foundation.dart';
import '../models/medicine_result.dart';
import '../services/api_service.dart';

class MedicineProvider extends ChangeNotifier {
  MedicineProvider({ApiService? apiService})
    : _apiService = apiService ?? ApiService();
  final ApiService _apiService;

  bool _isLoading = false;
  bool _isHistoryLoading = false;
  MedicineResult? _result;
  String? _error;
  String? _errorCode;
  String? _historyErrorCode;
  List<MedicineHistoryRecord> _history = const [];
  int _identificationRequestId = 0;
  int _historyRequestId = 0;
  bool get isLoading => _isLoading;
  bool get isHistoryLoading => _isHistoryLoading;
  MedicineResult? get result => _result;
  String? get error => _error;
  String? get errorCode => _errorCode;
  String? get historyErrorCode => _historyErrorCode;
  List<MedicineHistoryRecord> get history => List.unmodifiable(_history);

  Future<void> identify(List<int> bytes, String filename) async {
    final requestId = ++_identificationRequestId;
    _isLoading = true;
    _error = null;
    _errorCode = null;
    _result = null;
    notifyListeners();
    try {
      final result = MedicineResult.fromJson(
        await _apiService.identifyMedicine(bytes, filename),
      );
      if (requestId == _identificationRequestId) _result = result;
    } on ApiException catch (error) {
      if (requestId == _identificationRequestId) {
        _error = error.message;
        _errorCode = error.code;
      }
    } on FormatException {
      if (requestId == _identificationRequestId) {
        _error = 'The medicine service returned an invalid response.';
        _errorCode = 'invalid_response';
      }
    } catch (_) {
      if (requestId == _identificationRequestId) {
        _error = 'Medicine identification failed. Please try again.';
        _errorCode = 'service';
      }
    } finally {
      if (requestId == _identificationRequestId) {
        _isLoading = false;
        notifyListeners();
      }
    }
    if (requestId == _identificationRequestId && _result != null) {
      await loadHistory();
    }
  }

  Future<void> loadHistory() async {
    final requestId = ++_historyRequestId;
    _isHistoryLoading = true;
    _historyErrorCode = null;
    notifyListeners();
    try {
      final history = await _apiService.getMedicineHistory();
      if (requestId == _historyRequestId) _history = history;
    } on ApiException catch (error) {
      if (requestId == _historyRequestId) _historyErrorCode = error.code;
    } on FormatException {
      if (requestId == _historyRequestId) {
        _historyErrorCode = 'invalid_response';
      }
    } catch (_) {
      if (requestId == _historyRequestId) _historyErrorCode = 'service';
    } finally {
      if (requestId == _historyRequestId) {
        _isHistoryLoading = false;
        notifyListeners();
      }
    }
  }

  void reportImageReadFailure() {
    ++_identificationRequestId;
    _isLoading = false;
    _errorCode = 'image_read_failed';
    _error = 'Unable to read the selected image.';
    notifyListeners();
  }

  void clear() {
    ++_identificationRequestId;
    _isLoading = false;
    _result = null;
    _error = null;
    _errorCode = null;
    notifyListeners();
  }
}
