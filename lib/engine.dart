// أكاديمية المعرفة — الملف 2 من 3: lib/engine.dart (البيانات ومحرك الرسم)

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'lessons.dart';

const String kGeminiModel = 'gemini-2.5-flash';

// ═══════════════════════════ الألوان ═══════════════════════════
const kBg = Color(0xFF0B0B1A);
const kCard = Color(0xFF16162E);
const kCard2 = Color(0xFF1F1F3D);
const kPrimary = Color(0xFF7C6CF2);
const kGold = Color(0xFFF5B942);
const kText = Color(0xFFE8E8F5);
const kMuted = Color(0xFF9A9AB8);
const kRed = Color(0xFFF87171);
const kGreen = Color(0xFF4ADE80);
const kBlue = Color(0xFF60A5FA);
const kCyan = Color(0xFF22D3EE);
const kPink = Color(0xFFF472B6);

// ═══════════════════════════ التخزين ═══════════════════════════
class ChatMsg {
  final bool user;
  final String text;
  final bool error;
  ChatMsg(this.user, this.text, {this.error = false});
}

class Store extends ChangeNotifier {
  Store._();
  static final Store instance = Store._();

  SharedPreferences? _p;
  Set<String> solved = {};
  int attempts = 0;
  String apiKey = '';
  final Map<String, List<ChatMsg>> chats = {};

  Future<void> load() async {
    try {
      _p = await SharedPreferences.getInstance();
      solved = (_p!.getStringList('solved') ?? <String>[]).toSet();
      attempts = _p!.getInt('attempts') ?? 0;
      apiKey = _p!.getString('apiKey') ?? '';
    } catch (_) {}
  }

  void recordAnswer(String lessonId, int q, bool ok) {
    attempts++;
    if (ok) solved.add('$lessonId|$q');
    _p?.setInt('attempts', attempts);
    _p?.setStringList('solved', solved.toList());
    notifyListeners();
  }

  void setKey(String k) {
    apiKey = k.trim();
    _p?.setString('apiKey', apiKey);
    notifyListeners();
  }

  int solvedIn(Lesson l) {
    int n = 0;
    for (int i = 0; i < l.quiz.length; i++) {
      if (solved.contains('${l.id}|$i')) n++;
    }
    return n;
  }

  void resetProgress() {
    solved.clear();
    attempts = 0;
    _p?.setInt('attempts', 0);
    _p?.setStringList('solved', <String>[]);
    notifyListeners();
  }
}

// ═══════════════════════════ نموذج المحتوى ═══════════════════════════
abstract class Blk {}

class H extends Blk {
  final String t;
  H(this.t);
}

class P extends Blk {
  final String t;
  P(this.t);
}

class F extends Blk {
  final String t;
  F(this.t);
}

class B extends Blk {
  final List<String> items;
  B(this.items);
}

class Tip extends Blk {
  final String t;
  Tip(this.t);
}

class Tbl extends Blk {
  final List<List<String>> rows;
  Tbl(this.rows);
}

class Q {
  final String q;
  final List<String> choices; // الخيار الأول هو الصحيح دائمًا (تُخلط عند العرض)
  final String explain;
  Q(this.q, this.choices, this.explain);
}

class SliderSpec {
  final String label;
  final double min, max, init;
  final int? divisions;
  final String Function(double) fmt;
  SliderSpec(this.label, this.min, this.max, this.init, this.fmt, {this.divisions});
}

class Lesson {
  final String id, title;
  final List<Blk> body;
  final List<Q> quiz;
  final SliderSpec? slider;
  final PlotData Function(double v) plot;
  Lesson({
    required this.id,
    required this.title,
    required this.body,
    required this.quiz,
    required this.plot,
    this.slider,
  });

  String plainText() {
    final sb = StringBuffer();
    for (final b in body) {
      if (b is H) sb.writeln('## ${b.t}');
      if (b is P) sb.writeln(b.t);
      if (b is F) sb.writeln(b.t);
      if (b is Tip) sb.writeln(b.t);
      if (b is B) {
        for (final i in b.items) {
          sb.writeln('- $i');
        }
      }
      if (b is Tbl) {
        for (final r in b.rows) {
          sb.writeln(r.join(' | '));
        }
      }
    }
    return sb.toString();
  }
}

class Subject {
  final String id, name, emoji, tagline;
  final Color color;
  final List<Lesson> lessons;
  Subject(this.id, this.name, this.emoji, this.tagline, this.color, this.lessons);
}

final List<Subject> subjects = [
  Subject('phy', 'الفيزياء', '⚛️', 'من القياس إلى المجال الكهربائي', kBlue, physicsLessons),
  Subject('math', 'الرياضيات', '📐', 'من المنطق إلى الأعداد المركبة', kPink, mathLessons),
];

List<Lesson> get allLessons => [for (final s in subjects) ...s.lessons];

// ═══════════════════════════ محرك الرسم ═══════════════════════════
abstract class PE {}

class PLine extends PE {
  final List<Offset> pts;
  final Color c;
  final double w;
  final bool dashed;
  PLine(this.pts, this.c, {this.w = 2, this.dashed = false});
}

class PFill extends PE {
  final List<Offset> pts;
  final Color c;
  PFill(this.pts, this.c);
}

