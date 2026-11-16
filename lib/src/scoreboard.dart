/// Co pokazuje plansza na projektorze.
enum BoardMode { game, scoreboard }

/// Jeden wiersz tabeli wyników: konkurencja z punktami i literami szyfru
/// każdej drużyny.
class Competition {
  Competition({
    required this.id,
    required this.name,
    this.fromFamiliada = false,
    List<int?>? points,
    List<String>? letters,
  })  : points = points ?? [null, null],
        letters = letters ?? ['', ''];

  /// Wiersz Familiady — trzyma kopię punktów z gry (przetrwa restart).
  factory Competition.familiada() => Competition(
        id: 'familiada',
        name: 'Familiada',
        fromFamiliada: true,
        points: [0, 0],
      );

  final String id;
  String name;
  final bool fromFamiliada;

  /// Punkty drużyn (null = jeszcze nie wpisane). Dla Familiady — kopia z gry.
  final List<int?> points;

  /// Litery szyfru drużyn ('' = brak).
  final List<String> letters;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'fromFamiliada': fromFamiliada,
        'points': points,
        'letters': letters,
      };

  factory Competition.fromJson(Map<String, dynamic> json) => Competition(
        id: json['id'] as String,
        name: json['name'] as String,
        fromFamiliada: json['fromFamiliada'] as bool? ?? false,
        points: (json['points'] as List).map((p) => p as int?).toList(),
        letters: (json['letters'] as List).map((l) => l as String).toList(),
      );
}
