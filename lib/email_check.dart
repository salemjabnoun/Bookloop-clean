import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Result of checking an address before an account is created. Runs on the
/// device: the domain (never the full address) is looked up over DNS-over-HTTPS.
class EmailCheck {
  final bool ok;
  final String? reason; // shown to the student when !ok
  final String? suggestion; // e.g. "name@gmail.com" for "name@gmial.com"
  final bool verified; // false when DNS could not be reached

  const EmailCheck(this.ok, {this.reason, this.suggestion, this.verified = true});

}

final _syntax = RegExp(
  r"^[A-Za-z0-9!#$%&'*+/=?^_`{|}~-]+(\.[A-Za-z0-9!#$%&'*+/=?^_`{|}~-]+)*"
  r'@([A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?\.)+[A-Za-z]{2,24}$',
);

const _popular = [
  'gmail.com',
  'yahoo.com',
  'yahoo.fr',
  'hotmail.com',
  'hotmail.fr',
  'outlook.com',
  'outlook.fr',
  'live.com',
  'icloud.com',
  'proton.me',
  'protonmail.com',
];

/// Cache DNS answers for an hour so typing doesn't hammer the resolver.
final _cache = <String, (DateTime, EmailCheck)>{};

/// Syntax only (no network). Returns a reason when invalid.
String? syntaxProblem(String email) {
  final e = email.trim();
  if (e.isEmpty) return 'Enter your email address.';
  if (!e.contains('@')) return 'An email needs an “@”, e.g. name@gmail.com.';
  final parts = e.split('@');
  if (parts.length != 2) return 'An email has exactly one “@”.';
  if (parts[0].isEmpty) return 'Add the part before the “@”.';
  if (parts[1].isEmpty) return 'Add the domain after the “@”, e.g. gmail.com.';
  if (!parts[1].contains('.')) return '“${parts[1]}” is not a full domain. Did you mean ${parts[1]}.com?';
  if (e.length > 254 || !_syntax.hasMatch(e)) return 'This does not look like an email. Example: name@gmail.com';
  return null;
}

String? _typo(String domain) {
  if (_popular.contains(domain)) return null;
  String? best;
  var bestD = 3;
  for (final p in _popular) {
    final d = _levenshtein(domain, p);
    if (d < bestD) {
      bestD = d;
      best = p;
    }
  }
  return bestD <= 2 ? best : null;
}

Future<EmailCheck> checkEmail(String email) async {
  final problem = syntaxProblem(email);
  if (problem != null) return EmailCheck(false, reason: problem);

  final e = email.trim();
  final local = e.split('@')[0];
  final domain = e.split('@')[1].toLowerCase();
  final typo = _typo(domain);

  final cached = _cache[domain];
  if (cached != null && DateTime.now().difference(cached.$1) < const Duration(hours: 1)) {
    return _withSuggestion(cached.$2, typo, local);
  }

  final result = await _dnsCheck(domain);
  if (result.verified) _cache[domain] = (DateTime.now(), result);
  return _withSuggestion(result, typo, local);
}

EmailCheck _withSuggestion(EmailCheck r, String? typo, String local) {
  if (typo == null) return r;
  final suggestion = '$local@$typo';
  if (!r.ok) {
    return EmailCheck(false, reason: '${r.reason} Did you mean $suggestion?', suggestion: suggestion);
  }
  // The domain exists but is one letter away from a big provider: let the
  // student continue, but show the suggestion.
  return EmailCheck(true, suggestion: suggestion, verified: r.verified);
}

/// Looks up MX records (falling back to A/AAAA, which RFC 5321 allows as an
/// implicit mail server) using DNS-over-HTTPS. Only the domain is sent.
Future<EmailCheck> _dnsCheck(String domain) async {
  const resolvers = ['https://dns.google/resolve', 'https://cloudflare-dns.com/dns-query'];
  for (final base in resolvers) {
    try {
      final mx = await _query(base, domain, 'MX');
      if (mx == null) continue; // resolver failed, try the next one
      final (status, answers) = mx;
      if (status == 3) {
        return EmailCheck(false, reason: 'The domain “@$domain” does not exist. Check the spelling.');
      }
      final mxAnswers = answers.where((a) => a['type'] == 15).toList();
      if (mxAnswers.isNotEmpty) {
        final nullMx = mxAnswers.length == 1 && (mxAnswers.first['data'] as String).trim().endsWith(' .');
        if (nullMx) return EmailCheck(false, reason: '“@$domain” does not accept email.');
        return const EmailCheck(true);
      }
      for (final type in ['A', 'AAAA']) {
        final r = await _query(base, domain, type);
        if (r != null && r.$2.any((a) => a['type'] == (type == 'A' ? 1 : 28))) return const EmailCheck(true);
      }
      return EmailCheck(false, reason: '“@$domain” has no mail server, so nothing could reach you there.');
    } catch (_) {
      continue;
    }
  }
  // Offline: we cannot prove the domain wrong, so don't block the student.
  return const EmailCheck(true, verified: false);
}

Future<(int, List<Map<String, dynamic>>)?> _query(String base, String domain, String type) async {
  final uri = Uri.parse(base).replace(queryParameters: {'name': domain, 'type': type});
  final res = await http
      .get(uri, headers: {'accept': 'application/dns-json'})
      .timeout(const Duration(seconds: 4));
  if (res.statusCode != 200) return null;
  final body = jsonDecode(res.body) as Map<String, dynamic>;
  final status = body['Status'] as int? ?? 2;
  if (status != 0 && status != 3) return null; // SERVFAIL etc.
  final answers = (body['Answer'] as List? ?? const []).cast<Map<String, dynamic>>();
  return (status, answers);
}

int _levenshtein(String a, String b) {
  final prev = List<int>.generate(b.length + 1, (i) => i);
  final cur = List<int>.filled(b.length + 1, 0);
  for (var i = 1; i <= a.length; i++) {
    cur[0] = i;
    for (var j = 1; j <= b.length; j++) {
      final cost = a[i - 1] == b[j - 1] ? 0 : 1;
      cur[j] = [prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + cost].reduce((x, y) => x < y ? x : y);
    }
    prev.setAll(0, cur);
  }
  return prev[b.length];
}