class PArrow extends PE {
  final Offset a, b;
  final Color c;
  final double w;
  PArrow(this.a, this.b, this.c, {this.w = 2.4});
}

class PDot extends PE {
  final Offset p;
  final Color c;
  final double r;
  final bool hollow;
  PDot(this.p, this.c, {this.r = 5, this.hollow = false});
}

class PText extends PE {
  final Offset p;
  final String t;
  final Color c;
  final Offset shift;
  final double size;
  PText(this.p, this.t, this.c, {this.shift = Offset.zero, this.size = 12});
}

class PRect extends PE {
  final Rect r;
  final Color fill;
  final Color? stroke;
  PRect(this.r, this.fill, {this.stroke});
}

class LG {
  final Color c;
  final String t;
  const LG(this.c, this.t);
}

class PlotData {
  final double x0, x1, y0, y1;
  final bool logX, logY, equal, showAxes;
  final String title, xLabel, yLabel;
  final List<PE> els;
  final List<LG> legend;
  final Map<double, String>? xTickLabels;
  PlotData({
    required this.x0,
    required this.x1,
    required this.y0,
    required this.y1,
    required this.els,
    this.title = '',
    this.xLabel = '',
    this.yLabel = '',
    this.logX = false,
    this.logY = false,
    this.equal = false,
    this.showAxes = true,
    this.legend = const [],
    this.xTickLabels,
  });
}

// أدوات مساعدة للرسوم
List<Offset> fx(double Function(double) f, double a, double b, [int n = 240]) =>
    [for (int i = 0; i <= n; i++) Offset(a + (b - a) * i / n, f(a + (b - a) * i / n))];

List<Offset> fxLog(double Function(double) f, double a, double b, [int n = 240]) {
  final la = log(a), lb = log(b);
  return [
    for (int i = 0; i <= n; i++) Offset(exp(la + (lb - la) * i / n), f(exp(la + (lb - la) * i / n)))
  ];
}

PLine seg(double x1, double y1, double x2, double y2, Color c, {double w = 1.5, bool dashed = false}) =>
    PLine([Offset(x1, y1), Offset(x2, y2)], c, w: w, dashed: dashed);

String n2(double v) => v.toStringAsFixed(2);

String fmtNum(double v) {
  if (v == 0) return '0';
  final a = v.abs();
  if (a >= 1e4 || a < 1e-3) {
    final e = (log(a) / ln10).round();
    return '1e$e';
  }
  if ((v - v.roundToDouble()).abs() < 1e-9) return v.round().toString();
  var s = v.toStringAsFixed(a < 0.1 ? 3 : (a < 1 ? 2 : (a < 10 ? 2 : 1)));
  if (s.contains('.')) {
    s = s.replaceFirst(RegExp(r'0+$'), '');
    s = s.replaceFirst(RegExp(r'\.$'), '');
  }
  return s;
}

double _niceStep(double range, int target) {
  final raw = range / target;
  final mag = pow(10, (log(raw) / ln10).floor()).toDouble();
  final n = raw / mag;
  final s = n < 1.5 ? 1.0 : (n < 3 ? 2.0 : (n < 7 ? 5.0 : 10.0));
  return s * mag;
}

List<double> _linTicks(double a, double b, int target) {
  final st = _niceStep(b - a, target);
  final out = <double>[];
  for (double v = (a / st).ceilToDouble() * st; v <= b + st * 1e-6; v += st) {
    out.add(double.parse(v.toStringAsFixed(10)));
  }
  return out;
}

List<double> _logTicks(double a, double b) {
  final out = <double>[];
  for (int e = (log(a) / ln10 - 1e-9).ceil(); e <= (log(b) / ln10 + 1e-9).floor(); e++) {
    out.add(pow(10, e).toDouble());
  }
  return out;
}

class PlotPainter extends CustomPainter {
  final PlotData d;
  PlotPainter(this.d);

  TextPainter _tp(String s, Color color, double size, {FontWeight w = FontWeight.normal, double? maxW}) {
    final tp = TextPainter(
      text: TextSpan(text: s, style: TextStyle(color: color, fontSize: size, fontWeight: w)),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    );
    tp.layout(maxWidth: maxW ?? double.infinity);
    return tp;
  }

