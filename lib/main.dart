// أكاديمية المعرفة — الملف 1 من 3: lib/main.dart (الواجهة)
// يحتاج الملفين: lib/engine.dart و lib/lessons.dart
// الاعتماديات (pubspec.yaml):  shared_preferences: ^2.3.0

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';

import 'engine.dart';
import 'lessons.dart';

// ═══════════════════════════ التشغيل ═══════════════════════════
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Store.instance.load();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'أكاديمية المعرفة',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: kBg,
        colorScheme: const ColorScheme.dark(primary: kPrimary, secondary: kGold, surface: kCard),
        appBarTheme: const AppBarTheme(
          backgroundColor: kBg,
          foregroundColor: kText,
          centerTitle: true,
          elevation: 0,
        ),
      ),
      builder: (context, child) => Directionality(textDirection: TextDirection.rtl, child: child!),
      home: const HomeScreen(),
    );
  }
}

// ═══════════════════════════ عرض النص ═══════════════════════════
/// يدعم **عريض** و `رياضيات` (تُعرض باتجاه LTR وبلون ذهبي)
List<InlineSpan> rich(String s, TextStyle base) {
  final spans = <InlineSpan>[];
  final buf = StringBuffer();
  bool bold = false, math = false;
  void flush() {
    if (buf.isEmpty) return;
    var t = buf.toString();
    buf.clear();
    var st = base;
    if (bold) st = st.copyWith(fontWeight: FontWeight.bold, color: Colors.white);
    if (math) {
      st = st.copyWith(color: kGold, fontWeight: FontWeight.w500);
      t = '⁦$t⁩';
    }
    spans.add(TextSpan(text: t, style: st));
  }

  for (int i = 0; i < s.length; i++) {
    if (s.startsWith('**', i)) {
      flush();
      bold = !bold;
      i++;
      continue;
    }
    if (s[i] == '`') {
      flush();
      math = !math;
      continue;
    }
    buf.write(s[i]);
  }
  flush();
  return spans;
}

const _body = TextStyle(color: kText, fontSize: 16, height: 1.85);

Widget buildBlock(Blk b) {
  if (b is H) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 6),
      child: Text(b.t, style: const TextStyle(color: kGold, fontSize: 19, fontWeight: FontWeight.bold)),
    );
  }
  if (b is P) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Text.rich(TextSpan(children: rich(b.t, _body))),
    );
  }
  if (b is F) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      decoration: BoxDecoration(
        color: kPrimary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: kPrimary.withValues(alpha: 0.45)),
      ),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Text(b.t,
            textAlign: TextAlign.center,
            style: const TextStyle(color: kGold, fontSize: 17, height: 1.7, fontWeight: FontWeight.w500)),
      ),
    );
  }
  if (b is B) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        children: [
          for (final it in b.items)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 4, left: 8),
                    child: Text('◆', style: TextStyle(color: kPrimary, fontSize: 12)),
                  ),
                  Expanded(child: Text.rich(TextSpan(children: rich(it, _body)))),
                ],
              ),
            ),
        ],
      ),
    );
  }
  if (b is Tip) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: kGold.withValues(alpha: 0.08),
        border: const BorderDirectional(start: BorderSide(color: kGold, width: 4)),
      ),
      child: Text.rich(TextSpan(children: rich(b.t, _body.copyWith(fontSize: 15)))),
    );
  }
  if (b is Tbl) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Table(
        border: TableBorder.all(color: kPrimary.withValues(alpha: 0.4), borderRadius: BorderRadius.circular(8)),
        children: [
          for (int i = 0; i < b.rows.length; i++)
            TableRow(
              decoration: BoxDecoration(color: i == 0 ? kPrimary.withValues(alpha: 0.2) : null),
              children: [
                for (final c in b.rows[i])
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text.rich(TextSpan(children: rich(c, _body)), textAlign: TextAlign.center),
                  ),
              ],
            ),
        ],
      ),
    );
  }
  return const SizedBox.shrink();
}

