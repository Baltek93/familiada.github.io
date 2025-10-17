import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'game_model.dart';

class HostScreen extends StatefulWidget {
  @override
  _HostScreenState createState() => _HostScreenState();
}

class _HostScreenState extends State<HostScreen> {
  @override
  void initState() {
    super.initState();
    // Dodaj obsługę klawiatury dla ekranu prowadzącego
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Informacje o pytaniu
          Card(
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
                        ? 'Status: Pytanie widoczne dla uczestników'
                        : 'Status: Pytanie ukryte',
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

          const SizedBox(height: 20),

          // Lista odpowiedzi
          const Text(
            'Odpowiedzi:',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 12),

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
                          color:
                              answer.isShown ? Colors.white : Colors.grey[600],
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    title: Text(
                      answer.name,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w500,
                        decoration: answer.isShown ? null : TextDecoration.none,
                      ),
                    ),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: answer.isShown ? Colors.green : Colors.grey[300],
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        '${answer.points} pkt',
                        style: TextStyle(
                          color:
                              answer.isShown ? Colors.white : Colors.grey[600],
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    tileColor: answer.isShown ? Colors.green[50] : null,
                  ),
                );
              },
            ),
          ),

          // Informacje o punktach i drużynach
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Status gry:',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildTeamInfo(gameModel.teams[0]),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.blue[100],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Mnożnik: x${gameModel.multiplier}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.blue[800],
                          ),
                        ),
                      ),
                      _buildTeamInfo(gameModel.teams[1]),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Punkty za to pytanie: ${gameModel.actualPointsQuestionShown()}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: Colors.deepPurple,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Panel sterowania
          Card(
            color: Colors.deepPurple[50],
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Panel sterowania:',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.deepPurple,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ElevatedButton.icon(
                        onPressed: () => gameModel.showCurrentQuestion(),
                        icon: const Icon(Icons.visibility, size: 16),
                        label: const Text('Pokaż pytanie (Spacja)'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              gameModel.currentQuestion.isShownQuestion
                                  ? Colors.green
                                  : Colors.orange,
                          foregroundColor: Colors.white,
                        ),
                      ),
                      ElevatedButton.icon(
                        onPressed: gameModel.currentQuestionIndex <
                                gameModel.questions.length - 1
                            ? () => gameModel.nextQuestion(gameModel.teams[0])
                            : null,
                        icon: const Icon(Icons.skip_next, size: 16),
                        label: const Text('Następne pytanie (N)'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                        ),
                      ),
                      ElevatedButton.icon(
                        onPressed: () => gameModel.reset(),
                        icon: const Icon(Icons.refresh, size: 16),
                        label: const Text('Reset gry (R)'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Skróty klawiszowe: Spacja - pokaż pytanie, 1-6 - pokaż odpowiedź, N - następne pytanie, R - reset',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTeamInfo(TeamModel team) {
    return Column(
      children: [
        Text(
          team.name,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          '${team.points} pkt',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.green[700],
          ),
        ),
        if (team.errorsForQuestion > 0)
          Text(
            'Błędy: ${team.errorsForQuestion}',
            style: const TextStyle(
              fontSize: 14,
              color: Colors.red,
              fontWeight: FontWeight.w500,
            ),
          ),
      ],
    );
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
              ...gameModel.teams
                  .map((team) => Padding(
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
                      ))
                  .toList(),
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
    if (event is KeyDownEvent) {
      final gameModel = Provider.of<GameModel>(context, listen: false);
      final key = event.logicalKey.keyLabel;

      // Skróty klawiszowe dla prowadzącego
      switch (key) {
        case 'Space': // Pokaż pytanie
          gameModel.showCurrentQuestion();
          return true;
        case '1':
        case '2':
        case '3':
        case '4':
        case '5':
        case '6':
          final answerIndex = int.parse(key) - 1;
          if (answerIndex < gameModel.currentAnswers.length) {
            gameModel.showAnswer(answerIndex);
          }
          return true;
        case 'n':
        case 'N': // Następne pytanie
          if (gameModel.currentQuestionIndex < gameModel.questions.length - 1) {
            gameModel.nextQuestion(
                gameModel.teams[0]); // Przekazujemy dowolną drużynę
          }
          return true;
        case 'r':
        case 'R': // Reset gry
          gameModel.reset();
          return true;
      }
    }
    return false;
  }
}
