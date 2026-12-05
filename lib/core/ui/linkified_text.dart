import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../util/safe_url.dart';

final _urlPattern = RegExp(r'https?://[^\s<>"\)\]]+', caseSensitive: false);

/// Text, in dem http(s)-Links antippbar sind (z. B. "Quelle: https://…" in
/// Part-DB-Kommentaren). Links öffnen im externen Browser.
class LinkifiedText extends StatefulWidget {
  const LinkifiedText(this.text, {super.key, this.style});

  final String text;
  final TextStyle? style;

  @override
  State<LinkifiedText> createState() => _LinkifiedTextState();
}

class _LinkifiedTextState extends State<LinkifiedText> {
  final _recognizers = <TapGestureRecognizer>[];

  @override
  void dispose() {
    for (final r in _recognizers) {
      r.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();

    final linkStyle = TextStyle(
      color: Theme.of(context).colorScheme.primary,
      decoration: TextDecoration.underline,
    );
    final spans = <TextSpan>[];
    var last = 0;
    for (final m in _urlPattern.allMatches(widget.text)) {
      if (m.start > last) {
        spans.add(TextSpan(text: widget.text.substring(last, m.start)));
      }
      // Satzzeichen am Ende gehören nicht zur URL.
      var url = m.group(0)!;
      var trailing = '';
      while (url.isNotEmpty && '.,;:!?'.contains(url[url.length - 1])) {
        trailing = url[url.length - 1] + trailing;
        url = url.substring(0, url.length - 1);
      }
      final recognizer = TapGestureRecognizer()
        ..onTap = () {
          final safe = parseSafeWebUri(url);
          if (safe != null) {
            launchUrl(safe, mode: LaunchMode.externalApplication);
          }
        };
      _recognizers.add(recognizer);
      spans.add(TextSpan(text: url, style: linkStyle, recognizer: recognizer));
      if (trailing.isNotEmpty) spans.add(TextSpan(text: trailing));
      last = m.end;
    }
    if (last < widget.text.length) {
      spans.add(TextSpan(text: widget.text.substring(last)));
    }

    return Text.rich(
      TextSpan(
        style: widget.style ?? DefaultTextStyle.of(context).style,
        children: spans,
      ),
    );
  }
}
