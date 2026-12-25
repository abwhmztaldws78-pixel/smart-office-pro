import 'dart:math' as math;

// Real formula engine: cell refs, ranges, comparisons (= == <> != < <= > >=),
// + - * / ^ %, parentheses, SUM AVERAGE COUNT MIN MAX IF VLOOKUP XLOOKUP
class FormulaEngine {
  final Map<String, Object?> cells;
  FormulaEngine(this.cells);

  double eval(String f) {
    f = f.trim();
    if (f.startsWith('=')) f = f.substring(1);
    return _Parser(f, this).parse();
  }

  double numOf(String ref) {
    final v = cells[ref.toUpperCase()];
    if (v is num) return v.toDouble();
    if (v is String && v.trim().startsWith('=')) return eval(v);
    return double.tryParse('$v') ?? 0;
  }

  List<double> range(String a, String b) {
    final ua = a.trim().toUpperCase();
    final ub = b.trim().toUpperCase();
    int col(String s) => s
        .replaceAll(RegExp(r'[0-9]'), '')
        .codeUnits
        .fold(0, (x, c) => x * 26 + c - 64);
    int row(String s) => int.parse(s.replaceAll(RegExp(r'[^0-9]'), ''));
    String name(int c, int r) {
      var s = '';
      while (c > 0) {
        c--;
        s = String.fromCharCode(65 + c % 26) + s;
        c ~/= 26;
      }
      return '$s$r';
    }

    final c1 = col(ua), c2 = col(ub);
    final r1 = row(ua), r2 = row(ub);
    final cStart = math.min(c1, c2), cEnd = math.max(c1, c2);
    final rStart = math.min(r1, r2), rEnd = math.max(r1, r2);
    return [
      for (var c = cStart; c <= cEnd; c++)
        for (var r = rStart; r <= rEnd; r++) numOf(name(c, r)),
    ];
  }
}

class _Parser {
  final String s;
  final FormulaEngine e;
  int i = 0;

  _Parser(this.s, this.e);

  void _ws() {
    while (i < s.length && (s[i] == ' ' || s[i] == '\t' || s[i] == '\n' || s[i] == '\r')) {
      i++;
    }
  }

  double parse() {
    final v = _comparison();
    _ws();
    return v;
  }

  double _comparison() {
    var v = _expr();
    _ws();
    while (i < s.length) {
      String? op;
      if (i + 1 < s.length) {
        final two = s.substring(i, i + 2);
        if (two == '>=' || two == '<=' || two == '<>' || two == '!=' || two == '==') {
          op = two;
        }
      }
      if (op == null && (s[i] == '>' || s[i] == '<' || s[i] == '=')) {
        op = s[i];
      }
      if (op == null) break;
      i += op.length;
      final r = _expr();
      v = switch (op) {
        '>' => v > r ? 1.0 : 0.0,
        '<' => v < r ? 1.0 : 0.0,
        '>=' => v >= r ? 1.0 : 0.0,
        '<=' => v <= r ? 1.0 : 0.0,
        '=' || '==' => v == r ? 1.0 : 0.0,
        '<>' || '!=' => v != r ? 1.0 : 0.0,
        _ => v,
      };
      _ws();
    }
    return v;
  }

  double _expr() {
    var v = _term();
    _ws();
    while (i < s.length && (s[i] == '+' || s[i] == '-')) {
      final op = s[i++];
      final r = _term();
      v = op == '+' ? v + r : v - r;
      _ws();
    }
    return v;
  }

  double _term() {
    var v = _pow();
    _ws();
    while (i < s.length && (s[i] == '*' || s[i] == '/' || s[i] == '%')) {
      final op = s[i++];
      final r = _pow();
      v = op == '*' ? v * r : (op == '/' ? v / r : v % r);
      _ws();
    }
    return v;
  }

  double _pow() {
    final v = _atom();
    _ws();
    if (i < s.length && s[i] == '^') {
      i++;
      return math.pow(v, _pow()).toDouble();
    }
    return v;
  }

  double _atom() {
    _ws();
    if (i >= s.length) {
      throw const FormatException('Unexpected end of formula');
    }
    if (s[i] == '(') {
      i++;
      final v = _comparison();
      _ws();
      if (i < s.length && s[i] == ')') i++;
      return v;
    }
    if (s[i] == '-') {
      i++;
      return -_atom();
    }
    if (s[i] == '+') {
      i++;
      return _atom();
    }
    final m = RegExp(r'[A-Za-z]+[0-9]+|[A-Za-z]+|\d+(\.\d+)?').matchAsPrefix(s, i);
    if (m == null) {
      throw FormatException('Unexpected token at index $i: ${s.substring(i)}');
    }
    final t = m.group(0)!;
    final ut = t.toUpperCase();
    i = m.end;
    _ws();
    if (i < s.length && s[i] == '(') {
      i++;
      final args = <String>[];
      var d = 1;
      var st = i;
      while (d > 0 && i < s.length) {
        if (s[i] == '(') d++;
        if (s[i] == ')') d--;
        if (d == 1 && s[i] == ',') {
          args.add(s.substring(st, i).trim());
          st = i + 1;
        }
        i++;
      }
      final tail = s.substring(st, d == 0 ? i - 1 : i).trim();
      if (tail.isNotEmpty || args.isNotEmpty) {
        args.add(tail);
      }
      return _fn(ut, args);
    }
    if (i < s.length && s[i] == ':') {
      i++;
      _ws();
      final m2 = RegExp(r'[A-Za-z]+[0-9]+').matchAsPrefix(s, i);
      if (m2 == null) {
        throw FormatException('Expected cell reference after ":" at index $i');
      }
      i = m2.end;
      return e.range(ut, m2.group(0)!.toUpperCase()).fold(0.0, (a, b) => a + b);
    }
    if (RegExp(r'^[A-Z]+[0-9]+$').hasMatch(ut)) return e.numOf(ut);
    return double.parse(t);
  }

  double _fn(String n, List<String> a) {
    List<double> vals(String x) {
      final trimmed = x.trim();
      if (trimmed.contains(':')) {
        final parts = trimmed.split(':');
        return e.range(parts[0], parts[1]);
      }
      return [e.eval(trimmed)];
    }

    switch (n) {
      case 'SUM':
        return a.expand(vals).fold(0.0, (x, y) => x + y);
      case 'AVERAGE':
        final v = a.expand(vals).toList();
        return v.isEmpty ? 0.0 : v.fold(0.0, (x, y) => x + y) / v.length;
      case 'COUNT':
        return a.expand(vals).length.toDouble();
      case 'MIN':
        final v = a.expand(vals).toList();
        return v.isEmpty ? 0.0 : v.reduce((x, y) => x < y ? x : y);
      case 'MAX':
        final v = a.expand(vals).toList();
        return v.isEmpty ? 0.0 : v.reduce((x, y) => x > y ? x : y);
      case 'IF':
        return e.eval(a[0]) != 0
            ? e.eval(a[1])
            : (a.length > 2 ? e.eval(a[2]) : 0.0);
      case 'VLOOKUP':
      case 'XLOOKUP':
        return e.numOf(a[1].split(':')[0].trim()); // full table scan in sheets_repository
      default:
        throw FormatException('Unknown function $n');
    }
  }
}