// ═══════════════════════════ الشاشة الرئيسية ═══════════════════════════
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Store.instance,
          builder: (context, _) {
            final st = Store.instance;
            final total = allLessons.fold<int>(0, (s, l) => s + l.quiz.length);
            final done = allLessons.fold<int>(0, (s, l) => s + st.solvedIn(l));
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF1E1B4B), Color(0xFF4F46E5), Color(0xFF9333EA)],
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                    ),
                  ),
                  child: Column(
                    children: [
                      const Text('🎓', style: TextStyle(fontSize: 44)),
                      const SizedBox(height: 6),
                      const Text('أكاديمية المعرفة',
                          style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 6),
                      const Text('منهج تأسيسي متقدم: افهم من أين يأتي كل قانون، لا تحفظه فقط',
                          textAlign: TextAlign.center, style: TextStyle(color: Colors.white70, fontSize: 14)),
                      const SizedBox(height: 18),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: total == 0 ? 0 : done / total,
                          minHeight: 10,
                          backgroundColor: Colors.white24,
                          color: kGold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text('🏆 أنجزت $done من $total سؤالًا · المحاولات: ${st.attempts}',
                          style: const TextStyle(color: Colors.white, fontSize: 13)),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                for (final s in subjects) _SubjectCard(s),
                const SizedBox(height: 8),
                Center(
                  child: TextButton.icon(
                    onPressed: () => _confirmReset(context),
                    icon: const Icon(Icons.restart_alt, color: kMuted, size: 18),
                    label: const Text('إعادة ضبط التقدّم', style: TextStyle(color: kMuted)),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  void _confirmReset(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: kCard,
        title: const Text('إعادة ضبط التقدّم؟'),
        content: const Text('سيُمسح سجل الإجابات الصحيحة والمحاولات.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          TextButton(
            onPressed: () {
              Store.instance.resetProgress();
              Navigator.pop(ctx);
            },
            child: const Text('نعم، امسح', style: TextStyle(color: kRed)),
          ),
        ],
      ),
    );
  }
}

class _SubjectCard extends StatelessWidget {
  final Subject s;
  const _SubjectCard(this.s);

  @override
  Widget build(BuildContext context) {
    final st = Store.instance;
    final total = s.lessons.fold<int>(0, (a, l) => a + l.quiz.length);
    final done = s.lessons.fold<int>(0, (a, l) => a + st.solvedIn(l));
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: kCard,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => LessonListScreen(subject: s))),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: s.color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(s.emoji, style: const TextStyle(fontSize: 32)),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.name, style: const TextStyle(color: kText, fontSize: 20, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 2),
                      Text('${s.lessons.length} دروس · ${s.tagline}',
                          style: const TextStyle(color: kMuted, fontSize: 13)),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: total == 0 ? 0 : done / total,
                          minHeight: 6,
                          backgroundColor: Colors.white10,
                          color: s.color,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.chevron_left, color: kMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════ قائمة الدروس ═══════════════════════════
class LessonListScreen extends StatelessWidget {
  final Subject subject;
  const LessonListScreen({super.key, required this.subject});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('${subject.emoji} ${subject.name}')),
      body: ListenableBuilder(
        listenable: Store.instance,
        builder: (context, _) => ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: subject.lessons.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            final l = subject.lessons[i];
            final solved = Store.instance.solvedIn(l);
            final complete = solved == l.quiz.length;
            return Material(
              color: kCard,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => LessonScreen(subject: subject, index: i))),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: complete ? kGold : subject.color.withValues(alpha: 0.2),
                        child: Text('${i + 1}',
                            style: TextStyle(
                                color: complete ? kBg : subject.color, fontWeight: FontWeight.bold, fontSize: 16)),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(l.title,
                            style: const TextStyle(color: kText, fontSize: 16, fontWeight: FontWeight.w600)),
                      ),
                      if (l.slider != null)
                        const Padding(
                          padding: EdgeInsets.only(left: 8),
                          child: Icon(Icons.tune, color: kMuted, size: 18),
                        ),
                      complete
                          ? const Icon(Icons.verified, color: kGold)
                          : Text('$solved/${l.quiz.length}', style: const TextStyle(color: kMuted)),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

// ═══════════════════════════ شاشة الدرس ═══════════════════════════
class LessonScreen extends StatelessWidget {
  final Subject subject;
  final int index;
  const LessonScreen({super.key, required this.subject, required this.index});

  @override
  Widget build(BuildContext context) {
    final lesson = subject.lessons[index];
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(lesson.title, style: const TextStyle(fontSize: 17)),
          bottom: const TabBar(
            indicatorColor: kGold,
            labelColor: kGold,
            unselectedLabelColor: kMuted,
            tabs: [Tab(text: '📖 الشرح'), Tab(text: '📝 الاختبار'), Tab(text: '🤖 الأستاذ')],
          ),
        ),
        body: TabBarView(
          children: [
            ExplainTab(subject: subject, index: index),
            QuizTab(lesson: lesson),
            TutorTab(lesson: lesson),
          ],
        ),
      ),
    );
  }
}

