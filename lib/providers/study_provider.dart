import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../api_client.dart';
import '../models.dart';

class StudyProvider extends ChangeNotifier {
  List<Category> _categories = [];
  Category? _selectedCategory;
  
  bool _isIngesting = false;
  IngestResult? _ingestResult;

  
  bool _isGeneratingNumerical = false;
  NumericalQuestion? _numericalQuestion;
  String _latestPrinterFormat = "";

  bool _isUploadingScreenshot = false;
  Map<String, dynamic>? _uploadResult;
  List<Concept> _ingestedConcepts = [];
  bool _isLoadingIngested = false;
  bool _isUploadingConceptImages = false;

  List<Category> get categories => _categories;
  Category? get selectedCategory => _selectedCategory;
  bool get isIngesting => _isIngesting;
  IngestResult? get ingestResult => _ingestResult;

  
  bool get isGeneratingNumerical => _isGeneratingNumerical;
  NumericalQuestion? get numericalQuestion => _numericalQuestion;
  String get latestPrinterFormat => _latestPrinterFormat;

  bool get isUploadingScreenshot => _isUploadingScreenshot;
  Map<String, dynamic>? get uploadResult => _uploadResult;
  List<Concept> get ingestedConcepts => _ingestedConcepts;
  bool get isLoadingIngested => _isLoadingIngested;
  bool get isUploadingConceptImages => _isUploadingConceptImages;

  void setSelectedCategory(Category? cat) {
    _selectedCategory = cat;
    notifyListeners();
    if (cat != null) {
      loadIngestedConcepts();
    }
  }

  Future<void> loadCategories() async {
    print("[StudyProvider] loadCategories started");
    _categories = await ApiClient.fetchCategories();
    print("[StudyProvider] loadCategories fetched ${_categories.length} categories");
    if (_categories.isNotEmpty && _selectedCategory == null) {
      _selectedCategory = _categories.first;
      print("[StudyProvider] selected default category: ${_selectedCategory!.name}");
    }
    notifyListeners();
    if (_selectedCategory != null) {
      print("[StudyProvider] loadCategories: selectedCategory is not null, loading ingested concepts");
      await loadIngestedConcepts();
    } else {
      print("[StudyProvider] loadCategories: selectedCategory is null, NOT loading ingested concepts");
    }
  }

  Future<bool> addCategory(String name) async {
    final newCat = await ApiClient.createCategory(name);
    if (newCat != null) {
      _categories.add(newCat);
      _selectedCategory = newCat;
      notifyListeners();
      loadIngestedConcepts();
      return true;
    }
    return false;
  }

  Future<void> uploadScreenshot(int day, List<Uint8List> fileBytes, List<String> fileNames, {String? comments}) async {
    if (_selectedCategory == null) return;
    _isIngesting = true;
    _ingestResult = null;
    notifyListeners();

    _ingestResult = await ApiClient.ingestScreenshot(_selectedCategory!.id, day, fileBytes, fileNames, comments: comments);
    _isIngesting = false;
    notifyListeners();
    if (_ingestResult != null) {
      loadIngestedConcepts();
    }
  }

  Future<void> uploadTranscript(int day, String transcript, List<Uint8List> fileBytes, List<String> fileNames, {String? comments}) async {
    if (_selectedCategory == null) return;
    _isIngesting = true;
    _ingestResult = null;
    notifyListeners();

    _ingestResult = await ApiClient.ingestTranscript(_selectedCategory!.id, day, transcript, fileBytes, fileNames, comments: comments);
    _isIngesting = false;
    notifyListeners();
    if (_ingestResult != null) {
      loadIngestedConcepts();
    }
  }

  Future<void> loadIngestedConcepts() async {
    print("[StudyProvider] loadIngestedConcepts started, selectedCategory: ${_selectedCategory?.name}");
    if (_selectedCategory == null) {
      print("[StudyProvider] loadIngestedConcepts: selectedCategory is null, returning");
      return;
    }
    _isLoadingIngested = true;
    notifyListeners();
    print("[StudyProvider] loadIngestedConcepts: calling fetchIngestedMaterials for category ID: ${_selectedCategory!.id}");
    _ingestedConcepts = await ApiClient.fetchIngestedMaterials(_selectedCategory!.id);
    print("[StudyProvider] loadIngestedConcepts: fetched ${_ingestedConcepts.length} concepts");
    _isLoadingIngested = false;
    notifyListeners();
  }

  Future<bool> deleteConcept(int conceptId) async {
    final success = await ApiClient.deleteConcept(conceptId);
    if (success) {
      await loadIngestedConcepts();
    }
    return success;
  }

  Future<void> generateNumerical(int day) async {
    if (_selectedCategory == null) return;
    _isGeneratingNumerical = true;
    _numericalQuestion = null;
    notifyListeners();

    _numericalQuestion = await ApiClient.generateNumericalQuestion(_selectedCategory!.id, day);
    if (_numericalQuestion != null) {
      _latestPrinterFormat = _numericalQuestion!.printerFormat;
    }
    _isGeneratingNumerical = false;
    notifyListeners();
  }

  Future<void> loadLatestNumerical() async {
    if (_selectedCategory == null) return;
    notifyListeners();
    _latestPrinterFormat = await ApiClient.fetchLatestNumericalQuestion(_selectedCategory!.id);
    notifyListeners();
  }

  Future<bool> uploadScreenshotFile(Uint8List fileBytes, String fileName) async {
    _isUploadingScreenshot = true;
    _uploadResult = null;
    notifyListeners();

    final res = await ApiClient.uploadScreenshot(fileBytes, fileName);
    _uploadResult = res;
    _isUploadingScreenshot = false;
    notifyListeners();
    return res != null;
  }

  Future<bool> uploadConceptImages(int conceptId, List<Uint8List> fileBytes, List<String> fileNames) async {
    _isUploadingConceptImages = true;
    notifyListeners();

    final res = await ApiClient.uploadConceptImages(conceptId, fileBytes, fileNames);
    _isUploadingConceptImages = false;
    notifyListeners();

    if (res != null) {
      await loadIngestedConcepts();
      return true;
    }
    return false;
  }

  Future<bool> deleteCategoryDayData(int categoryId, int day) async {
    final success = await ApiClient.deleteCategoryDayData(categoryId, day);
    if (success) {
      await loadIngestedConcepts();
    }
    return success;
  }
}
