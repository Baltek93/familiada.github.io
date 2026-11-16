import 'dart:convert';

import 'package:flutter/material.dart';

import 'theme/app_theme.dart';
import 'package:flutter/services.dart';

import 'database/database_helper.dart';

class QuestionListScreen extends StatefulWidget {
  @override
  _QuestionListScreenState createState() => _QuestionListScreenState();
}

class _QuestionListScreenState extends State<QuestionListScreen>
    with SingleTickerProviderStateMixin {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  late TabController _tabController;
  List<QuestionData> _regularQuestions = [];
  List<QuestionData> _finalQuestions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadQuestions();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadQuestions() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final regular = await _dbHelper.getAllQuestions(isFinal: false);
      final final_ = await _dbHelper.getAllQuestions(isFinal: true);

      setState(() {
        _regularQuestions = regular;
        _finalQuestions = final_;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Błąd ładowania pytań: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _deleteQuestion(QuestionData question) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Usuń pytanie'),
        content: Text(
            'Czy na pewno chcesz usunąć to pytanie?\n\n"${question.questionText}"'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text('Anuluj'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: Text('Usuń', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true && question.id != null) {
      try {
        await _dbHelper.deleteQuestion(question.id!);
        _loadQuestions(); // Odśwież listę
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Pytanie zostało usunięte')),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Błąd usuwania: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _exportQuestion(QuestionData question) async {
    if (question.id == null) return;

    try {
      final jsonData = await _dbHelper.exportQuestionToJson(question.id!);
      final jsonString = JsonEncoder.withIndent('  ').convert(jsonData);

      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Eksport pytania'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('JSON do skopiowania:'),
                SizedBox(height: 8),
                Container(
                  padding: EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: context.palette.codeBackground,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: SelectableText(
                    jsonString,
                    style: TextStyle(fontSize: 12, fontFamily: 'monospace'),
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
                  SnackBar(content: Text('JSON skopiowany do schowka')),
                );
              },
              child: Text('Kopiuj JSON'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('Zamknij'),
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

  Widget _buildQuestionCard(QuestionData question) {
    return Card(
      margin: EdgeInsets.only(bottom: 8),
      child: ExpansionTile(
        title: Text(
          question.questionText,
          style: TextStyle(fontWeight: FontWeight.w500),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: 4),
            Text(
              '${question.answers.length} odpowiedzi',
              style: TextStyle(fontSize: 12, color: context.palette.mutedText),
            ),
            if (question.createdAt != null)
              Text(
                'Utworzone: ${_formatDate(question.createdAt!)}',
                style:
                    TextStyle(fontSize: 12, color: context.palette.mutedText),
              ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(Icons.file_download, color: Colors.blue),
              onPressed: () => _exportQuestion(question),
              tooltip: 'Eksportuj JSON',
            ),
            IconButton(
              icon: Icon(Icons.delete, color: Colors.red),
              onPressed: () => _deleteQuestion(question),
              tooltip: 'Usuń pytanie',
            ),
          ],
        ),
        children: [
          Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Odpowiedzi:',
                  style: TextStyle(fontWeight: FontWeight.w500),
                ),
                SizedBox(height: 8),
                ...question.answers.map((answer) => Padding(
                      padding: EdgeInsets.only(bottom: 4),
                      child: Row(
                        children: [
                          Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color:
                                  context.palette.tag.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '${answer.points}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: context.palette.tag,
                              ),
                            ),
                          ),
                          SizedBox(width: 8),
                          Expanded(child: Text(answer.text)),
                          if (answer.soundPath != null &&
                              answer.soundPath!.isNotEmpty)
                            Icon(Icons.volume_up,
                                size: 16, color: Colors.green),
                        ],
                      ),
                    )),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  Widget _buildQuestionList(List<QuestionData> questions) {
    if (questions.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.quiz, size: 64, color: context.palette.mutedText),
            SizedBox(height: 16),
            Text(
              'Brak pytań w tej kategorii',
              style: TextStyle(fontSize: 16, color: context.palette.mutedText),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: EdgeInsets.all(16),
      itemCount: questions.length,
      itemBuilder: (context, index) => _buildQuestionCard(questions[index]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Zapisane pytania'),
        backgroundColor: context.palette.adminAppBar,
        foregroundColor: context.palette.hostAppBarForeground,
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          tabs: [
            Tab(
              text: 'Regularne (${_regularQuestions.length})',
              icon: Icon(Icons.quiz),
            ),
            Tab(
              text: 'Finałowe (${_finalQuestions.length})',
              icon: Icon(Icons.emoji_events),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: _loadQuestions,
            tooltip: 'Odśwież',
          ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildQuestionList(_regularQuestions),
                _buildQuestionList(_finalQuestions),
              ],
            ),
    );
  }
}
