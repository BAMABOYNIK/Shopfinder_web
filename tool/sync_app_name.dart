// Synchronize public app display names using the Dart SDK bundled with Flutter.
// Source of truth: branding/app_name.json.
//
// Change and sync: dart tool/sync_app_name.dart --name "My New App"
// Sync JSON edit:  dart tool/sync_app_name.dart
// Verify:          dart tool/sync_app_name.dart --check
//
// No Python, third-party Dart packages, or Firebase credentials are required.
import 'dart:convert';
import 'dart:io';

final Directory _root = File.fromUri(Platform.script).parent.parent;
final JsonEncoder _json2 = JsonEncoder.withIndent('  ');
final JsonEncoder _json4 = JsonEncoder.withIndent('    ');

File _file(String relative) => File('${_root.path}/$relative');

String _read(String relative) => _file(relative).readAsStringSync();

Map<String, dynamic> _readObject(String relative) {
  final decoded = jsonDecode(_read(relative));
  if (decoded is! Map<String, dynamic>) {
    throw FormatException('$relative must contain a JSON object.');
  }
  return decoded;
}

String _validate(dynamic value) {
  if (value is! String || value.isEmpty || value.trim() != value) {
    throw FormatException('App name must be nonempty with no outer spaces.');
  }
  if (value.runes.length > 60 ||
      value.runes.any((char) => char < 32 || char == 127) ||
      RegExp(r'[<>"\\]').hasMatch(value)) {
    throw FormatException(
      'Use up to 60 characters; avoid quotes, angle brackets, backslashes and control characters.',
    );
  }
  return value;
}

String _xmlEscape(String value) => value
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&apos;');

String _dartString(String value) =>
    "'${value.replaceAll(r'$', r'\$').replaceAll("'", r"\'")}'";

String _replaceExactlyOnce(
  String input,
  RegExp pattern,
  String Function(Match) replacement,
  String label,
) {
  final matches = pattern.allMatches(input).toList();
  if (matches.length != 1) {
    throw FormatException(
      'Expected exactly one $label, found ${matches.length}. Check the source file structure.',
    );
  }
  final match = matches.single;
  return input.replaceRange(match.start, match.end, replacement(match));
}

