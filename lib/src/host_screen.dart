import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'game_model.dart';

/// Ekran prowadzącego — pełne sterowanie grą. Plansza (/#/board) tylko
/// wyświetla stan, który się tu zmienia.
class HostScreen extends StatefulWidget {
  @override
  _HostScreenState createState() => _HostScreenState();
}

class _HostScreenState extends State<HostScreen> {
  bool _dialogOpen = false;

  @override
  void initState() {
    super.initState();
    ServicesBinding.instance.keyboard.addHandler(_onKey);
  }

  @override
  void dispose() {
    ServicesBinding.instance.keyboard.removeHandler(_onKey);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<GameModel>(
      builder: (context, gameModel, child) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Ekran prowadzącego'),
            backgroundColor: Colors.deepPurple,
            foregroundColor: Colors.white,
            leading: BackButton(
              onPressed: () {
                Navigator.pop(context);
              },
            ),
          ),
          backgroundColor: Colors.grey[100],
          body: gameModel.isFinishedFirstStage
              ? _buildFinalStageView(gameModel)
              : _buildQuestionView(gameModel),
        );
      },
    );
  }

  Widget _buildQuestionView(GameModel gameModel) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: _buildQuestionColumn(gameModel)),
          const SizedBox(width: 16),
          SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: _buildControls(gameModel),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionColumn(GameModel gameModel) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Pytanie — kliknięcie pokazuje je na planszy.
        Card(
          child: InkWell(
            onTap: gameModel.currentQuestion.isShownQuestion
                ? null
                : gameModel.showCurrentQuestion,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.help_outline, color: Colors.deepPurple),
                      const SizedBox(width: 8),
                      Text(
                        'Pytanie ${gameModel.currentQuestionIndex + 1}/${gameModel.questions.length}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.deepPurple,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: gameModel.currentQuestion.isShownQuestion
                          ? Colors.green[50]
                          : Colors.orange[50],
                      border: Border.all(
                        color: gameModel.currentQuestion.isShownQuestion
                            ? Colors.green
                            : Colors.orange,
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      gameModel.currentQuestion.questionTitle,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    gameModel.currentQuestion.isShownQuestion
                        ? 'Pytanie widoczne na planszy'
                        : 'Pytanie ukryte — kliknij, aby pokazać (Spacja)',
                    style: TextStyle(
                      color: gameModel.currentQuestion.isShownQuestion
                          ? Colors.green[700]
                          : Colors.orange[700],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            const Text(
              'Odpowiedzi',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(width: 12),
            Text(
              'kliknij, aby odkryć (1–${gameModel.currentAnswers.length})',
              style: TextStyle(color: Colors.grey[600]),
            ),
            const Spacer(),
            Text(
              'Suma: ${gameModel.actualPointsQuestionShown()}',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.deepPurple,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Expanded(
          child: ListView.builder(
            itemCount: gameModel.currentAnswers.length,
            itemBuilder: (context, index) {
              final answer = gameModel.currentAnswers[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor:
                        answer.isShown ? Colors.green : Colors.grey[300],
                    child: Text(
                      '${index + 1}',
                      style: TextStyle(
                        color: answer.isShown ? Colors.white : Colors.grey[600],
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  title: Text(
                    answer.name,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  trailing: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: answer.isShown ? Colors.green : Colors.grey[300],
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      '${answer.points} pkt',
                      style: TextStyle(
                        color: answer.isShown ? Colors.white : Colors.grey[600],
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  tileColor: answer.isShown ? Colors.green[50] : null,
                  // Kliknięcie odkrywa odpowiedź na planszy.
                  onTap:
                      answer.isShown ? null : () => gameModel.showAnswer(index),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildControls(GameModel gameModel) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _buildTeamPanel(gameModel, gameModel.teams[0])),
            const SizedBox(width: 8),
            Expanded(child: _buildTeamPanel(gameModel, gameModel.teams[1])),
          ],
        ),
        const SizedBox(height: 8),
        _section(
          title: 'Mnożnik',
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton.filledTonal(
                onPressed: gameModel.multiplier > 1
                    ? () => gameModel.updateMultipler(-1)
                    : null,
                icon: const Icon(Icons.remove),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  'x${gameModel.multiplier}',
                  style: const TextStyle(
                      fontSize: 28, fontWeight: FontWeight.bold),
                ),
              ),
              IconButton.filledTonal(
                onPressed: () => gameModel.updateMultipler(1),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        _section(
          title: 'Gra',
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: () => _nextQuestion(gameModel),
                icon: const Icon(Icons.skip_next),
                label: Text(_isLastQuestion(gameModel)
                    ? 'Podsumowanie (N)'
                    : 'Następne pytanie (N)'),
              ),
              OutlinedButton.icon(
                onPressed: () => _confirmReset(gameModel),
                icon: const Icon(Icons.refresh),
                label: const Text('Reset pytań (R)'),
                style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        _section(
          title: 'Ręczna korekta punktów (bez mnożnika)',
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _smallButton('-10', () => gameModel.updateDebugPoints(-10)),
                  _smallButton('-1', () => gameModel.updateDebugPoints(-1)),
                  SizedBox(
                    width: 56,
                    child: Text(
                      '${gameModel.debugPoints}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                  ),
                  _smallButton('+1', () => gameModel.updateDebugPoints(1)),
                  _smallButton('+10', () => gameModel.updateDebugPoints(10)),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (final team in gameModel.teams)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: OutlinedButton(
                          onPressed: gameModel.debugPoints != 0
                              ? () => gameModel.addManualPoints(team)
                              : null,
                          child: Text('Dodaj → ${team.name}',
                              overflow: TextOverflow.ellipsis),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Skróty: Spacja – pytanie, 1–6 – odpowiedź, N – następne, R – reset',
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
            fontStyle: FontStyle.italic,
          ),
        ),
      ],
    );
  }

  Widget _buildTeamPanel(GameModel gameModel, TeamModel team) {
    final isBattle = gameModel.isBattle;
    final errors = isBattle
        ? (team.errorForBattle ? 'X' : '–')
        : ('X' * team.errorsForQuestion).padRight(3, '·');
    final canMarkError = isBattle || team.errorsForQuestion < 3;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              team.name,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            Text(
              '${team.points} pkt',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.green[700],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              isBattle ? 'Pojedynek: $errors' : 'Błędy: $errors',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                color: Colors.red,
                fontWeight: FontWeight.bold,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: canMarkError ? () => gameModel.markError(team) : null,
              icon: const Icon(Icons.close),
              label: const Text('Błąd'),
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: gameModel.actualPointsQuestionShown() > 0
                  ? () => gameModel.addPoints(team)
                  : null,
              style: FilledButton.styleFrom(backgroundColor: Colors.green),
              child: Text(
                '+${gameModel.actualPointsQuestionShown() * gameModel.multiplier} pkt z pytania',
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _section({required String title, required Widget child}) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: Colors.deepPurple,
              ),
            ),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
    );
  }

  Widget _smallButton(String label, VoidCallback onPressed) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 36),
          padding: const EdgeInsets.symmetric(horizontal: 8),
        ),
        child: Text(label),
      ),
    );
  }

  bool _isLastQuestion(GameModel gameModel) =>
      gameModel.currentQuestionIndex >= gameModel.questions.length - 1;

  Future<bool> _confirm(String title, String content, String action) async {
    _dialogOpen = true;
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Anuluj'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    );
    _dialogOpen = false;
    return result ?? false;
  }

  Future<void> _nextQuestion(GameModel gameModel) async {
    final hiddenAnswers = gameModel.currentAnswers.any((a) => !a.isShown);
    if (hiddenAnswers &&
        !await _confirm(
          'Nie wszystkie odpowiedzi są odkryte',
          'Na planszy zostały ukryte odpowiedzi. Przejść mimo to dalej?',
          'Dalej',
        )) {
      return;
    }
    gameModel.nextQuestion(gameModel.teams[0]);
  }

  Future<void> _confirmReset(GameModel gameModel) async {
    if (await _confirm(
      'Reset pytań',
      'Wszystkie pytania i odpowiedzi zostaną ponownie ukryte. Punkty zostają.',
      'Resetuj',
    )) {
      gameModel.reset();
    }
  }

  Widget _buildFinalStageView(GameModel gameModel) {
    return Center(
      child: Card(
        margin: const EdgeInsets.all(32),
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.emoji_events,
                size: 64,
                color: Colors.amber,
              ),
              const SizedBox(height: 16),
              const Text(
                'Koniec pierwszego etapu!',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Wyniki końcowe:',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              ...gameModel.teams.map((team) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          team.name,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          '${team.points} punktów',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.green[700],
                          ),
                        ),
                      ],
                    ),
                  )),
              const SizedBox(height: 24),
              Text(
                'Zwycięzca: ${gameModel.winTeam().name}',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.amber[700],
                ),
              ),
              if (gameModel.finalPoints > 0) ...[
                const SizedBox(height: 16),
                Text(
                  'Punkty finałowe: ${gameModel.finalPoints}',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.blue[700],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  bool _onKey(KeyEvent event) {
    if (event is! KeyDownEvent || _dialogOpen) return false;
    final gameModel = Provider.of<GameModel>(context, listen: false);
    if (gameModel.isFinishedFirstStage) return false;
    if (event.logicalKey == LogicalKeyboardKey.space) {
      gameModel.showCurrentQuestion();
      return true;
    }
    final key = event.logicalKey.keyLabel.toUpperCase();

    switch (key) {
      case '1':
      case '2':
      case '3':
      case '4':
      case '5':
      case '6':
        final answerIndex = int.parse(key) - 1;
        if (answerIndex < gameModel.currentAnswers.length &&
            !gameModel.currentAnswers[answerIndex].isShown) {
          gameModel.showAnswer(answerIndex);
        }
        return true;
      case 'N':
        _nextQuestion(gameModel);
        return true;
      case 'R':
        _confirmReset(gameModel);
        return true;
    }
    return false;
  }
}