class ExplainTab extends StatefulWidget {
  final Subject subject;
  final int index;
  const ExplainTab({super.key, required this.subject, required this.index});

  @override
  State<ExplainTab> createState() => _ExplainTabState();
}

class _ExplainTabState extends State<ExplainTab> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final lesson = widget.subject.lessons[widget.index];
    final hasNext = widget.index + 1 < widget.subject.lessons.length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        PlotCard(lesson: lesson),
        ...lesson.body.map(buildBlock),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                    backgroundColor: kPrimary, padding: const EdgeInsets.symmetric(vertical: 14)),
                onPressed: () => DefaultTabController.of(context).animateTo(1),
                icon: const Icon(Icons.quiz),
                label: const Text('اختبر نفسك'),
              ),
            ),
            if (hasNext) const SizedBox(width: 10),
            if (hasNext)
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                      foregroundColor: kGold,
                      side: const BorderSide(color: kGold),
                      padding: const EdgeInsets.symmetric(vertical: 14)),
                  onPressed: () => Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                        builder: (_) => LessonScreen(subject: widget.subject, index: widget.index + 1)),
                  ),
                  icon: const Icon(Icons.arrow_back),
                  label: const Text('الدرس التالي'),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class PlotCard extends StatefulWidget {
  final Lesson lesson;
  const PlotCard({super.key, required this.lesson});

  @override
  State<PlotCard> createState() => _PlotCardState();
}

class _PlotCardState extends State<PlotCard> {
  late double v = widget.lesson.slider?.init ?? 0.0;

  @override
  Widget build(BuildContext context) {
    final sl = widget.lesson.slider;
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 10, 6, 6),
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        children: [
          AspectRatio(
            aspectRatio: 1.25,
            child: CustomPaint(painter: PlotPainter(widget.lesson.plot(v))),
          ),
          if (sl != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
              child: Row(
                children: [
                  const Icon(Icons.tune, color: kGold, size: 18),
                  const SizedBox(width: 6),
                  Text(sl.label, style: const TextStyle(color: kMuted, fontSize: 13)),
                  Expanded(
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Slider(
                        value: v.clamp(sl.min, sl.max).toDouble(),
                        min: sl.min,
                        max: sl.max,
                        divisions: sl.divisions,
                        activeColor: kGold,
                        inactiveColor: Colors.white12,
                        onChanged: (x) => setState(() => v = x),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 64,
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(sl.fmt(v),
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: kGold, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ═══════════════════════════ الاختبار ═══════════════════════════
class QuizTab extends StatefulWidget {
  final Lesson lesson;
  const QuizTab({super.key, required this.lesson});

  @override
  State<QuizTab> createState() => _QuizTabState();
}

class _QuizTabState extends State<QuizTab> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  int idx = 0;
  List<int> order = [];
  int? selected;
  bool checked = false;
  bool revealed = false;

  @override
  void initState() {
    super.initState();
    _setup();
  }

  void _setup() {
    final q = widget.lesson.quiz[idx];
    order = List<int>.generate(q.choices.length, (i) => i)..shuffle();
    selected = null;
    checked = false;
    revealed = false;
  }

  bool get isCorrect => selected == 0;

  void _check() {
    if (selected == null) return;
    setState(() => checked = true);
    Store.instance.recordAnswer(widget.lesson.id, idx, isCorrect);
  }

  void _next() {
    setState(() {
      idx = (idx + 1) % widget.lesson.quiz.length;
      _setup();
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final q = widget.lesson.quiz[idx];
    final n = widget.lesson.quiz.length;
    final solvedHere = Store.instance.solved.contains('${widget.lesson.id}|$idx');
    final showAnswer = (checked && isCorrect) || revealed;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Text('السؤال ${idx + 1} من $n', style: const TextStyle(color: kMuted)),
            const Spacer(),
            if (solvedHere) const Icon(Icons.verified, color: kGold, size: 20),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(16)),
          child: Text('❓ ${q.q}',
              style: const TextStyle(color: kText, fontSize: 18, fontWeight: FontWeight.w600, height: 1.6)),
        ),
        const SizedBox(height: 14),
        for (final ci in order) _option(q, ci, showAnswer),
        const SizedBox(height: 14),
        if (!checked)
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kPrimary, padding: const EdgeInsets.symmetric(vertical: 14)),
            onPressed: selected == null ? null : _check,
            child: const Text('تحقق من إجابتي ✨', style: TextStyle(fontSize: 16)),
          ),
        if (checked && !isCorrect && !revealed) ...[
          _feedback(false, "ليست الإجابة الصحيحة. ارجع إلى الشرح وحاول **اشتقاق** الجواب بدل تخمينه، أو اسأل الأستاذ الذكي عن الفكرة."),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => setState(() {
                    checked = false;
                    selected = null;
                  }),
                  child: const Text('حاول مرة أخرى'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextButton(
                  onPressed: () => setState(() => revealed = true),
                  child: const Text('أظهر الحل', style: TextStyle(color: kMuted)),
                ),
              ),
            ],
          ),
        ],
        if (showAnswer) ...[
          _feedback(true, '${checked && isCorrect ? "أحسنت! " : ""}${q.explain}'),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: kGold, foregroundColor: kBg,
                padding: const EdgeInsets.symmetric(vertical: 14)),
            onPressed: _next,
            icon: const Icon(Icons.arrow_back),
            label: Text(n > 1 ? 'السؤال التالي' : 'أعد السؤال'),
          ),
        ],
      ],
    );
  }

  Widget _option(Q q, int ci, bool showAnswer) {
    final isSel = selected == ci;
    Color border = Colors.white12;
    Color bg = kCard;
    IconData? icon;
    if (showAnswer && ci == 0) {
      border = kGreen;
      bg = kGreen.withValues(alpha: 0.12);
      icon = Icons.check_circle;
    } else if (checked && isSel && ci != 0) {
      border = kRed;
      bg = kRed.withValues(alpha: 0.12);
      icon = Icons.cancel;
    } else if (isSel) {
      border = kPrimary;
      bg = kPrimary.withValues(alpha: 0.15);
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: checked ? null : () => setState(() => selected = ci),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: border, width: 1.6),
            ),
            child: Row(
              children: [
                Icon(isSel ? Icons.radio_button_checked : Icons.radio_button_off,
                    color: isSel ? kPrimary : kMuted, size: 20),
                const SizedBox(width: 12),
                Expanded(child: Text(q.choices[ci], style: const TextStyle(color: kText, fontSize: 16))),
                if (icon != null) Icon(icon, color: border),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _feedback(bool ok, String text) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: (ok ? kGreen : kRed).withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: (ok ? kGreen : kRed).withValues(alpha: 0.5)),
      ),
      child: Text.rich(TextSpan(children: [
        TextSpan(text: ok ? '✅ ' : '❌ '),
        ...rich(text, _body.copyWith(fontSize: 15)),
      ])),
    );
  }
}

