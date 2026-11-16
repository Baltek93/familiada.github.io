import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'game_model.dart';
import 'platform/file_io.dart';
import 'scoreboard.dart';
import 'scoreboard_store.dart';
import 'theme/app_theme.dart';

/// Edycja tabeli wyników na ekranie prowadzącego. Każda zmiana od razu
/// pojawia się na planszy.
class ScoreboardEditor extends StatefulWidget {
  const ScoreboardEditor({super.key});

  @override
  State<ScoreboardEditor> createState() => _ScoreboardEditorState();
}

class _ScoreboardEditorState extends State<ScoreboardEditor> {
  final _controllers = <String, TextEditingController>{};
  final _focusNodes = <String, FocusNode>{};

  /// Pole tekstowe powiązane z wartością w modelu. Tekst z modelu jest
  /// wpisywany tylko wtedy, gdy pole nie jest akurat edytowane.
  TextEditingController _field(String key, String value) {
    final controller =
        _controllers.putIfAbsent(key, () => TextEditingController(text: value));
    final focus = _focusNodes.putIfAbsent(key, FocusNode.new);
    if (!focus.hasFocus && controller.text != value) controller.text = value;
    return controller;
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    for (final f in _focusNodes.values) {
      f.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameModel>();
    final palette = context.palette;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Nazwy drużyn',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: palette.accent)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    for (var i = 0; i < game.teams.length; i++) ...[
                      if (i > 0) const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _field('team$i', game.teams[i].name),
                          focusNode: _focusNodes['team$i'],
                          decoration: InputDecoration(
                            labelText: 'Drużyna ${i + 1}',
                            border: const OutlineInputBorder(),
                          ),
                          onChanged: (v) => game.renameTeam(i, v),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Konkurencje',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: palette.accent)),
                const SizedBox(height: 8),
                _header(game, palette),
                const Divider(),
                for (final competition in game.competitions)
                  _competitionRow(game, competition, palette),
                const Divider(),
                _totalsRow(game, palette),
                const SizedBox(height: 12),
                Row(
                  children: [
                    FilledButton.icon(
                      onPressed: game.addCompetition,
                      icon: const Icon(Icons.add),
                      label: const Text('Dodaj konkurencję'),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () => _confirmClear(game),
                      icon: const Icon(Icons.delete_sweep),
                      label: const Text('Wyczyść tabelę'),
                      style:
                          TextButton.styleFrom(foregroundColor: palette.danger),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        _saveCard(game, palette),
      ],
    );
  }

  /// Gdzie zapisują się wyniki + eksport/import pliku.
  Widget _saveCard(GameModel game, FamiliadaPalette palette) {
    final toFile = ScoreboardStore.current?.savesToFile ?? false;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Zapis wyników',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: palette.accent)),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(toFile ? Icons.save : Icons.warning_amber,
                    size: 18,
                    color: toFile ? palette.revealed : palette.hidden),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    toFile
                        ? 'Każda zmiana zapisuje się do pliku wyniki/wyniki.json '
                            '(i wyniki.csv do Excela) w folderze gry.'
                        : 'Zapis tylko w tej przeglądarce. Uruchom grę przez '
                            'Familiada.command, żeby wyniki zapisywały się do pliku.',
                    style: TextStyle(
                        color: toFile ? palette.revealed : palette.hidden),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => downloadTextFile(
                    'wyniki.csv',
                    game.scoreboardCsv(),
                    'text/csv;charset=utf-8',
                  ),
                  icon: const Icon(Icons.table_view),
                  label: const Text('Eksport do Excela (CSV)'),
                ),
                OutlinedButton.icon(
                  onPressed: () => downloadTextFile(
                    'wyniki.json',
                    const JsonEncoder.withIndent('  ')
                        .convert(game.scoreboardToJson()),
                    'application/json',
                  ),
                  icon: const Icon(Icons.download),
                  label: const Text('Kopia zapasowa (JSON)'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _import(game),
                  icon: const Icon(Icons.upload_file),
                  label: const Text('Wczytaj kopię'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _import(GameModel game) async {
    final text = await pickTextFile(accept: '.json');
    if (text == null || !mounted) return;
    Map<String, dynamic> json;
    try {
      json = jsonDecode(text) as Map<String, dynamic>;
      if (json['competitions'] is! List) throw const FormatException();
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('To nie jest plik z wynikami Familiady.')));
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Wczytać kopię?'),
        content: const Text(
            'Obecna tabela i nazwy drużyn zostaną zastąpione danymi z pliku.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Anuluj'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Wczytaj'),
          ),
        ],
      ),
    );
    if (ok == true) game.applyScoreboardJson(json);
  }