  void _dashed(Canvas c, Path p, Paint paint) {
    for (final m in p.computeMetrics()) {
      double dist = 0;
      while (dist < m.length) {
        c.drawPath(m.extractPath(dist, min(dist + 7, m.length)), paint);
        dist += 12;
      }
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final title = _tp(d.title, kGold, 12, w: FontWeight.w600, maxW: size.width - 12);
    title.paint(canvas, Offset((size.width - title.width) / 2, 4));
    final top = title.height + 14;
    const left = 46.0, right = 12.0, bottom = 36.0;
    final r = Rect.fromLTRB(left, top, size.width - right, size.height - bottom);
    if (r.width < 20 || r.height < 20) return;

    double x0 = d.x0, x1 = d.x1, y0 = d.y0, y1 = d.y1;
    if (d.equal && !d.logX && !d.logY) {
      final sx = r.width / (x1 - x0), sy = r.height / (y1 - y0);
      if (sx > sy) {
        final w = r.width / sy, c = (x0 + x1) / 2;
        x0 = c - w / 2;
        x1 = c + w / 2;
      } else {
        final h = r.height / sx, c = (y0 + y1) / 2;
        y0 = c - h / 2;
        y1 = c + h / 2;
      }
    }
    double lg(double v) => log(v) / ln10;
    double tx(double x) =>
        r.left + (d.logX ? (lg(x) - lg(x0)) / (lg(x1) - lg(x0)) : (x - x0) / (x1 - x0)) * r.width;
    double ty(double y) =>
        r.bottom - (d.logY ? (lg(y) - lg(y0)) / (lg(y1) - lg(y0)) : (y - y0) / (y1 - y0)) * r.height;
    Offset tr(Offset p) => Offset(tx(p.dx), ty(p.dy));

    // الإطار والشبكة
    final gridP = Paint()
      ..color = Colors.white.withValues(alpha: 0.07)
      ..strokeWidth = 1;
    canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(6)),
        Paint()..color = Colors.white.withValues(alpha: 0.02));

    final xt = d.xTickLabels != null
        ? d.xTickLabels!.keys.toList()
        : (d.logX ? _logTicks(x0, x1) : _linTicks(x0, x1, 6));
    final yt = d.logY ? _logTicks(y0, y1) : _linTicks(y0, y1, 5);
    for (final v in xt) {
      final px = tx(v);
      if (px < r.left - 0.5 || px > r.right + 0.5) continue;
      canvas.drawLine(Offset(px, r.top), Offset(px, r.bottom), gridP);
      final label = d.xTickLabels != null ? d.xTickLabels![v]! : fmtNum(v);
      final tp = _tp(label, kMuted, 10);
      tp.paint(canvas, Offset(px - tp.width / 2, r.bottom + 4));
    }
    for (final v in yt) {
      final py = ty(v);
      if (py < r.top - 0.5 || py > r.bottom + 0.5) continue;
      canvas.drawLine(Offset(r.left, py), Offset(r.right, py), gridP);
      final tp = _tp(fmtNum(v), kMuted, 10);
      tp.paint(canvas, Offset(r.left - tp.width - 5, py - tp.height / 2));
    }
    final axisP = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..strokeWidth = 1.2;
    if (d.showAxes) {
      if (!d.logY && y0 < 0 && y1 > 0) canvas.drawLine(Offset(r.left, ty(0)), Offset(r.right, ty(0)), axisP);
      if (!d.logX && x0 < 0 && x1 > 0) canvas.drawLine(Offset(tx(0), r.top), Offset(tx(0), r.bottom), axisP);
    }

    if (d.xLabel.isNotEmpty) {
      final tp = _tp(d.xLabel, kMuted, 11);
      tp.paint(canvas, Offset(r.center.dx - tp.width / 2, size.height - tp.height - 2));
    }
    if (d.yLabel.isNotEmpty) {
      final tp = _tp(d.yLabel, kMuted, 11);
      canvas.save();
      canvas.translate(2, r.center.dy + tp.width / 2);
      canvas.rotate(-pi / 2);
      tp.paint(canvas, Offset.zero);
      canvas.restore();
    }

    // العناصر
    canvas.save();
    canvas.clipRect(r.inflate(2));
    for (final e in d.els) {
      if (e is PRect) {
        final rr = Rect.fromPoints(tr(e.r.topLeft), tr(e.r.bottomRight));
        canvas.drawRect(rr, Paint()..color = e.fill);
        if (e.stroke != null) {
          canvas.drawRect(
              rr,
              Paint()
                ..color = e.stroke!
                ..style = PaintingStyle.stroke
                ..strokeWidth = 1);
        }
      } else if (e is PFill) {
        final path = Path();
        bool first = true;
        for (final q in e.pts) {
          final o = tr(q);
          if (!o.dx.isFinite || !o.dy.isFinite) continue;
          if (first) {
            path.moveTo(o.dx, o.dy);
            first = false;
          } else {
            path.lineTo(o.dx, o.dy);
          }
        }
        path.close();
        canvas.drawPath(path, Paint()..color = e.c);
      } else if (e is PLine) {
        final path = Path();
        bool pen = false;
        for (final q in e.pts) {
          final o = tr(q);
          if (!o.dx.isFinite || !o.dy.isFinite || o.dy.abs() > 1e5 || o.dx.abs() > 1e5) {
            pen = false;
            continue;
          }
          if (!pen) {
            path.moveTo(o.dx, o.dy);
            pen = true;
          } else {
            path.lineTo(o.dx, o.dy);
          }
        }
        final paint = Paint()
          ..color = e.c
          ..strokeWidth = e.w
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;
        if (e.dashed) {
          _dashed(canvas, path, paint);
        } else {
          canvas.drawPath(path, paint);
        }
      } else if (e is PArrow) {
        final a = tr(e.a), b = tr(e.b);
        if ((b - a).distance < 2) continue;
        final ang = atan2(b.dy - a.dy, b.dx - a.dx);
        const hl = 12.0;
        final shaft = b - Offset(cos(ang), sin(ang)) * (hl * 0.7);
        canvas.drawLine(
            a,
            shaft,
            Paint()
              ..color = e.c
              ..strokeWidth = e.w
              ..strokeCap = StrokeCap.round);
        final head = Path()
          ..moveTo(b.dx, b.dy)
          ..lineTo(b.dx - hl * cos(ang - 0.42), b.dy - hl * sin(ang - 0.42))
          ..lineTo(b.dx - hl * cos(ang + 0.42), b.dy - hl * sin(ang + 0.42))
          ..close();
        canvas.drawPath(head, Paint()..color = e.c);
      } else if (e is PDot) {
        final o = tr(e.p);
        if (!o.dx.isFinite || !o.dy.isFinite) continue;
        if (e.hollow) {
          canvas.drawCircle(o, e.r, Paint()..color = kBg);
          canvas.drawCircle(
              o,
              e.r,
              Paint()
                ..color = e.c
                ..style = PaintingStyle.stroke
                ..strokeWidth = 2);
        } else {
          canvas.drawCircle(o, e.r, Paint()..color = e.c);
        }
      }
    }
    canvas.restore();
    for (final e in d.els) {
      if (e is PText) {
        final o = tr(e.p);
        if (!o.dx.isFinite || !o.dy.isFinite) continue;
        final tp = _tp(e.t, e.c, e.size, w: FontWeight.w600);
        tp.paint(canvas, o + e.shift);
      }
    }

