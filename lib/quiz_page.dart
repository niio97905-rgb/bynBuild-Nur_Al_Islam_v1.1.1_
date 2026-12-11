import 'package:flutter/material.dart';
import 'locale.dart';
import 'quiz_data.dart';
import 'services.dart';
import 'ui.dart';

String _t(String ar, String en) => AppLocale.isEnglish ? en : ar;

const _dailyCount = 5;
int _points(int level) => (level + 1) * 10;
List<String> get _categories => AppLocale.isEnglish
    ? const ['Quran', 'Prophets', 'Seerah', 'Hadith']
    : const ['القرآن', 'الأنبياء', 'السيرة', 'الأحاديث'];
List<String> get _levels =>
    AppLocale.isEnglish ? const ['Easy', 'Medium', 'Hard'] : const ['سهل', 'متوسط', 'صعب'];

String _dayKey() {
  final n = DateTime.now();
  return 'quizDaily_${n.year}_${n.month}_${n.day}';
}

/// أسئلة اليوم: ترتيب ثابت للبنك يتقدّم كل يوم، فلا تتكرر الأسئلة في أيام متتالية.
List<int> _dailyIds() {
  final order = List<int>.generate(quizBank.length, (i) => i);
  // A small fixed LCG keeps the daily sequence stable across Dart versions.
  var state = 7;
  int nextRandom(int max) {
    state = (state * 1103515245 + 12345) & 0x7fffffff;
    return state % max;
  }
  for (var i = order.length - 1; i > 0; i--) {
    final j = nextRandom(i + 1);
    final v = order[i];
    order[i] = order[j];
    order[j] = v;
  }
  final n = DateTime.now();
  final day = DateTime.utc(n.year, n.month, n.day).difference(DateTime.utc(2024)).inDays;
  return [for (var i = 0; i < _dailyCount; i++) order[(day * _dailyCount + i) % order.length]];
}

class QuizPage extends StatefulWidget {
  const QuizPage({super.key});
  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<QuizPage> {
  int _level = 0;
  int _category = -1;

  Future<void> _open(List<int> ids, {bool daily = false}) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => QuizSession(ids: ids, daily: daily)));
    if (mounted) setState(() {});
  }

  void _start() {
    final ids = [
      for (var i = 0; i < quizBank.length; i++)
        if (quizBank[i].level == _level && (_category < 0 || quizBank[i].category == _category)) i,
    ]..shuffle();
    _open(ids.take(10).toList());
  }

  Widget _stat(String label, int value) => Expanded(
        child: Column(children: [
          Text(arNum(value), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: kGold)),
          Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, color: Colors.grey)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final done = (Store.p.getStringList(_dayKey()) ?? []).length;
    return Scaffold(
      appBar: AppBar(title: Text(AppLocale.tr('الاختبارات الإسلامية'))),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        Panel(
          child: Row(children: [
            _stat(_t('مجموع النقاط', 'Total points'), Store.p.getInt('quizPoints') ?? 0),
            _stat(_t('إجابات صحيحة', 'Correct'), Store.p.getInt('quizCorrect') ?? 0),
            _stat(_t('أسئلة مجابة', 'Answered'), Store.p.getInt('quizAnswered') ?? 0),
          ]),
        ),
        Panel(
          gradient: const LinearGradient(colors: [kGreen, Color(0xFF0F7A57)]),
          onTap: () => _open(_dailyIds(), daily: true),
          child: Row(children: [
            const Icon(Icons.today_rounded, color: kGold),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_t('تحدي الأسئلة اليومي', 'Daily question challenge'),
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                Text(
                  done >= _dailyCount
                      ? _t('أنجزت تحدي اليوم، عُد غدًا ✓', 'Completed today, come back tomorrow ✓')
                      : _t('${arNum(_dailyCount)} أسئلة جديدة • أنجزت ${arNum(done)}', '$_dailyCount new questions • $done done'),
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ]),
            ),
            const Icon(Icons.chevron_left_rounded, color: Colors.white),
          ]),
        ),
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_t('مستوى الصعوبة', 'Difficulty'), style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, children: [
              for (var i = 0; i < 3; i++)
                ChoiceChip(label: Text(_levels[i]), selected: _level == i, onSelected: (_) => setState(() => _level = i)),
            ]),
            const SizedBox(height: 14),
            Text(_t('القسم', 'Category'), style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 4, children: [
              for (var i = -1; i < 4; i++)
                ChoiceChip(
                  label: Text(i < 0 ? _t('متنوع', 'Mixed') : _categories[i]),
                  selected: _category == i,
                  onSelected: (_) => setState(() => _category = i),
                ),
            ]),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _start,
                icon: const Icon(Icons.play_arrow_rounded),
                label: Text(_t('ابدأ الاختبار', 'Start quiz')),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}

class QuizSession extends StatefulWidget {
  final List<int> ids;
  final bool daily;
  const QuizSession({super.key, required this.ids, required this.daily});
  @override
  State<QuizSession> createState() => _QuizSessionState();
}

