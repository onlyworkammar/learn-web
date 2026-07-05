
class Category {
  final int id;
  final String name;

  Category({required this.id, required this.name});

  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      id: json['id'] as int? ?? 0,
      name: json['name'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
  };
}

class ConceptImage {
  final int id;
  final String imagePath;
  final String imageUrl;

  ConceptImage({
    required this.id,
    required this.imagePath,
    required this.imageUrl,
  });

  factory ConceptImage.fromJson(Map<String, dynamic> json) {
    return ConceptImage(
      id: json['id'] as int? ?? 0,
      imagePath: json['image_path'] as String? ?? '',
      imageUrl: json['image_url'] as String? ?? '',
    );
  }
}

class Concept {
  final int id;
  final int categoryId;
  final int dayNumber;
  final String title;
  final String description;
  final String? comments;
  final List<ConceptImage> images;

  Concept({
    required this.id,
    required this.categoryId,
    required this.dayNumber,
    required this.title,
    required this.description,
    this.comments,
    this.images = const [],
  });

  String get formattedDay {
    if (dayNumber > 10000000) {
      final dt = DateTime.fromMillisecondsSinceEpoch(dayNumber);
      return "${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}";
    }
    return "Day $dayNumber";
  }

  factory Concept.fromJson(Map<String, dynamic> json) {
    var imagesJson = json['images'] as List? ?? [];
    List<ConceptImage> imagesList = imagesJson
        .map((x) => ConceptImage.fromJson(x as Map<String, dynamic>))
        .toList();

    return Concept(
      id: json['id'] as int? ?? 0,
      categoryId: json['category_id'] as int? ?? 0,
      dayNumber: json['day_number'] as int? ?? 0,
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      comments: json['comments'] as String?,
      images: imagesList,
    );
  }
}

class Question {
  final int id;
  final int conceptId;
  final int categoryId;
  final String questionText;
  final String expectedAnswer;
  final bool isNumerical;
  final int dayNumber;

  Question({
    required this.id,
    required this.conceptId,
    required this.categoryId,
    required this.questionText,
    required this.expectedAnswer,
    required this.isNumerical,
    required this.dayNumber,
  });

  String get formattedDay {
    if (dayNumber > 10000000) {
      final dt = DateTime.fromMillisecondsSinceEpoch(dayNumber);
      return "${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}";
    }
    return "Day $dayNumber";
  }

  factory Question.fromJson(Map<String, dynamic> json) {
    return Question(
      id: json['id'] as int? ?? 0,
      conceptId: json['concept_id'] as int? ?? 0,
      categoryId: json['category_id'] as int? ?? 0,
      questionText: json['question_text'] as String? ?? '',
      expectedAnswer: json['expected_answer'] as String? ?? '',
      isNumerical: json['is_numerical'] as bool? ?? false,
      dayNumber: json['day_number'] as int? ?? 0,
    );
  }
}

class NumericalQuestion {
  final int id;
  final int categoryId;
  final int dayNumber;
  final String questionText;
  final String answerCopy;
  final String printerFormat;

  NumericalQuestion({
    required this.id,
    required this.categoryId,
    required this.dayNumber,
    required this.questionText,
    required this.answerCopy,
    required this.printerFormat,
  });

  String get formattedDay {
    if (dayNumber > 10000000) {
      final dt = DateTime.fromMillisecondsSinceEpoch(dayNumber);
      return "${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}";
    }
    return "Day $dayNumber";
  }

  factory NumericalQuestion.fromJson(Map<String, dynamic> json) {
    return NumericalQuestion(
      id: json['id'] as int? ?? 0,
      categoryId: json['category_id'] as int? ?? 0,
      dayNumber: json['day_number'] as int? ?? 0,
      questionText: json['question_text'] as String? ?? '',
      answerCopy: json['answer_copy'] as String? ?? '',
      printerFormat: json['printer_format'] as String? ?? '',
    );
  }
}

class TokenLog {
  final int id;
  final String apiEndpoint;
  final String model;
  final int inputTokens;
  final int outputTokens;
  final double cost;
  final DateTime createdAt;

  TokenLog({
    required this.id,
    required this.apiEndpoint,
    required this.model,
    required this.inputTokens,
    required this.outputTokens,
    required this.cost,
    required this.createdAt,
  });

  factory TokenLog.fromJson(Map<String, dynamic> json) {
    return TokenLog(
      id: json['id'] as int? ?? 0,
      apiEndpoint: json['api_endpoint'] as String? ?? '',
      model: json['model'] as String? ?? '',
      inputTokens: json['input_tokens'] as int? ?? 0,
      outputTokens: json['output_tokens'] as int? ?? 0,
      cost: (json['cost'] as num? ?? 0.0).toDouble(),
      createdAt: json['created_at'] != null 
          ? DateTime.tryParse(json['created_at'] as String) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}

class AnswerResponse {
  final bool correct;
  final int score;
  final String explanation;

  AnswerResponse({
    required this.correct,
    required this.score,
    required this.explanation,
  });

  factory AnswerResponse.fromJson(Map<String, dynamic> json) {
    return AnswerResponse(
      correct: json['correct'] as bool? ?? false,
      score: json['score'] as int? ?? 0,
      explanation: json['explanation'] as String? ?? '',
    );
  }
}

class TokenUsageSummary {
  final int totalInput;
  final int totalOutput;
  final double totalCost;
  final double remainingBudget;
  final List<TokenLog> dailyLogs;

  TokenUsageSummary({
    required this.totalInput,
    required this.totalOutput,
    required this.totalCost,
    required this.remainingBudget,
    required this.dailyLogs,
  });

  factory TokenUsageSummary.fromJson(Map<String, dynamic> json) {
    var logsList = json['daily_logs'] as List? ?? [];
    List<TokenLog> logs = logsList.map((item) => TokenLog.fromJson(item as Map<String, dynamic>)).toList();
    
    return TokenUsageSummary(
      totalInput: json['total_input'] as int? ?? 0,
      totalOutput: json['total_output'] as int? ?? 0,
      totalCost: (json['total_cost'] as num? ?? 0.0).toDouble(),
      remainingBudget: (json['remaining_budget'] as num? ?? 10.0).toDouble(), // Defaults to $10 limit
      dailyLogs: logs,
    );
  }
}

class IngestResult {
  final List<Concept> concepts;
  final List<Question> questions;

  IngestResult({required this.concepts, required this.questions});

  factory IngestResult.fromJson(Map<String, dynamic> json) {
    var conceptsJson = json['concepts'] as List? ?? [];
    var questionsJson = json['questions'] as List? ?? [];
    
    return IngestResult(
      concepts: conceptsJson.map((x) => Concept.fromJson(x as Map<String, dynamic>)).toList(),
      questions: questionsJson.map((x) => Question.fromJson(x as Map<String, dynamic>)).toList(),
    );
  }
}