    // وسيلة الإيضاح
    if (d.legend.isNotEmpty) {
      final tps = [for (final l in d.legend) _tp(l.t, kText, 10)];
      final w = tps.map((t) => t.width).reduce(max) + 30;
      final h = tps.fold<double>(0, (s, t) => s + t.height + 3) + 8;
      final box = Rect.fromLTWH(r.right - w - 6, r.top + 6, w, h);
      canvas.drawRRect(RRect.fromRectAndRadius(box, const Radius.circular(6)),
          Paint()..color = kBg.withValues(alpha: 0.85));
      double y = box.top + 5;
      for (int i = 0; i < tps.length; i++) {
        final cy = y + tps[i].height / 2;
        canvas.drawLine(
            Offset(box.left + 6, cy),
            Offset(box.left + 20, cy),
            Paint()
              ..color = d.legend[i].c
              ..strokeWidth = 3);
        tps[i].paint(canvas, Offset(box.left + 25, y));
        y += tps[i].height + 3;
      }
    }
  }

  @override
  bool shouldRepaint(covariant PlotPainter old) => true;
}

// ═══════════════════════════ رسوم الفيزياء ═══════════════════════════
PlotData plotPendulum(double L) {
  final T = 2 * pi * sqrt(L / 9.81);
  return PlotData(
    x0: 0, x1: 3.1, y0: 0, y1: 3.7,
    title: 'T = 2π√(L/g)      L = ${n2(L)} m  →  T = ${n2(T)} s',
    xLabel: 'Length L (m)', yLabel: 'Period T (s)',
    els: [
      PLine(fx((x) => 2 * pi * sqrt(x / 9.81), 0, 3.1), kPrimary, w: 2.6),
      seg(L, 0, L, T, kMuted, dashed: true),
      seg(0, T, L, T, kMuted, dashed: true),
      PDot(Offset(L, T), kGold, r: 7),
    ],
  );
}

PlotData plotVectors(double deg) {
  const a = Offset(3, 1);
  final rad = deg * pi / 180;
  final b = Offset(2.4 * cos(rad), 2.4 * sin(rad));
  final s = a + b;
  final dot = a.dx * b.dx + a.dy * b.dy;
  final cross = a.dx * b.dy - a.dy * b.dx;
  return PlotData(
    x0: -3, x1: 5.6, y0: -0.8, y1: 4, equal: true,
    title: 'A·B = ${n2(dot)}      |A×B| = ${n2(cross.abs())}  (shaded area)',
    els: [
      PFill([Offset.zero, a, s, b], kGold.withValues(alpha: 0.12)),
      PLine([a, s], kGreen, dashed: true, w: 1.3),
      PLine([b, s], kPrimary, dashed: true, w: 1.3),
      PArrow(Offset.zero, a, kPrimary),
      PArrow(Offset.zero, b, kGreen),
      PArrow(Offset.zero, s, kRed, w: 3),
      PText(a * 0.5, 'A', kPrimary, shift: const Offset(0, 6), size: 14),
      PText(b * 0.5, 'B', kGreen, shift: const Offset(-16, -16), size: 14),
      PText(s, 'A+B', kRed, shift: const Offset(4, -18), size: 14),
    ],
  );
}

PlotData plotKinematics(double t) {
  double xf(double s) => -4 * s + s * s;
  double vf(double s) => -4 + 2 * s;
  final tg = [Offset(t - 1.3, xf(t) - 1.3 * vf(t)), Offset(t + 1.3, xf(t) + 1.3 * vf(t))];
  return PlotData(
    x0: 0, x1: 6, y0: -6, y1: 13,
    title: 't = ${n2(t)} s :   x = ${n2(xf(t))}   v = ${n2(vf(t))}   a = 2\n(dashed gold = tangent, its slope is v)',
    xLabel: 't (s)',
    legend: const [LG(kPrimary, 'x(t) = −4t + t²'), LG(kGreen, 'v = dx/dt'), LG(kRed, 'a = dv/dt')],
    els: [
      PLine(fx(xf, 0, 6), kPrimary, w: 2.6),
      PLine(fx(vf, 0, 6), kGreen, w: 2.6),
      PLine(fx((_) => 2, 0, 6), kRed, w: 2.6),
      PLine(tg, kGold, w: 1.8, dashed: true),
      seg(t, -6, t, 13, kMuted, w: 1, dashed: true),
      PDot(Offset(t, xf(t)), kPrimary),
      PDot(Offset(t, vf(t)), kGreen),
      PDot(Offset(t, 2), kRed),
    ],
  );
}

