import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static const String _questionsKey = 'saved_questions';
  static const String _questionsCounterKey = 'questions_counter';

  DatabaseHelper._internal();

  factory DatabaseHelper() {
    return _instance;
  }

  Future<SharedPreferences> get _prefs async {
    return await SharedPreferences.getInstance();
  }

  Future<int> _getNextId() async {
    final prefs = await _prefs;
    final currentCounter = prefs.getInt(_questionsCounterKey) ?? 0;
    final newId = currentCounter + 1;
    await prefs.setInt(_questionsCounterKey, newId);
    return newId;
  }

  Future<List<QuestionData>> _getAllStoredQuestions() async {
    final prefs = await _prefs;
    final questionsJson = prefs.getString(_questionsKey);

    if (questionsJson == null) return [];

    try {
      final List<dynamic> questionsList = json.decode(questionsJson);
      return questionsList
          .map((jsonData) => QuestionData.fromJson(jsonData))
          .toList();
    } catch (e) {
      print('Error parsing stored questions: $e');
      return [];
    }
  }

  Future<void> _saveAllQuestions(List<QuestionData> questions) async {
    final prefs = await _prefs;
    final questionsJson = json
        .encode(questions.map((question) => question.toStorageJson()).toList());
    await prefs.setString(_questionsKey, questionsJson);
  }

  Future<int> insertQuestion(QuestionData questionData) async {
    final questions = await _getAllStoredQuestions();
    final id = await _getNextId();

    final newQuestion = QuestionData(
      id: id,
      questionText: questionData.questionText,
      createdAt: DateTime.now(),
      isFinal: questionData.isFinal,
      answers: questionData.answers,
    );

    questions.add(newQuestion);
    await _saveAllQuestions(questions);

    return id;
  }

  Future<List<QuestionData>> getAllQuestions({bool? isFinal}) async {
    final questions = await _getAllStoredQuestions();

    if (isFinal == null) {
      return questions;
    }

    return questions.where((q) => q.isFinal == isFinal).toList();
  }

  Future<QuestionData?> getQuestion(int id) async {
    final questions = await _getAllStoredQuestions();

    try {
      return questions.firstWhere((q) => q.id == id);
    } catch (e) {
      return null;
    }
  }

  Future<void> deleteQuestion(int id) async {
    final questions = await _getAllStoredQuestions();
    questions.removeWhere((q) => q.id == id);
    await _saveAllQuestions(questions);
  }

  Future<Map<String, dynamic>> exportQuestionToJson(int id) async {
    final question = await getQuestion(id);
    if (question == null) throw Exception('Question not found');

    return question.toJson();
  }

  Future<Map<String, dynamic>> exportAllQuestionsToJson({bool? isFinal}) async {
    final questions = await getAllQuestions(isFinal: isFinal);

    return {
      'questions': questions.map((question) => question.toJson()).toList(),
    };
  }

  Future<int> getQuestionsCount({bool? isFinal}) async {
    final questions = await getAllQuestions(isFinal: isFinal);
    return questions.length;
  }

  Future<void> clearAllQuestions() async {
    final prefs = await _prefs;
    await prefs.remove(_questionsKey);
    await prefs.remove(_questionsCounterKey);
  }
}

class QuestionData {
  final int? id;
  final String questionText;
  final DateTime? createdAt;
  final bool isFinal;
  final List<AnswerData> answers;

  QuestionData({
    this.id,
    required this.questionText,
    this.createdAt,
    this.isFinal = false,
    required this.answers,
  });

  Map<String, dynamic> toJson() {
    return {
      'question': questionText,
      'answers': answers.map((answer) => answer.toJson()).toList(),
    };
  }

  Map<String, dynamic> toStorageJson() {
    return {
      'id': id,
      'questionText': questionText,
      'createdAt': createdAt?.toIso8601String(),
      'isFinal': isFinal,
      'answers': answers.map((answer) => answer.toStorageJson()).toList(),
    };
  }

  factory QuestionData.fromJson(Map<String, dynamic> json) {
    return QuestionData(
      id: json['id'],
      questionText: json['questionText'],
      createdAt:
          json['createdAt'] != null ? DateTime.parse(json['createdAt']) : null,
      isFinal: json['isFinal'] ?? false,
      answers: (json['answers'] as List)
          .map((answerJson) => AnswerData.fromJson(answerJson))
          .toList(),
    );
  }
}

class AnswerData {
  final String text;
  final int points;
  final String? soundPath;

  AnswerData({
    required this.text,
    required this.points,
    this.soundPath,
  });

  Map<String, dynamic> toJson() {
    return {
      'text': text,
      'points': points,
      'isShow': false,
      if (soundPath != null && soundPath!.isNotEmpty) 'sounds': soundPath,
    };
  }

  Map<String, dynamic> toStorageJson() {
    return {
      'text': text,
      'points': points,
      'soundPath': soundPath,
    };
  }

  factory AnswerData.fromJson(Map<String, dynamic> json) {
    return AnswerData(
      text: json['text'],
      points: json['points'],
      soundPath: json['soundPath'],
    );
  }
}
