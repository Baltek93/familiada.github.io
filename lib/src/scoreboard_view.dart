import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'game_model.dart';
import 'theme/app_theme.dart';
import 'theme/starfield.dart';

// Proporcje kolumn: konkurencja | punkty | szyfr | punkty | szyfr.
const _flexName = 5;
const _flexPoints = 2;
const _flexLetter = 2;

/// Tabela wyników na planszy (projektor). Projektowana na stałą szerokość
/// i skalowana do ekranu, więc zmieści się też przy wielu konkurencjach.
class ScoreboardView extends StatelessWidget {
  const ScoreboardView({super.key});

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameModel>();
    final palette = context.palette;
    final theme = Theme.of(context);
    final textColor = palette.boardTitleText ?? theme.colorScheme.onSurface;
    final valueColor = palette.boardText ?? theme.colorScheme.primary;
    final glow = palette.boardGlow == null
        ? null
        : [Shadow(color: palette.boardGlow!, blurRadius: 14)];

    TextStyle display(double size, Color color) => TextStyle(
          fontFamily: palette.starfield ? AppFonts.display : null,
          fontSize: size,
          color: color,
          shadows: glow,
        );

    Widget divider() => Container(
          height: 2,
          margin: const EdgeInsets.symmetric(vertical: 6),
          color: palette.errorBoxBorder,
        );

    return ThemedBackground(
      color: palette.boardBackground,
      // Tło na cały ekran, tabela wyśrodkowana i dopasowana do rozmiaru.
      child: SizedBox.expand(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: FittedBox(
            fit: BoxFit.contain,
            child: SizedBox(
              width: 1600,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('TABELA WYNIKÓW',
                      style: display(64, textColor).copyWith(letterSpacing: 6)),
                  const SizedBox(height: 32),
                  // Nazwy drużyn
                  Row(
                    children: [
                      const Spacer(flex: _flexName),
                      for (final team in game.teams)
                        Expanded(
                          flex: _flexPoints + _flexLetter,
                          child: Text(
                            team.name,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            style: display(40, palette.points),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _Row(
                    name: Text('Konkurencja', style: display(30, textColor)),
                    cells: [
                      for (var i = 0; i < game.teams.length; i++) ...[
                        Text('Punkty', style: display(26, textColor)),
                        Text('Szyfr', style: display(26, textColor)),
                      ],
                    ],
                  ),
                  divider(),
                  for (final competition in game.competitions)
                    _Row(
                      name: Text(competition.name,
                          style: display(38, textColor),
                          overflow: TextOverflow.ellipsis),
                      cells: [
                        for (var team = 0;
                            team < game.teams.length;
                            team++) ...[
                          Text(
                            '${game.competitionPoints(competition, team) ?? '–'}',
                            style: display(44, valueColor),
                          ),
                          _LetterTile(letter: competition.letters[team]),
                        ],
                      ],
                    ),
                  divider(),
                  _Row(
                    name: Text('Suma', style: display(44, palette.points)),
                    cells: [
                      for (var team = 0; team < game.teams.length; team++) ...[
                        Text('${game.scoreTotal(team)}',
                            style: display(52, palette.points)),
                        const SizedBox.shrink(),
                      ],
                    ],
                  ),
                  const SizedBox(height: 24),
                  // Zebrany szyfr każdej drużyny
                  Row(
                    children: [
                      Expanded(
                        flex: _flexName,
                        child: Text('Szyfr', style: display(38, textColor)),
                      ),
                      for (var team = 0; team < game.teams.length; team++)
                        Expanded(
                          flex: _flexPoints + _flexLetter,
                          child: Center(
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              alignment: WrapAlignment.center,
                              children: [
                                for (final c in game.competitions)
                                  if (c.letters[team].isNotEmpty)
                                    _LetterTile(
                                        letter: c.letters[team], size: 64),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.name, required this.cells});

  final Widget name;
  final List<Widget> cells;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(flex: _flexName, child: name),
          for (var i = 0; i < cells.length; i++)
            Expanded(
              flex: i.isEven ? _flexPoints : _flexLetter,
              child: Center(child: cells[i]),
            ),
        ],
      ),
    );
  }
}

/// Litera szyfru w świecącym kafelku. Nowa litera pojawia się z animacją.
class _LetterTile extends StatelessWidget {
  const _LetterTile({required this.letter, this.size = 72});

  final String letter;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 450),
      transitionBuilder: (child, animation) => ScaleTransition(
        scale: CurvedAnimation(parent: animation, curve: Curves.elasticOut),
        child: child,
      ),
      child: letter.isEmpty
          ? SizedBox(key: const ValueKey(''), width: size, height: size)
          : Container(
              key: ValueKey(letter),
              constraints: BoxConstraints(minWidth: size, minHeight: size),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: palette.accent, width: 2),
                color: palette.accent.withValues(alpha: 0.12),
                boxShadow: palette.boardGlow == null
                    ? null
                    : [
                        BoxShadow(
                          color: palette.boardGlow!.withValues(alpha: 0.5),
                          blurRadius: 18,
                        ),
                      ],
              ),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: Text(
                  letter,
                  style: TextStyle(
                    fontFamily: palette.starfield ? AppFonts.display : null,
                    fontSize: size * 0.6,
                    fontWeight: FontWeight.bold,
                    color: palette.points,
                  ),
                ),
              ),
            ),
    );
  }
}