PlotData plotProjectile(double th) {
  const v0 = 20.0, g = 9.81;
  List<Offset> traj(double deg) {
    final r = deg * pi / 180;
    final tf = 2 * v0 * sin(r) / g;
    return [
      for (int i = 0; i <= 140; i++)
        Offset(v0 * cos(r) * (tf * i / 140), v0 * sin(r) * (tf * i / 140) - 0.5 * g * pow(tf * i / 140, 2))
    ];
  }

  final r = th * pi / 180;
  final range = v0 * v0 * sin(2 * r) / g;
  final h = v0 * v0 * pow(sin(r), 2) / (2 * g);
  return PlotData(
    x0: 0, x1: 42, y0: 0, y1: 21,
    title: 'v₀ = 20 m/s   θ = ${th.round()}°   Range = ${range.toStringAsFixed(1)} m   H = ${h.toStringAsFixed(1)} m',
    xLabel: 'x (m)', yLabel: 'y (m)',
    legend: [
      LG(kGold, '${th.round()}°'),
      LG(kCyan, '${90 - th.round()}° (same range!)'),
      const LG(kMuted, '45° (max range)'),
    ],
    els: [
      PLine(traj(45), kMuted, dashed: true, w: 1.4),
      PLine(traj(90 - th), kCyan, dashed: true, w: 1.6),
      PLine(traj(th), kGold, w: 3),
      PDot(Offset(range, 0), kRed, r: 6),
      PDot(Offset(range / 2, h), kGold, r: 5),
    ],
  );
}

PlotData plotIncline(double mu) {
  double acc(double deg, double m) {
    final r = deg * pi / 180;
    return max(0.0, 9.81 * (sin(r) - m * cos(r)));
  }

  final thc = atan(mu) * 180 / pi;
  return PlotData(
    x0: 0, x1: 90, y0: 0, y1: 10.5,
    title: 'a = g(sinθ − μ·cosθ)    μ = ${n2(mu)}   →   slides when θ > ${thc.toStringAsFixed(1)}°',
    xLabel: 'Incline angle θ (degrees)', yLabel: 'a (m/s²)',
    legend: [const LG(kMuted, 'frictionless μ = 0'), LG(kGold, 'μ = ${n2(mu)}')],
    els: [
      PLine(fx((d) => acc(d, 0), 0, 90), kMuted, dashed: true, w: 1.5),
      PLine(fx((d) => acc(d, mu), 0, 90), kGold, w: 3),
      PDot(Offset(thc, 0), kRed, r: 6),
      PText(Offset(thc, 0), 'θc', kRed, shift: const Offset(-6, -26)),
    ],
  );
}

PlotData plotEnergy(double e) {
  final xt = sqrt(e);
  return PlotData(
    x0: -2.1, x1: 2.1, y0: 0, y1: 4.5,
    title: 'U = ½kx²    E = ${n2(e)}    turning points x = ±${n2(xt)}',
    xLabel: 'x', yLabel: 'Energy',
    legend: const [LG(kPrimary, 'U(x)'), LG(kRed, 'E (total)'), LG(kGreen, 'K = E − U')],
    els: [
      PFill(fx((x) => x * x, -xt, xt, 120), kGreen.withValues(alpha: 0.25)),
      PLine(fx((x) => x * x, -2.1, 2.1), kPrimary, w: 2.6),
      seg(-2.1, e, 2.1, e, kRed, w: 2),
      PDot(Offset(-xt, e), kGold, r: 6),
      PDot(Offset(xt, e), kGold, r: 6),
      PDot(Offset.zero, kCyan, r: 4),
    ],
  );
}

PlotData plotCollision(double lr) {
  final r = pow(10, lr).toDouble();
  final v1 = (r - 1) / (r + 1), v2 = 2 * r / (r + 1);
  return PlotData(
    x0: 0.05, x1: 20, y0: -1.1, y1: 2.1, logX: true,
    title: 'm₁/m₂ = ${fmtNum(r)}    v₁′ = ${n2(v1)}·v₁    v₂′ = ${n2(v2)}·v₁',
    xLabel: 'Mass ratio m₁/m₂ (log scale)', yLabel: 'Final velocity / v₁',
    legend: const [LG(kPrimary, 'v₁′ (projectile)'), LG(kRed, 'v₂′ (target)')],
    els: [
      seg(0.05, 0, 20, 0, Colors.white38, w: 1),
      seg(1, -1.1, 1, 2.1, kMuted, w: 1, dashed: true),
      PLine(fxLog((x) => (x - 1) / (x + 1), 0.05, 20), kPrimary, w: 2.6),
      PLine(fxLog((x) => 2 * x / (x + 1), 0.05, 20), kRed, w: 2.6),
      PDot(Offset(r, v1), kPrimary, r: 6),
      PDot(Offset(r, v2), kRed, r: 6),
    ],
  );
}