class _QuizSessionState extends State<QuizSession> {
  // ترتيب الخيارات؛ الرقم 0 هو الإجابة الصحيحة.
  late final List<List<int>> _orders = [for (final _ in widget.ids) [0, 1, 2, 3]..shuffle()];
  late final String _key = _dayKey();
  late final List<int> _answers = widget.daily
      ? [for (final s in Store.p.getStringList(_key) ?? <String>[]) int.tryParse(s) ?? 1]
      : [];
  late int _i = _answers.length;

  Future<void> _answer(int choice) async {
    if (_answers.length > _i) return;
    final q = quizBank[widget.ids[_i]];
    setState(() => _answers.add(choice));
    // Persist the daily answer first so an interrupted write cannot count it twice.
    if (widget.daily) {
      await Store.p.setStringList(_key, [for (final a in _answers) '$a']);
    }
    await Store.p.setInt('quizAnswered', (Store.p.getInt('quizAnswered') ?? 0) + 1);
    if (choice == 0) {
      await Store.p.setInt('quizCorrect', (Store.p.getInt('quizCorrect') ?? 0) + 1);
      await Store.p.setInt('quizPoints', (Store.p.getInt('quizPoints') ?? 0) + _points(q.level));
    }
  }

  Widget _result() {
    var correct = 0, score = 0;
    for (var i = 0; i < widget.ids.length; i++) {
      if (_answers[i] == 0) {
        correct++;
        score += _points(quizBank[widget.ids[i]].level);
      }
    }
    return ListView(padding: const EdgeInsets.all(14), children: [
      Panel(
        child: SizedBox(
          width: double.infinity,
          child: Column(children: [
            const Icon(Icons.emoji_events_rounded, color: kGold, size: 54),
            Text(_t('نتيجتك: ${arNum(correct)} من ${arNum(widget.ids.length)}', 'Score: $correct of ${widget.ids.length}'),
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
            Text(_t('النقاط المكتسبة: ${arNum(score)}', 'Points earned: $score')),
          ]),
        ),
      ),
      for (var i = 0; i < widget.ids.length; i++) _review(quizBank[widget.ids[i]], _answers[i]),
      FilledButton(onPressed: () => Navigator.pop(context), child: Text(_t('العودة', 'Back'))),
    ]);
  }

  Widget _review(QuizQuestion q, int answer) {
    final d = AppLocale.isEnglish ? q.en : q.ar;
    return Panel(
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(answer == 0 ? Icons.check_circle_rounded : Icons.cancel_rounded,
            color: answer == 0 ? Colors.green : Colors.redAccent),
        const SizedBox(width: 10),
        Expanded(child: Text('${d[0]}\n${_t('الصحيحة', 'Answer')}: ${d[1]}\n${d[5]}')),
      ]),
    );
  }

  Widget _question() {
    final q = quizBank[widget.ids[_i]];
    final d = AppLocale.isEnglish ? q.en : q.ar;
    final chosen = _answers.length > _i ? _answers[_i] : null;
    return ListView(padding: const EdgeInsets.all(14), children: [
      LinearProgressIndicator(value: (_i + 1) / widget.ids.length),
      const SizedBox(height: 10),
      Text(
        '${arNum(_i + 1)} / ${arNum(widget.ids.length)} • ${_categories[q.category]} • ${_levels[q.level]} • ${arNum(_points(q.level))} ${_t('نقطة', 'pts')}',
        style: const TextStyle(color: Colors.grey, fontSize: 12),
      ),
      const SizedBox(height: 10),
      Panel(child: Text(d[0], style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold, height: 1.7))),
      for (final o in _orders[_i])
        Panel(
          onTap: chosen == null ? () => _answer(o) : null,
          child: Row(children: [
            Expanded(child: Text(d[o + 1], style: const TextStyle(fontSize: 16))),
            if (chosen != null && o == 0) const Icon(Icons.check_circle_rounded, color: Colors.green),
            if (chosen != null && o == chosen && o != 0) const Icon(Icons.cancel_rounded, color: Colors.redAccent),
          ]),
        ),
      if (chosen != null) ...[
        Panel(
          child: Text(
            '${chosen == 0 ? _t('إجابة صحيحة ✓', 'Correct ✓') : '${_t('الإجابة الصحيحة', 'Correct answer')}: ${d[1]}'}\n${d[5]}',
            style: const TextStyle(height: 1.7),
          ),
        ),
        FilledButton(
          onPressed: () => setState(() => _i++),
          child: Text(_i + 1 < widget.ids.length ? _t('السؤال التالي', 'Next question') : _t('عرض النتيجة', 'Show result')),
        ),
      ],
    ]);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(widget.daily ? _t('تحدي اليوم للأسئلة', 'Daily questions') : _t('الاختبار', 'Quiz')),
        ),
        body: _i >= widget.ids.length ? _result() : _question(),
      );
}
