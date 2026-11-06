import 'package:familiada/src/localizable.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

class GameModel extends ChangeNotifier {
  List<QuestionModel> questions;
  List<QuestionModel> finalQuestions;
  bool isRunIntro = true;
  bool isRunFinal = true;
  AudioPlayer player = AudioPlayer(); // Create a player
  bool isFinishedFirstStage = false;
  int multiplier = 1;
  int debugPoints = 0;
  int finalPoints = 0;

  GameModel(
    this.questions,
    this.finalQuestions,
  );

  List<TeamModel> teams = [
    TeamModel(
      localizations[BaseKeys.team1] ?? "Team1",
    ),
    TeamModel(
      localizations[BaseKeys.team2] ?? "Team2",
    )
  ]; // Zakładamy dwóch graczy/drużyn
  int currentQuestionIndex = 0;

  void playSound(String path) async {
    try {
      if (player.playing) {
        await player.dispose();
        await player.stop();
        player = AudioPlayer();
      }
      await player.setAsset(path); // Schemes: (https: | file: | asset:)
      await player.play();
      //await player.dispose();
      //await player.stop();
    } catch (e) {
      debugPrint("sound playback failed: $e");
    }
  }

  Future<void> runIntro() async {
    if (isRunIntro) {
      playSound('assets/audio/intro.mp3');
      isRunIntro = false;
      notifyListeners();
    }
  }

  Future<void> runFinal() async {
    if (isRunFinal) {
      // FlameAudio.bgm.play('', volume: 1);
      isRunFinal = false;
      playSound(
          'assets/audio/final.mp3'); // Schemes: (https: | file: | asset: )
      //player.play(); // Play without waiting for completion
      //await player.setVolume(1); // Half as loud
      notifyListeners();
    }
  }

  Future<void> nextQuestion(TeamModel teamModel) async {
    if (currentQuestionIndex < questions.length - 1) {
      currentQuestionIndex++;
    } else {
      isFinishedFirstStage = true;
    }
    clearErrors();
    playSound('assets/audio/przed_po.mp3');
    notifyListeners();
  }

  void updateScore(TeamModel team, int points) {
    team.points += points * multiplier;
    multiplier = 1;
  }

  void clearErrors() {
    teams.forEach((element) {
      element.errorsForQuestion = 0;
      element.errorForBattle = false;
    });
  }

  QuestionModel get currentQuestion => questions[currentQuestionIndex];
  List<AnswerModel> get currentAnswers =>
      questions[currentQuestionIndex].answers;

  int actualPointsQuestionShown() {
    var tempPoints = 0;
    currentQuestion.answers.forEach((element) {
      if (element.isShown) {
        tempPoints += element.points;
      }
    });
    return tempPoints;
  }

  TeamModel winTeam() {
    if (teams[0].points > teams[1].points) {
      return teams[0];
    } else {
      return teams[1];
    }
  }

  void reset() {
    questions.forEach((question) {
      question.isShownQuestion = false;
      question.answers.forEach((element) {
        element.isShown = false;
      });
    });
    notifyListeners();
  }

  /// Pełny stan gry do synchronizacji między oknami (bez treści pytań —
  /// każde okno ładuje te same pytania z assetów).
  Map<String, dynamic> toSyncJson() => {
        'currentQuestionIndex': currentQuestionIndex,
        'isFinishedFirstStage': isFinishedFirstStage,
        'isRunIntro': isRunIntro,
        'isRunFinal': isRunFinal,
        'multiplier': multiplier,
        'debugPoints': debugPoints,
        'finalPoints': finalPoints,
        'teams': teams
            .map((team) => {
                  'name': team.name,
                  'points': team.points,
                  'errorsForQuestion': team.errorsForQuestion,
                  'errorForBattle': team.errorForBattle,
                })
            .toList(),
        'questions': _questionsToSyncJson(questions),
        'finalQuestions': _questionsToSyncJson(finalQuestions),
      };

  /// Nadpisuje stan danymi z [toSyncJson] innego okna i odświeża widoki.
  void applySyncJson(Map<String, dynamic> state) {
    currentQuestionIndex = state['currentQuestionIndex'] as int;
    isFinishedFirstStage = state['isFinishedFirstStage'] as bool;
    isRunIntro = state['isRunIntro'] as bool;
    isRunFinal = state['isRunFinal'] as bool;
    multiplier = state['multiplier'] as int;
    debugPoints = state['debugPoints'] as int;
    finalPoints = state['finalPoints'] as int;

    final teamsJson = state['teams'] as List;
    for (var i = 0; i < teamsJson.length && i < teams.length; i++) {
      final t = teamsJson[i] as Map<String, dynamic>;
      teams[i]
        ..name = t['name'] as String
        ..points = t['points'] as int
        ..errorsForQuestion = t['errorsForQuestion'] as int
        ..errorForBattle = t['errorForBattle'] as bool;
    }

    _applyQuestionsSyncJson(questions, state['questions'] as List);
    _applyQuestionsSyncJson(finalQuestions, state['finalQuestions'] as List);
    notifyListeners();
  }