PlotData plotKepler(double la) {
  final a = pow(10, la).toDouble();
  final T = pow(a, 1.5).toDouble();
  const planets = {
    'Mercury': [0.387, 0.241], 'Venus': [0.723, 0.615], 'Earth': [1.0, 1.0], 'Mars': [1.524, 1.881],
    'Jupiter': [5.203, 11.86], 'Saturn': [9.537, 29.46], 'Uranus': [19.19, 84.01], 'Neptune': [30.07, 164.8],
  };
  return PlotData(
    x0: 0.25, x1: 50, y0: 0.1, y1: 400, logX: true, logY: true,
    title: 'Kepler: T² ∝ a³     a = ${fmtNum(a)} AU  →  T = ${fmtNum(T)} years',
    xLabel: 'Orbit radius a (AU)', yLabel: 'Period T (years)',
    els: [
      PLine(fxLog((x) => pow(x, 1.5).toDouble(), 0.25, 50), kPrimary, w: 2),
      for (final e in planets.entries) PDot(Offset(e.value[0], e.value[1]), kCyan, r: 4.5),
      for (final e in planets.entries)
        PText(Offset(e.value[0], e.value[1]), e.key, kMuted, shift: const Offset(6, 2), size: 9),
      PDot(Offset(a, T), kGold, r: 7),
    ],
  );
}

PlotData plotShm(double gm) {
  const w = pi;
  final wd = sqrt(max(0.0, w * w - gm * gm));
  return PlotData(
    x0: 0, x1: 10, y0: -1.25, y1: 1.25,
    title: 'x(t) = A·e^(−γt)·cos(ω′t)      γ = ${n2(gm)}',
    xLabel: 't (s)', yLabel: 'x(t)',
    legend: const [LG(kMuted, 'undamped'), LG(kGold, 'damped'), LG(kRed, 'envelope ±e^(−γt)')],
    els: [
      PLine(fx((t) => cos(w * t), 0, 10, 400), kMuted, dashed: true, w: 1.3),
      PLine(fx((t) => exp(-gm * t), 0, 10), kRed.withValues(alpha: 0.6), dashed: true, w: 1.2),
      PLine(fx((t) => -exp(-gm * t), 0, 10), kRed.withValues(alpha: 0.6), dashed: true, w: 1.2),
      PLine(fx((t) => exp(-gm * t) * cos(wd * t), 0, 10, 400), kGold, w: 2.8),
    ],
  );
}

PlotData plotGauss(double _) {
  return PlotData(
    x0: 0, x1: 5, y0: 0, y1: 1.15,
    title: 'Field of a charged sphere (Gauss\'s law)',
    xLabel: 'r / R', yLabel: 'E / (kQ/R²)',
    legend: const [LG(kPrimary, 'conducting sphere'), LG(kCyan, 'uniform insulating sphere')],
    els: [
      PRect(const Rect.fromLTRB(0, 0, 1, 1.15), kGold.withValues(alpha: 0.10)),
      PLine(fx((_) => 0, 0, 1), kPrimary, w: 3),
      PLine(fx((r) => 1 / (r * r), 1, 5), kPrimary, w: 3),
      seg(1, 0, 1, 1, kPrimary, w: 1, dashed: true),
      PLine(fx((r) => r, 0, 1), kCyan, w: 2, dashed: true),
      PText(const Offset(0.1, 0.45), 'inside', kGold),
      PText(const Offset(2.0, 0.45), 'outside: E = kQ/r²', kText),
    ],
  );
}

// ═══════════════════════════ رسوم الرياضيات ═══════════════════════════
PlotData plotInduction(double nd) {
  final n = nd.round();
  return PlotData(
    x0: 0, x1: 21, y0: 0, y1: 220,
    title: '1 + 2 + … + $n = ${n * (n + 1) ~/ 2}  =  n(n+1)/2  ✓',
    xLabel: 'n',
    legend: const [LG(kPrimary, 'computed sum'), LG(kRed, 'formula n(n+1)/2')],
    els: [
      for (int i = 1; i <= n; i++)
        PRect(Rect.fromLTRB(i - 0.38, 0, i + 0.38, i * (i + 1) / 2), kPrimary.withValues(alpha: 0.55),
            stroke: kPrimary),
      PLine(fx((x) => x * (x + 1) / 2, 0.5, 20.5), kRed, w: 2, dashed: true),
    ],
  );
}

PlotData plotSqrt2(double _) {
  final pts = <Offset>[];
  final labels = <PE>[];
  int p = 1, q = 1;
  for (int i = 1; i <= 10; i++) {
    final err = (p / q - sqrt2).abs();
    pts.add(Offset(i.toDouble(), err));
    if (i.isOdd) labels.add(PText(Offset(i.toDouble(), err), '$p/$q', kText, shift: const Offset(4, -16), size: 10));
    final np = p + 2 * q, nq = p + q;
    p = np;
    q = nq;
  }
  return PlotData(
    x0: 0.5, x1: 10.8, y0: 1e-8, y1: 1, logY: true,
    title: 'Rationals p/q approach √2 forever but never reach it',
    xLabel: 'Step', yLabel: '|p/q − √2|',
    els: [PLine(pts, kPrimary, w: 2.4), for (final o in pts) PDot(o, kGold, r: 4.5), ...labels],
  );
}

