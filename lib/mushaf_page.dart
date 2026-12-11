import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'locale.dart';
import 'services.dart';
import 'ui.dart';

class MushafPage extends StatefulWidget {
  final int initialPage;
  const MushafPage({super.key, this.initialPage = 1});

  @override
  State<MushafPage> createState() => _MushafPageState();
}

class _MushafPageState extends State<MushafPage> {
  late final PageController _controller;
  late int _page;
  bool _hifz = false;
  final Set<int> _revealed = {};
  final Map<int, Future<Map<String, dynamic>>> _data = {};
  final Map<int, Future<File>> _images = {};

  @override
  void initState() {
    super.initState();
    _page = widget.initialPage.clamp(1, 604).toInt();
    _controller = PageController(initialPage: _page - 1);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>> _pageData(int page) =>
      _data.putIfAbsent(page, () => Quran.page(page));

  Future<File> _pageImage(int page) => _images.putIfAbsent(page, () async {
        final file = File('${Store.dir.path}/mushaf_page_$page.png');
        if (await file.exists() && await file.length() > 1000) return file;
        final url = 'https://raw.githubusercontent.com/Miftah-Fentaw/Quran-Images/main/png/$page.png';
        final response = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 30));
        if (response.statusCode != 200 || response.bodyBytes.length < 1000) {
          throw Exception(AppLocale.tr('تعذّر تحميل صورة الصفحة'));
        }
        await file.writeAsBytes(response.bodyBytes, flush: true);
        return file;
      });

  void _go(int page) {
    final target = page.clamp(1, 604).toInt();
    _controller.animateToPage(target - 1,
        duration: const Duration(milliseconds: 260), curve: Curves.easeOut);
  }

  Widget _hifzList(List ayahs) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
      itemCount: ayahs.length,
      separatorBuilder: (_, __) => const Divider(height: 18),
      itemBuilder: (context, index) {
        final ayah = ayahs[index] as Map;
        final id = ayah['number'] as int;
        final revealed = _revealed.contains(id);
        final surah = ayah['surah'] as Map?;
        final heading = '${surah?['name'] ?? ''} • ${arNum(ayah['numberInSurah'])}';
        return InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => setState(() {
            if (revealed) {
              _revealed.remove(id);
            } else {
              _revealed.add(id);
            }
          }),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(heading, style: TextStyle(color: kGold, fontSize: 12, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text(
                revealed ? '${ayah['text']}' : 'ــــــــــــــــــــــــــــــــــــــــــــــــــــ',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 21, height: 1.9, color: revealed ? null : Colors.grey),
              ),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Text(AppLocale.tr(revealed ? 'إخفاء الآية' : 'إظهار الآية'),
                    style: const TextStyle(fontSize: 11, color: Colors.grey)),
              ),
            ]),
          ),
        );
      },
    );
  }

  Widget _pageBody(int page) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _pageData(page),
      builder: (context, data) {
        if (data.hasError) return ErrorBox(msg: errMsg(data.error!), onRetry: () => setState(() => _data.remove(page)));
        if (!data.hasData) return const Center(child: CircularProgressIndicator());
        final ayahs = data.data!['ayahs'] as List;
        if (_hifz) return _hifzList(ayahs);
        return FutureBuilder<File>(
          future: _pageImage(page),
          builder: (context, image) {
            if (image.hasError) {
              return ErrorBox(msg: errMsg(image.error!), onRetry: () => setState(() => _images.remove(page)));
            }
            if (!image.hasData) return const Center(child: CircularProgressIndicator());
            return InteractiveViewer(
              minScale: 1,
              maxScale: 4,
              child: SizedBox.expand(
                child: Center(
                  child: Image.file(image.data!, fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => Center(child: Text(AppLocale.tr('تعذّر عرض صورة الصفحة')))),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocale.tr('مصحف المدينة')),
        actions: [
          IconButton(
            tooltip: AppLocale.tr(_hifz ? 'عرض صورة المصحف' : 'وضع الحفظ'),
            onPressed: () => setState(() {
              _hifz = !_hifz;
              _revealed.clear();
            }),
            icon: Icon(_hifz ? Icons.menu_book_rounded : Icons.visibility_off_rounded),
          ),
        ],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: Row(children: [
            IconButton(onPressed: _page > 1 ? () => _go(_page - 1) : null,
                icon: const Icon(Icons.chevron_left_rounded)),
            Expanded(child: Text(
              AppLocale.isEnglish ? 'Page ${arNum(_page)} of 604' : 'الصفحة ${arNum(_page)} من ٦٠٤',
              textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold),
            )),
            IconButton(onPressed: _page < 604 ? () => _go(_page + 1) : null,
                icon: const Icon(Icons.chevron_right_rounded)),
          ]),
        ),
        if (_hifz)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Text(AppLocale.tr('اضغط على السطر لإظهار الآية أو إخفائها للمراجعة.'),
                style: const TextStyle(color: Colors.grey, fontSize: 12)),
          ),
        Expanded(
          child: PageView.builder(
            controller: _controller,
            itemCount: 604,
            onPageChanged: (index) => setState(() {
              _page = index + 1;
              _revealed.clear();
            }),
            itemBuilder: (_, index) => _pageBody(index + 1),
          ),
        ),
      ]),
    );
  }
}