  static List<Map<String, dynamic>> _questionsToSyncJson(
          List<QuestionModel> list) =>
      list
          .map((q) => {
                'isShownQuestion': q.isShownQuestion,
                'answers': q.answers.map((a) => a.isShown).toList(),
              })
          .toList();

  static void _applyQuestionsSyncJson(List<QuestionModel> list, List json) {
    for (var i = 0; i < json.length && i < list.length; i++) {
      final q = json[i] as Map<String, dynamic>;
      list[i].isShownQuestion = q['isShownQuestion'] as bool;
      final answers = q['answers'] as List;
      for (var j = 0; j < answers.length && j < list[i].answers.length; j++) {
        list[i].answers[j].isShown = answers[j] as bool;
      }
    }
  }

  Future<void> showAnswer(int i) async {
    if (questions[currentQuestionIndex].answers.length >= i) {
      questions[currentQuestionIndex].answers[i].isShown = true;
      String soundPath = 'assets/audio/good_answer.mp3';
      if (questions[currentQuestionIndex].answers[i].sound != null) {
        soundPath = questions[currentQuestionIndex].answers[i].sound!;
      }
      playSound(soundPath);
      notifyListeners();
    }
  }

  Future<void> badAnswer(TeamModel team) async {
    team.errorsForQuestion++;
    playSound('assets/audio/bad_answer_v2.mp3');
    //player.play();
    notifyListeners();
  }

  showCurrentQuestion() {
    currentQuestion.isShownQuestion = true;
    notifyListeners();
  }

  void updateMultipler(int i) {
    multiplier += i;
    notifyListeners();
  }

  void updateDebugPoints(int i) {
    debugPoints += i;
    notifyListeners();
  }

  badAnswerForBattle(TeamModel team) async {
    team.errorForBattle = true;
    playSound('assets/audio/bad_answer.mp3');
    notifyListeners();
  }

  /// Czy trwa pojedynek o pytanie (nie odkryto jeszcze żadnej odpowiedzi).
  bool get isBattle => currentAnswers.every((answer) => !answer.isShown);

  /// Błąd drużyny — w pojedynku jeden duży X, potem do trzech małych.
  void markError(TeamModel team) {
    if (isBattle) {
      badAnswerForBattle(team);
    } else if (team.errorsForQuestion < 3) {
      badAnswer(team);
    }
  }

  /// Ręczna korekta: dodaje [debugPoints] drużynie (bez mnożnika) i zeruje licznik.
  void addManualPoints(TeamModel team) {
    team.points += debugPoints;
    debugPoints = 0;
    notifyListeners();
  }

  addPoints(TeamModel teamModel) {
    var points = 0;
    currentQuestion.answers.forEach((element) {
      if (element.isShown) {
        points += element.points;
      }
    });
    updateScore(teamModel, points);
    notifyListeners();
  }

  addDebugPoints(TeamModel team, int? points) {
    updateScore(team, points ?? 0);
    notifyListeners();
  }

  addFinalPoints(int? points) async {
    if (points != null) {
      finalPoints += points;
      if (points > 0) {
        playSound('assets/audio/good_answer_v2.mp3');
      } else {
        playSound('assets/audio/bad_answer_v2.mp3');
      }
    }
    notifyListeners();
  }
}

class QuestionModel {
  String questionTitle;
  bool isShownQuestion;
  List<AnswerModel> answers;
  QuestionModel(this.answers, this.questionTitle, this.isShownQuestion);

  factory QuestionModel.fromJson(Map<String, dynamic> json) {
    var jsonAnswer =
        (json['answers'] as List).map((e) => AnswerModel.fromJson(e)).toList();
    jsonAnswer.sort((a, b) => b.points.compareTo(a.points));
    return QuestionModel(
      jsonAnswer,
      json['question'] as String,
      false,
    );
  }
}

class AnswerModel {
  String name;
  int points;
  bool isShown;
  String? sound;
  AnswerModel(this.name, this.points, this.isShown, this.sound);

  AnswerModel.fromJson(Map<String, dynamic> json)
      : name = json['text'] as String,
        points = json['points'] as int,
        isShown = json['isShow'] as bool,
        sound = json['sounds'] != null ? json['sounds'] as String? : null;
}

class TeamModel {
  String name;
  int points;
  int errorsForQuestion;
  bool errorForBattle;
  TeamModel(this.name,
      {this.points = 0,
      this.errorsForQuestion = 0,
      this.errorForBattle = false});
}
