import 'package:flutter/material.dart';
import 'locale.dart';
import 'services.dart';
import 'ui.dart';

String _t(String ar, String en) => AppLocale.isEnglish ? en : ar;

const _fard = ['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'];
String _fardName(String k) {
  switch (k) {
    case 'Fajr':
      return _t('الفجر', 'Fajr');
    case 'Dhuhr':
      return _t('الظهر', 'Dhuhr');
    case 'Asr':
      return _t('العصر', 'Asr');
    case 'Maghrib':
      return _t('المغرب', 'Maghrib');
    default:
      return _t('العشاء', 'Isha');
  }
}

// ───────────────────────── 3) عدّاد قضاء الصلوات والصيام ─────────────────────────
class QadaPage extends StatefulWidget {
  const QadaPage({super.key});
  @override
  State<QadaPage> createState() => _QadaPageState();
}

class _QadaPageState extends State<QadaPage> {
  static const _keys = ['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha', 'Fast'];

  int _get(String k) => Store.p.getInt('qada_$k') ?? 0;

  Future<void> _set(String k, int v) async {
    await Store.p.setInt('qada_$k', v < 0 ? 0 : v);
    if (mounted) setState(() {});
  }

  Future<void> _add(String k, String title) async {
    final r = await showDialog<int>(context: context, builder: (_) => _NumDialog(title: title));
    if (r != null && r > 0) await _set(k, _get(k) + r);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_t('عدّاد القضاء', 'Qada Counter'))),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        Panel(
          child: Text(
              _t('سجّل ما عليك من صلوات وأيام صيام فائتة، واضغط «−» كلما قضيت واحدة.',
                  'Record missed prayers and fasting days, and press “−” each time you make one up.'),
              style: TextStyle(color: Theme.of(context).hintColor)),
        ),
        for (final k in _keys)
          Panel(
            child: Row(children: [
              Expanded(
                child: Text(k == 'Fast' ? _t('أيام الصيام', 'Fasting days') : _fardName(k),
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              ),
              IconButton(icon: const Icon(Icons.remove_circle_outline_rounded), onPressed: _get(k) > 0 ? () => _set(k, _get(k) - 1) : null),
              SizedBox(width: 44, child: Text(arNum(_get(k)), textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
              IconButton(icon: const Icon(Icons.add_circle_outline_rounded), onPressed: () => _set(k, _get(k) + 1)),
              IconButton(
                tooltip: _t('إضافة عدد', 'Add number'),
                icon: const Icon(Icons.playlist_add_rounded),
                onPressed: () => _add(k, k == 'Fast' ? _t('أيام الصيام', 'Fasting days') : _fardName(k)),
              ),
            ]),
          ),
      ]),
    );
  }
}

class _NumDialog extends StatefulWidget {
  final String title;
  const _NumDialog({required this.title});
  @override
  State<_NumDialog> createState() => _NumDialogState();
}

class _NumDialogState extends State<_NumDialog> {
  final _c = TextEditingController();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _c,
        autofocus: true,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(hintText: _t('العدد', 'Number')),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(_t('إلغاء', 'Cancel'))),
        FilledButton(
          onPressed: () => Navigator.pop(context, int.tryParse(_c.text.trim())),
          child: Text(_t('إضافة', 'Add')),
        ),
      ],
    );
  }
}
