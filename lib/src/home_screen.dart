import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'add_question_screen.dart';
import 'game_model.dart';
import 'host_screen.dart';
import 'participant_screen.dart';
import 'question_list_screen.dart';
import 'scoreboard.dart';
import 'sync/sync_channel.dart';
import 'theme/app_theme.dart';
import 'theme/starfield.dart';
import 'theme/theme_controller.dart';

/// Przeglądarka zablokowała okno planszy — drugie kliknięcie (nowy gest
/// użytkownika) zwykle przechodzi przez blokadę wyskakujących okien.
void _showBoardBlockedDialog(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Przeglądarka zablokowała okno planszy'),
      content: const Text(
        'Kliknij „Otwórz planszę”. Jeśli to nie pomoże, zezwól na wyskakujące '
        'okna dla tej strony (ikona w pasku adresu) albo otwórz ręcznie '
        'ten sam adres z końcówką #/board.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Zamknij'),
        ),
        FilledButton(
          onPressed: () {
            if (openBoardWindow()) Navigator.pop(dialogContext);
          },
          child: const Text('Otwórz planszę'),
        ),
      ],
    ),
  );
}

class HomeScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final icons = context.icons;
    final themes = context.watch<ThemeController>();
    final size = MediaQuery.of(context).size;

    void push(Widget screen) => Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => screen),
        );

    return Stack(
      children: <Widget>[
        if (palette.homeBackgroundImage != null)
          Image.asset(
            palette.homeBackgroundImage!,
            height: size.height,
            width: size.width,
            fit: BoxFit.cover,
          )
        else
          SizedBox(
            height: size.height,
            width: size.width,
            child: const Starfield(),
          ),
        Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0.0,
            actions: [
              TextButton.icon(
                onPressed: themes.toggle,
                icon: Icon(icons.theme, color: Colors.white),
                label: Text(
                  'Motyw: ${themes.theme.label}',
                  style: const TextStyle(color: Colors.white),
                ),
              ),
              IconButton(
                icon: Icon(icons.add, color: Colors.white),
                onPressed: () => push(AddQuestionScreen()),
                tooltip: 'Dodaj pytanie',
              ),
            ],
          ),
          body: Center(
            child: SingleChildScrollView(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (palette.starfield) const _CosmicTitle(),
                  // Instrukcja gry na dwóch oknach
                  Card(
                    color: palette.homeCard,
                    margin: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(icons.info, color: palette.accent),
                              SizedBox(width: 8),
                              Text(
                                'Gra na dwóch oknach:',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: palette.accent,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 12),
                          Text(
                              '1. Kliknij "Uruchom grę (oba ekrany)" — plansza otworzy się w nowym oknie.'),
                          SizedBox(height: 8),
                          Text(
                              '2. Przeciągnij okno planszy na projektor i włącz pełny ekran.'),
                          SizedBox(height: 8),
                          Text(
                              '3. Prowadź grę z tego okna (ekran prowadzącego).'),
                          SizedBox(height: 8),
                          Row(
                            children: [
                              Icon(icons.success,
                                  size: 18, color: palette.points),
                              SizedBox(width: 6),
                              Text(
                                'Okna synchronizują się same — bez internetu i bez serwera.',
                                style: TextStyle(
                                  color: palette.points,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: 20),
                  _MenuButton(
                    label: 'Uruchom grę (oba ekrany)',
                    icon: icons.menuPlay,
                    background: palette.menuPlay,
                    large: true,
                    onPressed: () {
                      // Plansza w nowym oknie (na projektor), a w tym oknie
                      // ekran prowadzącego. Okna synchronizuje GameSync.
                      context.read<GameModel>().showOnBoard(BoardMode.game);
                      final opened = openBoardWindow();
                      push(HostScreen());
                      if (!opened && kIsWeb) _showBoardBlockedDialog(context);
                    },
                  ),
                  SizedBox(height: 20),
                  _MenuButton(
                    label: 'Tabela wyników',
                    icon: icons.menuScoreboard,
                    background: palette.menuScoreboard,
                    onPressed: () {
                      // Plansza z tabelą w nowym oknie, tu edytor tabeli
                      // (ekran prowadzącego w trybie tabeli).
                      context
                          .read<GameModel>()
                          .showOnBoard(BoardMode.scoreboard);
                      final opened = openBoardWindow();
                      push(HostScreen());
                      if (!opened && kIsWeb) _showBoardBlockedDialog(context);
                    },
                  ),
                  SizedBox(height: 20),
                  _MenuButton(
                    label: 'Tylko ekran uczestników',
                    icon: icons.menuBoard,
                    background: palette.menuBoard,
                    onPressed: () {
                      context.read<GameModel>().showOnBoard(BoardMode.game);
                      push(ParticipantScreen());
                    },
                  ),
                  SizedBox(height: 20),
                  _MenuButton(
                    label: 'Tylko ekran prowadzącego',
                    icon: icons.menuHost,
                    background: palette.menuHost,
                    onPressed: () => push(HostScreen()),
                  ),
                  SizedBox(height: 20),
                  _MenuButton(
                    label: 'Dodaj nowe pytanie',
                    icon: icons.menuAdd,
                    background: palette.menuAdd,
                    onPressed: () => push(AddQuestionScreen()),
                  ),
                  SizedBox(height: 20),
                  _MenuButton(
                    label: 'Przeglądaj pytania',
                    icon: icons.menuList,
                    background: palette.menuList,
                    onPressed: () => push(QuestionListScreen()),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MenuButton extends StatelessWidget {
  const _MenuButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.background,
    this.large = false,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData? icon;
  final Color? background;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final style = ElevatedButton.styleFrom(
      backgroundColor: background,
      foregroundColor:
          background == null ? null : context.palette.menuForeground,
      padding:
          large ? EdgeInsets.symmetric(horizontal: 24, vertical: 12) : null,
    );
    return Padding(
      padding: const EdgeInsets.only(right: 20.0),
      child: icon == null
          ? ElevatedButton(
              onPressed: onPressed, style: style, child: Text(label))
          : ElevatedButton.icon(
              onPressed: onPressed,
              style: style,
              icon: Icon(icon),
              label: Text(label),
            ),
    );
  }
}

/// Neonowy tytuł nad menu (motyw kosmiczny).
class _CosmicTitle extends StatelessWidget {
  const _CosmicTitle();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        'FAMILIADA',
        style: TextStyle(
          fontFamily: AppFonts.display,
          fontSize: 64,
          letterSpacing: 8,
          color: CosmicColors.text,
          shadows: [
            Shadow(color: CosmicColors.violet, blurRadius: 24),
            Shadow(color: CosmicColors.cyan, blurRadius: 8),
          ],
        ),
      ),
    );
  }
}
