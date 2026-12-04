import 'dart:js_interop';

@JS('__qareeHardReset')
external void _hardReset();

void hardResetApp() => _hardReset();
