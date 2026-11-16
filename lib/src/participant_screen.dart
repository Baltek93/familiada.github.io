import 'package:familiada/src/game_model.dart';
import 'package:familiada/src/teams_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'intro_video.dart';
import 'scoreboard.dart';
import 'scoreboard_view.dart';
import 'theme/app_theme.dart';
import 'theme/starfield.dart';

class ParticipantScreen extends StatefulWidget {
  /// Plansza tylko do wyświetlania (okno na projektor) — sterowanie jest
  /// na ekranie prowadzącego.
  final bool readOnly;

  ParticipantScreen({this.readOnly = false});

  @override
  _ParticipantScreenState createState() => _ParticipantScreenState();
}

class _ParticipantScreenState extends State<ParticipantScreen> {
  GameModel? gameModel;

  /// Poprzedni stan filmiku — do wykrycia startu i końca.
  bool _videoWasPlaying = false;

  @override
  void initState() {
    super.initState();
    if (!widget.readOnly) {
      ServicesBinding.instance.keyboard.addHandler(_onKey);
    }
    // Na planszy (okno na projektor) dżingiel gra po filmiku na start,
    // a nie od razu po otwarciu okna.
    if (!widget.readOnly) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        gameModel?.runIntro();
      });
    }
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
        this.gameModel = gameModel;
        _onVideoStateChanged(gameModel);
        if (gameModel.introVideoPlaying) {
          return Scaffold(
            backgroundColor: Colors.black,
            body: IntroVideo(
              asset: GameModel.introVideoAsset,
              onFinished: gameModel.stopIntroVideo,
            ),
          );
        }
        if (gameModel.boardMode == BoardMode.scoreboard) {
          return const Scaffold(body: ScoreboardView());
        }
        final palette = context.palette;
        final glow = palette.boardGlow == null
            ? null
            : [Shadow(color: palette.boardGlow!, blurRadius: 14)];
        final answerTextStyle = Theme.of(context)
            .textTheme
            .headlineLarge
            ?.copyWith(
              color: palette.boardText ?? Theme.of(context).colorScheme.primary,
              shadows: glow,
            );

        return Scaffold(
          backgroundColor: palette.boardBackground,
          appBar: widget.readOnly
              ? null
              : AppBar(
                  title: null,
                  actions: [
                    IconButton(
                      icon: const Icon(Icons.movie),
                      tooltip: 'Odtwórz filmik na start',
                      onPressed: gameModel.startIntroVideo,
                    ),
                  ],
                  leading: BackButton(
                    onPressed: () {
                      gameModel.reset();
                      Navigator.pop(context);
                    },
                  ),
                ),
          body: ThemedBackground(
            color: palette.boardBackground,
            child: gameModel.isFinishedFirstStage
                ? summaryScreen(gameModel, context)
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TeamWidget(
                        team: gameModel.teams[0],
                        game: gameModel,
                        readOnly: widget.readOnly,
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(
                              left: 16, right: 16, bottom: 16),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              // Przewija zamiast nachodzić, gdy okno jest małe.
                              Flexible(
                                child: SingleChildScrollView(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.max,
                                    children: [
                                      GestureDetector(
                                        onTap: widget.readOnly
                                            ? null
                                            : () =>
                                                gameModel.showCurrentQuestion(),
                                        child: Text(
                                          gameModel.currentQuestion
                                                  .isShownQuestion
                                              ? '${gameModel.currentQuestion.questionTitle}'
                                              : questionHideText(gameModel
                                                  .currentQuestion
                                                  .questionTitle
                                                  .length),
                                          style: Theme.of(context)
                                              .textTheme
                                              .headlineMedium
                                              ?.copyWith(
                                                  color:
                                                      palette.boardTitleText),
                                          textAlign: TextAlign.center,
                                        ),
                                      ),
                                      SizedBox(height: 20),
                                      ...gameModel.currentAnswers
                                          .map((answer) => Padding(
                                                padding: const EdgeInsets.only(
                                                    top: 32),
                                                child: GestureDetector(
                                                  onTap: widget.readOnly
                                                      ? null
                                                      : () {
                                                          gameModel.showAnswer(
                                                              gameModel
                                                                  .currentAnswers
                                                                  .indexOf(
                                                                      answer));
                                                        },
                                                  child: Row(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .spaceBetween,
                                                    children: [
                                                      Expanded(
                                                        child: Row(
                                                          children: [
                                                            Text(
                                                              (gameModel.currentAnswers
                                                                              .indexOf(answer) +
                                                                          1)
                                                                      .toString() +
                                                                  ". ",
                                                              style:
                                                                  answerTextStyle,
                                                            ),
                                                            // Przycina kropki/długie odpowiedzi
                                                            // zamiast wychodzić poza ekran.
                                                            Flexible(
                                                              child: Text(
                                                                  answer.isShown ==
                                                                          true
                                                                      ? answer
                                                                          .name
                                                                      : anwerHideText,
                                                                  maxLines: 1,
                                                                  softWrap:
                                                                      false,
                                                                  overflow:
                                                                      TextOverflow
                                                                          .clip,
                                                                  style:
                                                                      answerTextStyle),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                      Text(
                                                        answer.isShown == true
                                                            ? answer.points
                                                                .toString()
                                                            : anwerHidePointText,
                                                        style: answerTextStyle,
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ))
                                          .toList(),
                                      SizedBox(height: 48),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.end,
                                        children: [
                                          Text(
                                            "Suma     " +
                                                gameModel
                                                    .actualPointsQuestionShown()
                                                    .toString(),
                                            style: answerTextStyle,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              if (!widget.readOnly)
                                Row(children: [
                                  Text("Mnoznik"),
                                  ElevatedButton(
                                    child: Text("-"),
                                    onPressed: () {
                                      gameModel.updateMultipler(-1);
                                    },
                                  ),
                                  Text(gameModel.multiplier.toString()),
                                  ElevatedButton(
                                    child: Text("+"),
                                    onPressed: () {
                                      gameModel.updateMultipler(1);
                                    },
                                  ),
                                ]),
                            ],
                          ),
                        ),
                      ),
                      TeamWidget(
                        team: gameModel.teams[1],
                        game: gameModel,
                        readOnly: widget.readOnly,
                      ),
                    ],
                  ),
          ),
        );
      },
    );
  }

  /// Start filmiku wycisza bieżący dźwięk; koniec filmiku odpala dżingiel.
  void _onVideoStateChanged(GameModel gameModel) {
    final playing = gameModel.introVideoPlaying;
    if (playing == _videoWasPlaying) return;
    _videoWasPlaying = playing;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (playing) {
        gameModel.stopSound();
      } else {
        gameModel.playSound('assets/audio/intro.mp3');
      }
    });
  }

  Widget summaryScreen(GameModel gameModel, BuildContext context) {
    var winTeam = gameModel.winTeam();
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            "Wygrała druzyna ${winTeam.name}\nSuma punktów wyniosła: ${winTeam.points}",
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(color: context.palette.boardTitleText),
          ),
          // SizedBox(
          //   height: 20,
          // ),
        ],
      ),
    );
  }

  bool _onKey(
    KeyEvent event,
  ) {
    final key = event.logicalKey.keyLabel;

    if (event is KeyDownEvent) {
      print("Key down: $key");
    } else if (event is KeyUpEvent) {
      if (key == "0") {
        gameModel?.showCurrentQuestion();
      }
      if (key == "1") {
        gameModel?.showAnswer(0);
      }
      if (key == "2") {
        gameModel?.showAnswer(1);
      }
      if (key == "3") {
        gameModel?.showAnswer(2);
      }
      if (key == "4") {
        gameModel?.showAnswer(3);
      }
      if (key == "5") {
        gameModel?.showAnswer(4);
      }
      if (key == "6") {
        gameModel?.showAnswer(5);
      }
      if (key == "7") {
        gameModel?.showAnswer(6);
      }
      if (key == "8") {
        gameModel?.showAnswer(7);
      }
      print("Key up: $key");
    } else if (event is KeyRepeatEvent) {
      print("Key repeat: $key");
    }

    return false;
  }
}

String anwerHideText =
    "........................................................ ";
String anwerHidePointText = " __";

String questionHideText(int lenght) {
  String a = "";
  for (var i = 0; i < lenght; i++) {
    a += ".";
  }
  a += a;
  return a;
}