  Widget _header(GameModel game, FamiliadaPalette palette) {
    final style = TextStyle(
        color: palette.mutedText, fontWeight: FontWeight.w600, fontSize: 13);
    return Row(
      children: [
        Expanded(flex: 4, child: Text('Konkurencja', style: style)),
        for (final team in game.teams) ...[
          Expanded(
            flex: 2,
            child: Text('${team.name}\npunkty',
                style: style, overflow: TextOverflow.ellipsis, maxLines: 2),
          ),
          Expanded(flex: 2, child: Text('\nszyfr', style: style)),
        ],
        const SizedBox(width: 48),
      ],
    );
  }

  Widget _competitionRow(
      GameModel game, Competition competition, FamiliadaPalette palette) {
    final id = competition.id;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: competition.fromFamiliada
                ? Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(competition.name,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold)),
                  )
                : _input(
                    key: '$id/name',
                    value: competition.name,
                    hint: 'Nazwa',
                    onChanged: (v) => game.renameCompetition(id, v),
                  ),
          ),
          for (var team = 0; team < game.teams.length; team++) ...[
            Expanded(
              flex: 2,
              child: competition.fromFamiliada
                  ? Tooltip(
                      message: 'Punkty z gry — liczą się same',
                      child: Text(
                        '${game.competitionPoints(competition, team) ?? 0}',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: palette.points),
                      ),
                    )
                  : _input(
                      key: '$id/p$team',
                      value: competition.points[team]?.toString() ?? '',
                      hint: 'pkt',
                      number: true,
                      onChanged: (v) => game.setCompetitionPoints(
                          id, team, int.tryParse(v.trim())),
                    ),
            ),
            Expanded(
              flex: 2,
              child: _input(
                key: '$id/l$team',
                value: competition.letters[team],
                hint: 'litera',
                maxLength: 3,
                onChanged: (v) => game.setCompetitionLetter(id, team, v.trim()),
              ),
            ),
          ],
          SizedBox(
            width: 48,
            child: competition.fromFamiliada
                ? null
                : IconButton(
                    tooltip: 'Usuń konkurencję',
                    icon: Icon(Icons.close, color: palette.danger),
                    onPressed: () => game.removeCompetition(id),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _totalsRow(GameModel game, FamiliadaPalette palette) {
    final style = TextStyle(
        fontSize: 18, fontWeight: FontWeight.bold, color: palette.points);
    return Row(
      children: [
        Expanded(flex: 4, child: Text('Suma / szyfr', style: style)),
        for (var team = 0; team < game.teams.length; team++) ...[
          Expanded(
            flex: 2,
            child: Text('${game.scoreTotal(team)}',
                textAlign: TextAlign.center, style: style),
          ),
          Expanded(
            flex: 2,
            child: Text(game.cipher(team),
                textAlign: TextAlign.center,
                style: style.copyWith(letterSpacing: 3)),
          ),
        ],
        const SizedBox(width: 48),
      ],
    );
  }

  Widget _input({
    required String key,
    required String value,
    required String hint,
    required ValueChanged<String> onChanged,
    bool number = false,
    int? maxLength,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: TextField(
        controller: _field(key, value),
        focusNode: _focusNodes[key],
        textAlign:
            number || maxLength != null ? TextAlign.center : TextAlign.start,
        keyboardType: number ? TextInputType.number : TextInputType.text,
        inputFormatters: [
          if (number) FilteringTextInputFormatter.allow(RegExp(r'^-?\d*')),
          if (maxLength != null) LengthLimitingTextInputFormatter(maxLength),
          if (maxLength != null) const _UpperCaseFormatter(),
        ],
        textCapitalization: maxLength != null
            ? TextCapitalization.characters
            : TextCapitalization.sentences,
        decoration: InputDecoration(
          isDense: true,
          hintText: hint,
          border: const OutlineInputBorder(),
        ),
        onChanged: onChanged,
      ),
    );
  }

  Future<void> _confirmClear(GameModel game) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Wyczyścić tabelę?'),
        content: const Text(
            'Usunie wszystkie konkurencje poza Familiadą oraz wszystkie '
            'wpisane litery szyfru. Nazwy drużyn i punkty z Familiady zostają.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Anuluj'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Wyczyść'),
          ),
        ],
      ),
    );
    if (ok == true) game.clearScoreboard();
  }
}

/// Litery szyfru od razu wielkie, już podczas pisania.
class _UpperCaseFormatter extends TextInputFormatter {
  const _UpperCaseFormatter();

  @override
  TextEditingValue formatEditUpdate(
          TextEditingValue oldValue, TextEditingValue newValue) =>
      newValue.copyWith(text: newValue.text.toUpperCase());
}