// ═══════════════════════════ الأستاذ الذكي ═══════════════════════════
class GeminiError implements Exception {
  final int code;
  final String message;
  GeminiError(this.code, this.message);
}

Future<String> askGemini(String key, String system, List<ChatMsg> history) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
  try {
    final uri = Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/$kGeminiModel:generateContent');
    final req = await client.postUrl(uri);
    req.headers.contentType = ContentType.json;
    req.headers.set('x-goog-api-key', key);
    final contents = [
      for (final m in history)
        if (!m.error)
          {
            'role': m.user ? 'user' : 'model',
            'parts': [
              {'text': m.text}
            ]
          }
    ];
    req.add(utf8.encode(jsonEncode({
      'system_instruction': {
        'parts': [
          {'text': system}
        ]
      },
      'contents': contents,
      'generationConfig': {'temperature': 0.6},
    })));
    final res = await req.close().timeout(const Duration(seconds: 120));
    final body = await res.transform(utf8.decoder).join();
    dynamic j;
    try {
      j = jsonDecode(body);
    } catch (_) {
      j = null;
    }
    if (res.statusCode != 200) {
      String msg = body;
      if (j is Map && j['error'] is Map) msg = '${j['error']['message']}';
      throw GeminiError(res.statusCode, msg);
    }
    dynamic parts;
    if (j is Map && j['candidates'] is List && (j['candidates'] as List).isNotEmpty) {
      final content = j['candidates'][0]['content'];
      if (content is Map) parts = content['parts'];
    }
    if (parts is! List) return '';
    return parts.map((p) => (p is Map ? p['text'] ?? '' : '').toString()).join().replaceAll(r'$', '');
  } finally {
    client.close(force: true);
  }
}