PlotData plotInverse(double a) {
  return PlotData(
    x0: -3, x1: 4.2, y0: -3, y1: 4.2, equal: true,
    title: 'f(x) = ${n2(a)}^x      f⁻¹(x) = log base ${n2(a)} of x\nmirror images across y = x',
    legend: const [LG(kPrimary, 'f(x) = a^x'), LG(kRed, 'f⁻¹(x) = logₐx'), LG(kMuted, 'y = x')],
    els: [
      PLine(fx((x) => x, -3, 4.2), kMuted, dashed: true, w: 1.3),
      PLine(fx((x) => pow(a, x).toDouble(), -3, 4.2), kPrimary, w: 2.6),
      PLine(fx((x) => log(x) / log(a), 0.005, 4.2, 400), kRed, w: 2.6),
      seg(1, a, a, 1, kGold, dashed: true, w: 1.2),
      PDot(Offset(1, a), kPrimary, r: 5),
      PDot(Offset(a, 1), kRed, r: 5),
    ],
  );
}

PlotData plotTrig(double th) {
  const ox = 1.6;
  final p = Offset(cos(th), sin(th));
  final w = Offset(ox + th, sin(th));
  return PlotData(
    x0: -1.3, x1: ox + 2 * pi + 0.2, y0: -1.35, y1: 1.35, equal: true,
    title: 'θ = ${n2(th)} rad = ${(th * 180 / pi).round()}°    sin θ = ${n2(sin(th))}    cos θ = ${n2(cos(th))}',
    xTickLabels: {
      -1.0: '−1', 1.0: '1',
      ox + pi / 2: 'π/2', ox + pi: 'π', ox + 3 * pi / 2: '3π/2', ox + 2 * pi: '2π',
    },
    legend: const [LG(kRed, 'sin'), LG(kGreen, 'cos')],
    els: [
      PLine([for (int i = 0; i <= 120; i++) Offset(cos(2 * pi * i / 120), sin(2 * pi * i / 120))], kMuted, w: 1.4),
      seg(ox, 0, ox + 2 * pi, 0, Colors.white24, w: 1),
      PLine(fx((t) => cos(t - ox), ox, ox + 2 * pi), kGreen.withValues(alpha: 0.5), dashed: true, w: 1.4),
      PLine(fx((t) => sin(t - ox), ox, ox + 2 * pi), kRed, w: 2.4),
      PLine([p, w], kMuted, dashed: true, w: 1),
      PArrow(Offset.zero, p, kPrimary, w: 2),
      seg(p.dx, 0, p.dx, p.dy, kRed, w: 3.2),
      seg(0, 0, p.dx, 0, kGreen, w: 3.2),
      PDot(p, kGold, r: 5),
      PDot(w, kRed, r: 6),
    ],
  );
}

PlotData plotE(double nd) {
  final n = nd.round();
  final v = pow(1 + 1 / n, n).toDouble();
  return PlotData(
    x0: 0, x1: 101, y0: 1.9, y1: 2.8,
    title: 'n = $n    (1 + 1/n)^n = ${v.toStringAsFixed(5)}    e = 2.71828…',
    xLabel: 'n (compounding periods)',
    els: [
      seg(0, e, 101, e, kRed, w: 2),
      PText(const Offset(70, e), 'e', kRed, shift: const Offset(0, -20), size: 14),
      for (int k = 1; k <= n; k++) PDot(Offset(k.toDouble(), pow(1 + 1 / k, k).toDouble()), kPrimary, r: 3),
      PDot(Offset(n.toDouble(), v), kGold, r: 6),
    ],
  );
}

double _sinc(double x) => x.abs() < 1e-9 ? 1 : sin(x) / x;

PlotData plotEpsDelta(double eps) {
  double lo = 1e-9, hi = pi;
  for (int i = 0; i < 60; i++) {
    final mid = (lo + hi) / 2;
    if (_sinc(mid) > 1 - eps) {
      lo = mid;
    } else {
      hi = mid;
    }
  }
  final dl = lo;
  return PlotData(
    x0: -9, x1: 9, y0: -0.4, y1: 1.3,
    title: 'ε = ${n2(eps)}   →   δ ≈ ${n2(dl)}\n0 < |x| < δ  ⇒  |sin(x)/x − 1| < ε',
    xLabel: 'x',
    legend: const [LG(kGreen, 'ε-band around L = 1'), LG(kGold, 'δ-window around 0')],
    els: [
      PRect(Rect.fromLTRB(-9, 1 - eps, 9, 1 + eps), kGreen.withValues(alpha: 0.16)),
      PRect(Rect.fromLTRB(-dl, -0.4, dl, 1.3), kGold.withValues(alpha: 0.12)),
      seg(-dl, -0.4, -dl, 1.3, kGold, dashed: true, w: 1.2),
      seg(dl, -0.4, dl, 1.3, kGold, dashed: true, w: 1.2),
      PLine(fx(_sinc, -9, 9, 500), kPrimary, w: 2.6),
      PDot(const Offset(0, 1), kRed, r: 6, hollow: true),
    ],
  );
}

