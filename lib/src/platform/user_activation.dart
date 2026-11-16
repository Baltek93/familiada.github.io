import 'user_activation_stub.dart'
    if (dart.library.js_interop) 'user_activation_web.dart' as impl;

/// Czy użytkownik kliknął już w to okno przeglądarki. Bez tego przeglądarka
/// nie pozwoli odtworzyć dźwięku (autoplay policy). Poza webem zawsze true.
bool hasUserActivation() => impl.hasUserActivation();