int _sync(List<String> args) {
  String? suppliedName;
  bool check = false;
  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if (arg == '--name' && i + 1 < args.length) {
      suppliedName = args[++i];
    } else if (arg == '--check') {
      check = true;
    } else {
      throw FormatException(
        'Usage: dart tool/sync_app_name.dart [--name "App Name" | --check]',
      );
    }
  }
  if (check && suppliedName != null) {
    throw FormatException('--check and --name cannot be used together.');
  }

  final config = _readObject('branding/app_name.json');
  final name = _validate(suppliedName ?? config['name']);
  String httpsUrl(String key, {bool originOnly = false}) {
    final value = config[key];
    final uri = value is String ? Uri.tryParse(value) : null;
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty ||
        uri.userInfo.isNotEmpty || uri.hasFragment ||
        (originOnly && (uri.hasQuery || (uri.path.isNotEmpty && uri.path != '/')))) {
      throw FormatException('$key must be an HTTPS ${originOnly ? "origin without path or query" : "URL"}.');
    }
    return originOnly ? uri.origin : uri.toString();
  }

  final appBaseUrl = httpsUrl('appBaseUrl', originOnly: true);
  final webBaseUrl = httpsUrl('webBaseUrl', originOnly: true);
  final legalBaseUrl = httpsUrl('legalBaseUrl', originOnly: true);
  final playStoreUrl = httpsUrl('playStoreUrl');
  final store = Uri.parse(playStoreUrl);
  if (store.host != 'play.google.com' || store.path != '/store/apps/details' ||
      (store.queryParameters['id'] ?? '').isEmpty || store.queryParameters.containsKey('referrer')) {
    throw FormatException('playStoreUrl must be a Google Play app details URL with id and no referrer.');
  }
  final operatorPattern = _validate(config['operatorName']);
  final operatorName = operatorPattern.replaceAll('{name}', name);
  final previousFile = _file('functions/app_branding.json');
  final previousName = previousFile.existsSync()
      ? _validate(_readObject('functions/app_branding.json')['name'])
      : 'ShopFinders';
  final oldNames = <String>{previousName, _xmlEscape(previousName)}.toList()
    ..sort((a, b) => b.length.compareTo(a.length));
  final changed = <String>[];
  final pending = <String, String>{};

  void update(String relative, String newContent) {
    final file = _file(relative);
    final current = file.existsSync() ? file.readAsStringSync() : null;
    if (current == newContent) return;
    changed.add(relative);
    pending[relative] = newContent;
  }

  void edit(String relative, String Function(String) transform) {
    final file = _file(relative);
    if (!file.existsSync()) {
      throw FileSystemException('Expected project file is missing', file.path);
    }
    update(relative, transform(_read(relative)));
  }

  if (suppliedName != null) {
    update('branding/app_name.json', '${_json2.convert({...config, 'name': name})}\n');
  }

  update(
    'lib/app/config/app_branding.dart',
    '// GENERATED by tool/sync_app_name.dart from branding/app_name.json.\n'
        '// Edit the JSON and run: dart tool/sync_app_name.dart\n'
        'abstract final class AppBranding {\n'
        '  static const String name = ${_dartString(name)};\n'
        '  static const String appBaseUrl = ${_dartString(appBaseUrl)};\n'
        '  static const String webBaseUrl = ${_dartString(webBaseUrl)};\n'
        '  static const String webHost = ${_dartString(Uri.parse(webBaseUrl).host)};\n'
        '  static const String legalBaseUrl = ${_dartString(legalBaseUrl)};\n'
        '  static const String appHost = ${_dartString(Uri.parse(appBaseUrl).host)};\n'
        '  static const String legalHost = ${_dartString(Uri.parse(legalBaseUrl).host)};\n'
        '  static const String playStoreUrl = ${_dartString(playStoreUrl)};\n'
        '}\n',
  );
  update('functions/app_branding.json', '${_json2.convert({
    'name': name, 'appBaseUrl': appBaseUrl, 'webBaseUrl': webBaseUrl,
    'playStoreUrl': playStoreUrl,
  })}\n');
  update(
    'web/app_branding.js',
    '/* GENERATED by tool/sync_app_name.dart. */\n'
        'self.APP_BRANDING_NAME = ${jsonEncode(name)};\n',
  );
  edit('web/index.html', (input) {
    final htmlName = _xmlEscape(name);
    var result = _replaceExactlyOnce(
      input,
      RegExp(r'<meta name="description" content="[^"]*">'),
      (_) => '<meta name="description" content="$htmlName - discover nearby shops, products and offers.">',
      'web description',
    );
    result = _replaceExactlyOnce(
      result,
      RegExp(r'<meta name="apple-mobile-web-app-title" content="[^"]*">'),
      (_) => '<meta name="apple-mobile-web-app-title" content="$htmlName">',
      'web Apple title',
    );
    result = _replaceExactlyOnce(
      result,
      RegExp(r'<title>[^<]*</title>'),
      (_) => '<title>$htmlName</title>',
      'web title',
    );
    return _replaceExactlyOnce(
      result,
      RegExp(r'<noscript>[^<]*</noscript>'),
      (_) => '<noscript>$htmlName requires JavaScript to run.</noscript>',
      'web noscript',
    );
  });

  edit('web/manifest.json', (input) {
    final data = jsonDecode(input);
    if (data is! Map<String, dynamic>) {
      throw FormatException('web/manifest.json must contain an object');
    }
    data['name'] = name;
    data['short_name'] = name;
    data['description'] = '$name - discover nearby shops, products and offers.';
    return '${_json4.convert(data)}\n';
  });

  // Generate HTML at sync time so titles, metadata, mailto requests and
  // no-JavaScript clients all receive the configured brand without a flash.
  final tokens = <String, String>{
    '{{APP_NAME_HTML}}': _xmlEscape(name),
    '{{APP_NAME_URI}}': Uri.encodeComponent(name),
    '{{OPERATOR_HTML}}': _xmlEscape(operatorName),
    '{{PLAY_STORE_HTML}}': _xmlEscape(playStoreUrl),
    '{{PLAY_STORE_JSON}}': jsonEncode(playStoreUrl).replaceAll('<', r'\u003c'),
    '{{WEB_APP_JSON}}': jsonEncode(webBaseUrl).replaceAll('<', r'\u003c'),
    '{{WEB_APP_HTML}}': _xmlEscape(webBaseUrl),
  };
  final templateRoot = Directory('${_root.path}/branding/templates');
  if (!templateRoot.existsSync()) {
    throw FileSystemException('Branding templates are missing', templateRoot.path);
  }
  final templates = templateRoot.listSync(recursive: true, followLinks: false)
      .whereType<File>().where((file) => file.path.endsWith('.html')).toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  if (templates.isEmpty) throw FormatException('No HTML branding templates found.');
  for (final template in templates) {
    final relative = template.path.substring(templateRoot.path.length + 1).replaceAll('\\', '/');
    final output = template.readAsStringSync().replaceAllMapped(
      RegExp(r'\{\{[A-Z_]+\}\}'),
      (match) {
        final value = tokens[match[0]];
        if (value == null) throw FormatException('Unknown branding token ${match[0]} in $relative');
        return value;
      },
    );
    update(relative, output);
  }

  // Validate every input before writing any generated file.
  if (!check) {
    for (final entry in pending.entries) {
      final file = _file(entry.key);
      file.parent.createSync(recursive: true);
      file.writeAsStringSync(entry.value);
    }
  }

  if (changed.isNotEmpty) {
    stdout.writeln('${check ? 'OUT OF SYNC' : 'Updated'} ${changed.length} branding files:');
    for (final path in changed) {
      stdout.writeln('  $path');
    }
    return check ? 1 : 0;
  }
  stdout.writeln('App name is already synchronized: $name');
  return 0;
}

void main(List<String> args) {
  try {
    exitCode = _sync(args);
  } on FormatException catch (error) {
    stderr.writeln('Error: ${error.message}');
    exitCode = 2;
  } on FileSystemException catch (error) {
    stderr.writeln('Error: $error');
    exitCode = 2;
  }
}