class TutorTab extends StatefulWidget {
  final Lesson lesson;
  const TutorTab({super.key, required this.lesson});

  @override
  State<TutorTab> createState() => _TutorTabState();
}

class _TutorTabState extends State<TutorTab> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  final _input = TextEditingController();
  final _keyInput = TextEditingController();
  final _scroll = ScrollController();
  bool loading = false;
  bool editingKey = false;

  List<ChatMsg> get msgs => Store.instance.chats.putIfAbsent(widget.lesson.id, () => <ChatMsg>[]);

  static const suggestions = [
    'اشتق لي النتيجة الأساسية في الدرس خطوة بخطوة',
    'ما الحدس الفيزيائي أو الهندسي وراء هذه الفكرة؟',
    'أعطني مسألة متقدمة على الدرس ولا تحلها لي',
    'ما الأخطاء الشائعة في فهم هذا الموضوع؟',
  ];

  String get _system => '''أنت أستاذ جامعي عربي في الفيزياء والرياضيات، تدرّس منهجًا تأسيسيًا متقدمًا لطالب طموح يريد فهمًا عميقًا يتجاوز المناهج المدرسية القائمة على الحفظ.
قواعدك:
- ابنِ كل فكرة من أسسها: التعريف الدقيق، ثم الاشتقاق أو البرهان، ثم الحدس الفيزيائي أو الهندسي، ثم مثال.
- لا تعطِ قانونًا دون أن تبيّن من أين جاء وما شروط صحته وحدوده.
- إذا أخطأ الطالب فصحّح الفكرة بلطف وبوضوح، ولا تجامله.
- اختم غالبًا بسؤال تفكير قصير يدفع الطالب للخطوة التالية.
- اكتب بالعربية الفصحى الواضحة.
قواعد التنسيق (مهمة جدًا لأن التطبيق لا يعرض LaTeX):
- لا تستخدم LaTeX ولا علامة الدولار إطلاقًا.
- اكتب الرموز مباشرة بيونيكود: √ ² ³ π θ ω Δ ∫ Σ → ⇒ ≈ ≤ ≥ ∞ · ×، واستخدم ^ للأسس المعقدة.
- ضع كل معادلة بين علامتي ` (backtick) مثل `F = m·a`.
- استخدم **نجمتين** للتغليظ فقط، وفقرات قصيرة، وقوائم تبدأ بـ "- ".

الدرس الحالي: ${widget.lesson.title}
${widget.lesson.plainText()}''';

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _input.text).trim();
    if (text.isEmpty || loading) return;
    _input.clear();
    setState(() {
      msgs.add(ChatMsg(true, text));
      loading = true;
    });
    _toBottom();
    String reply;
    bool err = false;
    try {
      reply = await askGemini(Store.instance.apiKey, _system, msgs);
      if (reply.trim().isEmpty) {
        reply = '🤔 لم أتلقَّ ردًا، حاول إعادة صياغة السؤال.';
        err = true;
      }
    } on GeminiError catch (e) {
      err = true;
      final m = e.message.toLowerCase();
      if (e.code == 429 || m.contains('quota')) {
        reply = '⏳ تجاوزت الحد المسموح مؤقتًا، انتظر دقيقة ثم حاول مجددًا.';
      } else if (m.contains('api key') || m.contains('api_key') || e.code == 401 || e.code == 403) {
        reply = '❌ المفتاح غير صالح. اضغط «تغيير المفتاح» وتأكد من نسخه كاملًا.';
      } else if (e.code == 404) {
        reply = '⚠️ النموذج $kGeminiModel غير متاح. غيّر قيمة kGeminiModel في الكود إلى نموذج أحدث.';
      } else {
        reply = '⚠️ خطأ (${e.code}): ${e.message}';
      }
    } on SocketException {
      err = true;
      reply = '📡 لا يوجد اتصال بالإنترنت.';
    } on TimeoutException {
      err = true;
      reply = '⌛ انتهت مهلة الاتصال، حاول مجددًا.';
    } catch (e) {
      err = true;
      reply = '⚠️ حدث خطأ: $e';
    }
    if (!mounted) return;
    setState(() {
      msgs.add(ChatMsg(false, reply, error: err));
      loading = false;
    });
    _toBottom();
  }

  void _toBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      }
    });
  }

  @override
  void dispose() {
    _input.dispose();
    _keyInput.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (Store.instance.apiKey.isEmpty || editingKey) return _keySetup();
    return Column(
      children: [
        Expanded(
          child: msgs.isEmpty
              ? ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    const SizedBox(height: 10),
                    const Center(child: Text('🤖', style: TextStyle(fontSize: 48))),
                    const SizedBox(height: 8),
                    const Text('اسألني عن أي اشتقاق أو برهان أو فكرة في هذا الدرس',
                        textAlign: TextAlign.center, style: TextStyle(color: kMuted, fontSize: 15)),
                    const SizedBox(height: 20),
                    for (final s in suggestions)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: kText,
                            side: BorderSide(color: kPrimary.withValues(alpha: 0.5)),
                            padding: const EdgeInsets.all(14),
                            alignment: AlignmentDirectional.centerStart,
                          ),
                          onPressed: () => _send(s),
                          child: Text('💬 $s'),
                        ),
                      ),
                  ],
                )
              : ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.all(12),
                  itemCount: msgs.length + (loading ? 1 : 0),
                  itemBuilder: (context, i) {
                    if (i == msgs.length) return _bubble(ChatMsg(false, '✍️ الأستاذ يكتب…'));
                    return _bubble(msgs[i]);
                  },
                ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
          decoration: const BoxDecoration(color: kCard, border: Border(top: BorderSide(color: Colors.white10))),
          child: SafeArea(
            top: false,
            child: Row(
              children: [
                IconButton(
                  tooltip: 'تغيير المفتاح',
                  onPressed: () => setState(() {
                    editingKey = true;
                    _keyInput.text = Store.instance.apiKey;
                  }),
                  icon: const Icon(Icons.key, color: kMuted),
                ),
                Expanded(
                  child: TextField(
                    controller: _input,
                    minLines: 1,
                    maxLines: 5,
                    style: const TextStyle(color: kText),
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(),
                    decoration: InputDecoration(
                      hintText: 'اكتب سؤالك العميق هنا...',
                      hintStyle: const TextStyle(color: kMuted),
                      filled: true,
                      fillColor: kBg,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                IconButton.filled(
                  style: IconButton.styleFrom(backgroundColor: kPrimary),
                  onPressed: loading ? null : () => _send(),
                  icon: loading
                      ? const SizedBox(
                          width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.send, color: Colors.white),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _bubble(ChatMsg m) {
    return Align(
      alignment: m.user ? AlignmentDirectional.centerStart : AlignmentDirectional.centerEnd,
      child: Container(
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.86),
        margin: const EdgeInsets.symmetric(vertical: 5),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: m.user ? kPrimary.withValues(alpha: 0.85) : (m.error ? kRed.withValues(alpha: 0.12) : kCard2),
          borderRadius: BorderRadius.circular(16),
        ),
        child: SelectableText.rich(
          TextSpan(children: rich(m.text, _body.copyWith(fontSize: 15.5, color: m.user ? Colors.white : kText))),
        ),
      ),
    );
  }

  Widget _keySetup() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const SizedBox(height: 10),
        const Center(child: Text('🔑', style: TextStyle(fontSize: 48))),
        const SizedBox(height: 10),
        const Text('أدخل مفتاح Gemini API المجاني',
            textAlign: TextAlign.center, style: TextStyle(color: kText, fontSize: 19, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const Text(
          'احصل عليه مجانًا من موقع Google AI Studio:\naistudio.google.com ← Get API key\nيُحفظ المفتاح على جهازك فقط.',
          textAlign: TextAlign.center,
          style: TextStyle(color: kMuted, height: 1.7),
        ),
        const SizedBox(height: 20),
        Directionality(
          textDirection: TextDirection.ltr,
          child: TextField(
            controller: _keyInput,
            obscureText: true,
            style: const TextStyle(color: kText),
            decoration: InputDecoration(
              hintText: 'AIzaSy...',
              hintStyle: const TextStyle(color: kMuted),
              filled: true,
              fillColor: kCard,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
        const SizedBox(height: 14),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: kPrimary, padding: const EdgeInsets.symmetric(vertical: 14)),
          onPressed: () {
            if (_keyInput.text.trim().isEmpty) return;
            Store.instance.setKey(_keyInput.text);
            setState(() => editingKey = false);
          },
          child: const Text('حفظ والبدء', style: TextStyle(fontSize: 16)),
        ),
        if (editingKey && Store.instance.apiKey.isNotEmpty)
          TextButton(onPressed: () => setState(() => editingKey = false), child: const Text('إلغاء')),
      ],
    );
  }
}
