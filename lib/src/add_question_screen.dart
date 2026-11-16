import 'dart:convert';

import 'package:flutter/material.dart';

import 'theme/app_theme.dart';
import 'package:flutter/services.dart';

import 'database/database_helper.dart';

class AddQuestionScreen extends StatefulWidget {
  @override
  _AddQuestionScreenState createState() => _AddQuestionScreenState();
}

class _AddQuestionScreenState extends State<AddQuestionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _questionController = TextEditingController();
  final List<AnswerFormData> _answers = [];
  final DatabaseHelper _dbHelper = DatabaseHelper();
  bool _isFinalQuestion = false;

  @override
  void initState() {
    super.initState();
    // Dodaj domyślnie 6 pustych odpowiedzi
    for (int i = 0; i < 6; i++) {
      _answers.add(AnswerFormData());
    }
  }

  @override
  void dispose() {
    _questionController.dispose();
    for (var answer in _answers) {
      answer.dispose();
    }
    super.dispose();
  }

  void _addAnswer() {
    if (_answers.length < 10) {
      setState(() {
        _answers.add(AnswerFormData());
      });
    }
  }

  void _removeAnswer(int index) {
    if (_answers.length > 1) {
      setState(() {
        _answers[index].dispose();
        _answers.removeAt(index);
      });
    }
  }

  void _saveQuestion() async {
    if (_formKey.currentState!.validate()) {
      // Filtruj tylko wypełnione odpowiedzi
      final validAnswers = _answers
          .where((answer) => answer.textController.text.trim().isNotEmpty)
          .map((answer) => AnswerData(
                text: answer.textController.text.trim(),
                points: int.tryParse(answer.pointsController.text) ?? 0,
                soundPath: answer.soundController.text.trim().isNotEmpty
                    ? answer.soundController.text.trim()
                    : null,
              ))
          .toList();

      if (validAnswers.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Dodaj przynajmniej jedną odpowiedź')),
        );
        return;
      }

      // Sortuj odpowiedzi według punktów (od najwyższych)
      validAnswers.sort((a, b) => b.points.compareTo(a.points));

      final questionData = QuestionData(
        questionText: _questionController.text.trim(),
        isFinal: _isFinalQuestion,
        answers: validAnswers,
      );

      try {
        // Zapisz do bazy danych
        final questionId = await _dbHelper.insertQuestion(questionData);

        // Pokaż dialog z potwierdzeniem
        _showSaveDialog(questionData.toJson(), questionId);
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Błąd podczas zapisywania: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showSaveDialog(Map<String, dynamic> question, int questionId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Pytanie zapisane w bazie danych'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: context.palette.success.withValues(alpha: 0.12),
                  border: Border.all(color: context.palette.success),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle, color: Colors.green),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Pytanie zostało zapisane w bazie danych (ID: $questionId)',
                        style: TextStyle(color: context.palette.points),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text('Pytanie: ${question['question']}'),
              const SizedBox(height: 10),
              const Text('Odpowiedzi:'),
              ...((question['answers'] as List).map((answer) => Padding(
                    padding: const EdgeInsets.only(left: 16, top: 4),
                    child:
                        Text('• ${answer['text']} (${answer['points']} pkt)'),
                  ))),
              const SizedBox(height: 16),
              const Text(
                'JSON do eksportu:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 5),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: context.palette.codeBackground,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: SelectableText(
                  const JsonEncoder.withIndent('  ').convert(question),
                  style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(
                  text: const JsonEncoder.withIndent('  ').convert(question)));
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('JSON skopiowany do schowka')),
              );
            },
            child: const Text('Kopiuj JSON'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Zamknij'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              _clearForm();
            },
            child: const Text('Nowe pytanie'),
          ),
        ],
      ),
    );
  }

  void _clearForm() {
    setState(() {
      _questionController.clear();
      _isFinalQuestion = false;
      for (var answer in _answers) {
        answer.clear();
      }
    });
  }

  void _showDatabaseDialog() async {
    final regularCount = await _dbHelper.getQuestionsCount(isFinal: false);
    final finalCount = await _dbHelper.getQuestionsCount(isFinal: true);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Baza danych pytań'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Statystyki:'),
            const SizedBox(height: 8),
            Text('• Pytania regularne: $regularCount'),
            Text('• Pytania finałowe: $finalCount'),
            Text('• Łącznie: ${regularCount + finalCount}'),
            const SizedBox(height: 16),
            const Text('Opcje importu:'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                ElevatedButton.icon(
                  onPressed: () =>
                      _importFromAssets('assets/questions.json', false),
                  icon: const Icon(Icons.file_download, size: 16),
                  label: const Text('questions.json'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () =>
                      _importFromAssets('assets/final_questions.json', true),
                  icon: const Icon(Icons.file_download, size: 16),
                  label: const Text('final_questions.json'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.purple,
                    foregroundColor: Colors.white,
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () => _importFromAssets(
                      'assets/questions_andrzejki.json', false),
                  icon: const Icon(Icons.file_download, size: 16),
                  label: const Text('questions_andrzejki.json'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    foregroundColor: Colors.white,
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () =>
                      _importFromAssets('assets/questions_2.json', false),
                  icon: const Icon(Icons.file_download, size: 16),
                  label: const Text('questions_2.json'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text('Opcje eksportu:'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => _exportToJson(false),
            child: const Text('Eksportuj regularne'),
          ),
          TextButton(
            onPressed: () => _exportToJson(true),
            child: const Text('Eksportuj finałowe'),
          ),
          TextButton(
            onPressed: () => _clearDatabase(),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Wyczyść bazę'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Zamknij'),
          ),
        ],
      ),
    );
  }

  void _clearDatabase() async {
    Navigator.of(context).pop(); // Zamknij dialog bazy danych

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Wyczyść bazę danych'),
        content: const Text(
          'Czy na pewno chcesz usunąć wszystkie zapisane pytania?\n\n'
          'Ta operacja jest nieodwracalna!',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Anuluj'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Usuń wszystko',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _dbHelper.clearAllQuestions();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Wszystkie pytania zostały usunięte'),
            backgroundColor: Colors.green,
          ),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Błąd podczas usuwania: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _importFromAssets(String assetPath, bool isFinal) async {
    Navigator.of(context).pop(); // Zamknij dialog bazy danych

    try {
      // Pokaż dialog ładowania
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const AlertDialog(
          content: Row(
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 16),
              Text('Importowanie pytań...'),
            ],
          ),
        ),
      );

      // Wczytaj plik JSON z assetów
      String jsonString = await rootBundle.loadString(assetPath);
      Map<String, dynamic> jsonData = json.decode(jsonString);

      int importedCount = 0;
      List<dynamic> questions = jsonData['questions'] ?? [];

      for (var questionData in questions) {
        String questionText = questionData['question'] ?? '';
        List<dynamic> answersData = questionData['answers'] ?? [];

        // Przekonwertuj odpowiedzi
        List<AnswerData> answers = [];
        for (var answerData in answersData) {
          answers.add(AnswerData(
            text: answerData['text'] ?? '',
            points: answerData['points'] ?? 0,
            soundPath: answerData['soundPath'] ?? '',
          ));
        }

        // Zapisz pytanie do bazy
        QuestionData question = QuestionData(
          id: null, // Nowe pytanie
          questionText: questionText,
          answers: answers,
          isFinal: isFinal,
        );

        await _dbHelper.insertQuestion(question);
        importedCount++;
      }

      // Zamknij dialog ładowania
      Navigator.of(context).pop();

      // Pokaż sukces
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Zaimportowano $importedCount pytań z $assetPath'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      // Zamknij dialog ładowania jeśli jest otwarty
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }

      // Pokaż błąd
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Błąd podczas importowania: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _exportToJson(bool isFinal) async {
    try {
      final jsonData =
          await _dbHelper.exportAllQuestionsToJson(isFinal: isFinal);
      final jsonString = const JsonEncoder.withIndent('  ').convert(jsonData);

      Navigator.of(context).pop(); // Zamknij dialog bazy danych

      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title:
              Text('Eksport ${isFinal ? 'finałowych' : 'regularnych'} pytań'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('JSON do skopiowania:'),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: context.palette.codeBackground,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: SelectableText(
                    jsonString,
                    style:
                        const TextStyle(fontSize: 12, fontFamily: 'monospace'),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: jsonString));
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('JSON skopiowany do schowka')),
                );
              },
              child: const Text('Kopiuj JSON'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Zamknij'),
            ),
          ],
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Błąd eksportu: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dodaj nowe pytanie'),
        backgroundColor: context.palette.adminAppBar,
        foregroundColor: context.palette.hostAppBarForeground,
        actions: [
          IconButton(
            icon: const Icon(Icons.storage),
            onPressed: () => _showDatabaseDialog(),
            tooltip: 'Zarządzaj bazą danych',
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _clearForm,
            tooltip: 'Wyczyść formularz',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Pytanie',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _questionController,
                        decoration: const InputDecoration(
                          hintText: 'Wpisz treść pytania...',
                          border: OutlineInputBorder(),
                        ),
                        maxLines: 3,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Pytanie jest wymagane';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      CheckboxListTile(
                        title: const Text('Pytanie finałowe'),
                        value: _isFinalQuestion,
                        onChanged: (value) {
                          setState(() {
                            _isFinalQuestion = value ?? false;
                          });
                        },
                        controlAffinity: ListTileControlAffinity.leading,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Odpowiedzi',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          ElevatedButton.icon(
                            onPressed: _answers.length < 10 ? _addAnswer : null,
                            icon: const Icon(Icons.add),
                            label: const Text('Dodaj'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _answers.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          return AnswerFormWidget(
                            answerData: _answers[index],
                            index: index,
                            onRemove: _answers.length > 1
                                ? () => _removeAnswer(index)
                                : null,
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _saveQuestion,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text(
                  'Zapisz pytanie',
                  style: TextStyle(fontSize: 16),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AnswerFormWidget extends StatelessWidget {
  final AnswerFormData answerData;
  final int index;
  final VoidCallback? onRemove;

  const AnswerFormWidget({
    Key? key,
    required this.answerData,
    required this.index,
    this.onRemove,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: context.palette.pending),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Odpowiedź ${index + 1}',
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
              const Spacer(),
              if (onRemove != null)
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: onRemove,
                  tooltip: 'Usuń odpowiedź',
                ),
            ],
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: answerData.textController,
            decoration: const InputDecoration(
              labelText: 'Tekst odpowiedzi',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: TextFormField(
                  controller: answerData.pointsController,
                  decoration: const InputDecoration(
                    labelText: 'Punkty',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 3,
                child: TextFormField(
                  controller: answerData.soundController,
                  decoration: const InputDecoration(
                    labelText: 'Dźwięk (opcjonalnie)',
                    border: OutlineInputBorder(),
                    isDense: true,
                    hintText: 'assets/audio/file.mp3',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class AnswerFormData {
  final TextEditingController textController = TextEditingController();
  final TextEditingController pointsController = TextEditingController();
  final TextEditingController soundController = TextEditingController();

  void dispose() {
    textController.dispose();
    pointsController.dispose();
    soundController.dispose();
  }

  void clear() {
    textController.clear();
    pointsController.clear();
    soundController.clear();
  }
}