PlotData plotSecant(double h) {
  final m = 2 + h;
  return PlotData(
    x0: -1, x1: 3, y0: -2, y1: 9,
    title: 'h = ${n2(h)}    secant slope = ${n2(m)}    →  f′(1) = 2 as h → 0',
    legend: const [LG(kPrimary, 'f(x) = x²'), LG(kGold, 'secant'), LG(kRed, 'tangent')],
    els: [
      PLine(fx((x) => x * x, -1, 3), kPrimary, w: 2.6),
      PLine(fx((x) => 1 + 2 * (x - 1), -1, 3), kRed, w: 2),
      PLine(fx((x) => 1 + m * (x - 1), -1, 3), kGold, w: 1.8, dashed: true),
      PDot(const Offset(1, 1), kText, r: 5),
      PDot(Offset(1 + h, (1 + h) * (1 + h)), kGold, r: 6),
    ],
  );
}

PlotData plotRiemann(double nd) {
  final n = nd.round();
  final dx = 1 / n;
  double s = 0;
  final rects = <PE>[];
  for (int k = 0; k < n; k++) {
    final x = k * dx;
    s += x * x * dx;
    rects.add(PRect(Rect.fromLTRB(x, 0, x + dx, x * x), kPrimary.withValues(alpha: 0.35),
        stroke: kPrimary.withValues(alpha: 0.9)));
  }
  return PlotData(
    x0: -0.05, x1: 1.05, y0: 0, y1: 1.08,
    title: 'n = $n    Riemann sum = ${s.toStringAsFixed(4)}    exact ∫₀¹ x² dx = 0.3333',
    xLabel: 'x',
    els: [...rects, PLine(fx((x) => x * x, 0, 1), kRed, w: 2.6)],
  );
}

PlotData plotMatrix(double t) {
  final m11 = 1 + t, m12 = t, m21 = 0.5 * t, m22 = 1 + 0.5 * t;
  final det = m11 * m22 - m12 * m21;
  Offset mv(double x, double y) => Offset(m11 * x + m12 * y, m21 * x + m22 * y);
  return PlotData(
    x0: -0.4, x1: 3.6, y0: -0.4, y1: 2.7, equal: true,
    title: 't = ${n2(t)}    M = [[${n2(m11)}, ${n2(m12)}], [${n2(m21)}, ${n2(m22)}]]\ndet M = ${n2(det)}  (= area of the image)',
    els: [
      for (int k = -2; k <= 4; k++) PLine([mv(k.toDouble(), -3), mv(k.toDouble(), 5)], Colors.white12, w: 1),
      for (int k = -2; k <= 4; k++) PLine([mv(-3, k.toDouble()), mv(5, k.toDouble())], Colors.white12, w: 1),
      PFill(const [Offset(0, 0), Offset(1, 0), Offset(1, 1), Offset(0, 1)], kGreen.withValues(alpha: 0.18)),
      PFill([Offset.zero, mv(1, 0), mv(1, 1), mv(0, 1)], kPrimary.withValues(alpha: 0.35)),
      PLine([Offset.zero, mv(1, 0), mv(1, 1), mv(0, 1), Offset.zero], kPrimary, w: 1.6),
      PArrow(Offset.zero, mv(1, 0), kRed, w: 2.8),
      PArrow(Offset.zero, mv(0, 1), kGold, w: 2.8),
      PText(mv(1, 0), 'M·î', kRed, shift: const Offset(4, 2)),
      PText(mv(0, 1), 'M·ĵ', kGold, shift: const Offset(-34, -8)),
    ],
  );
}

PlotData plotComplex(double nd) {
  final n = nd.round();
  const z = Offset(2, 1);
  Offset rot(Offset v, int k) {
    var r = v;
    for (int i = 0; i < k; i++) {
      r = Offset(-r.dy, r.dx);
    }
    return r;
  }

  const cols = [kPrimary, kGreen, kRed, kGold];
  const names = ['z', 'iz', 'i²z', 'i³z'];
  final roots = [for (int k = 0; k <= n; k++) Offset(cos(2 * pi * k / n), sin(2 * pi * k / n))];
  return PlotData(
    x0: -3, x1: 3, y0: -3, y1: 3, equal: true,
    title: 'Multiplying by i rotates 90°    •    $n roots of zⁿ = 1 form a regular polygon',
    xLabel: 'Re', yLabel: 'Im',
    els: [
      PLine([for (int i = 0; i <= 120; i++) Offset(cos(2 * pi * i / 120), sin(2 * pi * i / 120))], kMuted,
          dashed: true, w: 1),
      PFill(roots, kCyan.withValues(alpha: 0.12)),
      PLine(roots, kCyan, w: 1.6),
      for (final o in roots.take(n)) PDot(o, kCyan, r: 4),
      for (int k = 0; k < 4; k++) PArrow(Offset.zero, rot(z, k), cols[k]),
      for (int k = 0; k < 4; k++) PText(rot(z, k) * 1.1, names[k], cols[k], shift: const Offset(-8, -8), size: 13),
    ],
  );
}

