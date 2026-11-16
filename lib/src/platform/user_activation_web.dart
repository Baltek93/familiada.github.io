import 'package:web/web.dart' as web;

bool hasUserActivation() => web.window.navigator.userActivation.hasBeenActive;
