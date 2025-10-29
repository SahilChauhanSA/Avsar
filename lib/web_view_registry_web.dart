import 'dart:js_interop' show JS, JSAny;

import 'package:web/web.dart' as web;

@JS('window')
external dynamic get _window;

@JS('customElements.define')
external void defineCustomElement(String tag, dynamic element);

void registerRecaptchaContainer() {
  final container = web.document.createElement('div');
  container.id = 'recaptcha-container';

  // This doesn't require platformViewRegistry
  web.document.body?.append(container as JSAny);
}
