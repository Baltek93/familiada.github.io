import 'file_io_stub.dart' if (dart.library.js_interop) 'file_io_web.dart'
    as impl;

/// Pobiera plik tekstowy w przeglądarce (np. eksport wyników).
/// Zwraca false, gdy platforma tego nie wspiera.
bool downloadTextFile(String fileName, String content, String mimeType) =>
    impl.downloadTextFile(fileName, content, mimeType);

/// Okno wyboru pliku; zwraca jego treść albo null (anulowano / brak wsparcia).
Future<String?> pickTextFile({String accept = '.json'}) =>
    impl.pickTextFile(accept: accept);
