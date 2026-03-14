import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'package:translator/translator.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const VocabMasterApp());
}

// ─── TEMA ────────────────────────────────────────────────────────────────────
class AppTheme {
  static const bg = Color(0xFF0D0A1A);
  static const surface = Color(0xFF16102B);
  static const surface2 = Color(0xFF1F1640);
  static const surface3 = Color(0xFF261A4E);
  static const purpleDeep = Color(0xFF4C1D95);
  static const purple = Color(0xFF7C3AED);
  static const purpleMid = Color(0xFF8B5CF6);
  static const purpleLight = Color(0xFFA78BFA);
  static const accent = Color(0xFFC4B5FD);
  static const green = Color(0xFF34D399);
  static const red = Color(0xFFF87171);
  static const gold = Color(0xFFF59E0B);
  static const text = Color(0xFFF0EBFF);
  static const textMuted = Color(0xFF9D8EC2);
  static const border = Color(0x2E8B5CF6);

  static TextStyle h(double size, {Color color = text}) =>
      TextStyle(fontSize: size, fontWeight: FontWeight.w800, color: color);

  static TextStyle b(double size,
          {Color color = text, FontWeight weight = FontWeight.w400}) =>
      TextStyle(fontSize: size, fontWeight: weight, color: color);

  static ThemeData get theme => ThemeData(
        scaffoldBackgroundColor: bg,
        colorScheme: const ColorScheme.dark(primary: purple, surface: surface),
        appBarTheme: const AppBarTheme(
          backgroundColor: surface,
          foregroundColor: text,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          titleTextStyle:
              TextStyle(color: text, fontSize: 16, fontWeight: FontWeight.w700),
        ),
      );
}

// ─── GLOBAL AYARLAR ──────────────────────────────────────────────────────────
class GameSettings {
  static bool isTimerEnabled = false;
  static double timerDuration = 15.0;
  static bool isTurkishToEnglish = false;
  static bool isListeningMode = false;
}

// ─── APP ─────────────────────────────────────────────────────────────────────
class VocabMasterApp extends StatelessWidget {
  const VocabMasterApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.theme,
        home: const GirisEkrani(),
      );
}

// ═════════════════════════════════════════════════════════════════════════════
// 1. GİRİŞ EKRANI
// ═════════════════════════════════════════════════════════════════════════════
class GirisEkrani extends StatefulWidget {
  const GirisEkrani({super.key});
  @override
  State<GirisEkrani> createState() => _GirisEkraniState();
}

class _GirisEkraniState extends State<GirisEkrani> {
  final List<String> levels = ["A1", "A2", "B1", "B2", "C1"];
  int srsCount = 0;
  int streakCount = 0;

  @override
  void initState() {
    super.initState();
    _checkSRSCount();
    _loadStreak();
  }

  Future<void> _loadStreak() async {
    int c = await StreakManager.checkAndUpdateStreak();
    if (mounted) setState(() => streakCount = c);
  }

  Future<void> _checkSRSCount() async {
    int c = await SRSManager.getDueCount();
    if (mounted) setState(() => srsCount = c);
  }

  void _showSettingsDialog() {
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(builder: (context, setS) {
        return AlertDialog(
          backgroundColor: AppTheme.surface,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('Uygulama Ayarları', style: AppTheme.h(17)),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            _settingSwitch(
                setS,
                'Dil Tercihi',
                GameSettings.isTurkishToEnglish
                    ? 'Türkçe → İngilizce'
                    : 'İngilizce → Türkçe',
                GameSettings.isTurkishToEnglish,
                (v) => GameSettings.isTurkishToEnglish = v),
            const Divider(color: AppTheme.border),
            _settingSwitch(
                setS,
                'Dinleme Modu',
                GameSettings.isListeningMode ? 'Açık (Sadece Ses)' : 'Kapalı',
                GameSettings.isListeningMode,
                (v) => GameSettings.isListeningMode = v),
            const Divider(color: AppTheme.border),
            _settingSwitch(
                setS,
                'Süre Sayacı',
                GameSettings.isTimerEnabled ? 'Açık' : 'Kapalı',
                GameSettings.isTimerEnabled,
                (v) => GameSettings.isTimerEnabled = v),
            if (GameSettings.isTimerEnabled) ...[
              const SizedBox(height: 10),
              Text('${GameSettings.timerDuration.toInt()} Saniye',
                  style: AppTheme.b(13,
                      color: AppTheme.accent, weight: FontWeight.w700)),
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                    activeTrackColor: AppTheme.purple,
                    thumbColor: AppTheme.purpleLight),
                child: Slider(
                  value: GameSettings.timerDuration,
                  min: 5,
                  max: 30,
                  divisions: 5,
                  label: '${GameSettings.timerDuration.toInt()} sn',
                  onChanged: (v) => setS(() => GameSettings.timerDuration = v),
                ),
              ),
            ],
          ]),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Kaydet',
                  style: AppTheme.b(14,
                      color: AppTheme.accent, weight: FontWeight.w600)),
            ),
          ],
        );
      }),
    );
  }

  Widget _settingSwitch(StateSetter setS, String title, String sub, bool val,
      Function(bool) onChanged) {
    return SwitchListTile(
      title: Text(title, style: AppTheme.b(14, weight: FontWeight.w600)),
      subtitle: Text(sub, style: AppTheme.b(12, color: AppTheme.textMuted)),
      value: val,
      activeColor: AppTheme.purple,
      onChanged: (v) => setS(() => onChanged(v)),
    );
  }

  void _showAchievementsDialog() async {
    Map<String, dynamic> stats = await StatsManager.getStats();
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.emoji_events, color: AppTheme.gold, size: 26),
          const SizedBox(width: 8),
          Text('Başarı Oranları', style: AppTheme.h(17)),
        ]),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: levels.length,
            itemBuilder: (context, i) {
              String level = levels[i];
              var ls = stats[level];
              int correct = ls?['correct'] ?? 0;
              int total = ls?['total'] ?? 0;
              double ratio = total == 0 ? 0.0 : correct / total;
              int pct = (ratio * 100).toInt();
              Color barColor = pct >= 80
                  ? AppTheme.green
                  : (pct >= 50 ? AppTheme.gold : AppTheme.red);
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(level, style: AppTheme.h(15)),
                            Text('%$pct ($correct/$total)',
                                style:
                                    AppTheme.b(12, color: AppTheme.textMuted)),
                          ]),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(
                          value: ratio,
                          backgroundColor: AppTheme.surface2,
                          valueColor: AlwaysStoppedAnimation(barColor),
                          minHeight: 8,
                        ),
                      ),
                    ]),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Kapat',
                style: AppTheme.b(14,
                    color: AppTheme.accent, weight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  void _yanlislariGoster() async {
    List<Map<String, dynamic>> items = await SRSManager.getAllItems();
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        height: 520,
        child: Column(children: [
          Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: AppTheme.surface3,
                  borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 16),
          Text('Öğrenme Listem', style: AppTheme.h(18, color: AppTheme.accent)),
          const SizedBox(height: 4),
          Text('SRS havuzundaki kelimeler',
              style: AppTheme.b(12, color: AppTheme.textMuted)),
          const SizedBox(height: 12),
          const Divider(color: AppTheme.border),
          Expanded(
            child: items.isEmpty
                ? Center(
                    child: Text('Listeniz boş! Harikasınız! 🎉',
                        style: AppTheme.b(14, color: AppTheme.textMuted)))
                : ListView.builder(
                    itemCount: items.length,
                    itemBuilder: (context, i) {
                      var item = items[i];
                      return Container(
                        margin: const EdgeInsets.symmetric(vertical: 5),
                        decoration: BoxDecoration(
                          color: AppTheme.surface2,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppTheme.border),
                        ),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: _boxColor(item['box']),
                            child: Text('${item['box']}',
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold)),
                          ),
                          title: Text(item['word'],
                              style: AppTheme.b(14, weight: FontWeight.w700)),
                          subtitle: Text(item['mean'],
                              style: AppTheme.b(13, color: AppTheme.textMuted)),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.bookmark_add_outlined,
                                    color: AppTheme.green),
                                onPressed: () {
                                  Navigator.pop(context);
                                  _listeyeEkleBottomSheet(item);
                                },
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline,
                                    color: AppTheme.red),
                                onPressed: () async {
                                  await SRSManager.removeItem(item['word']);
                                  if (context.mounted) {
                                    Navigator.pop(context);
                                    _yanlislariGoster();
                                    _checkSRSCount();
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
          ),
        ]),
      ),
    );
  }

  void _listeyeEkleBottomSheet(Map<String, dynamic> item) async {
    List<String> listNames = await CustomListManager.getAllListNames();
    if (!mounted) return;

    if (listNames.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Önce ana ekrandan bir liste oluşturmalısın!')));
      return;
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: AppTheme.surface3,
                    borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 16),
            Text('Hangi listeye eklensin?', style: AppTheme.h(18)),
            const SizedBox(height: 16),
            Expanded(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: listNames.length,
                itemBuilder: (ctx, i) {
                  return ListTile(
                    leading:
                        const Icon(Icons.list, color: AppTheme.purpleLight),
                    title: Text(listNames[i], style: AppTheme.b(15)),
                    onTap: () async {
                      Map<String, dynamic> wordToAdd;
                      if (GameSettings.isTurkishToEnglish) {
                        wordToAdd = {
                          'en': item['mean'],
                          'tr': item['word'],
                          'level': 'Karma'
                        };
                      } else {
                        wordToAdd = {
                          'en': item['word'],
                          'tr': item['mean'],
                          'level': 'Karma'
                        };
                      }

                      String addResult = await CustomListManager.addWordToList(
                          listNames[i], wordToAdd);
                      if (mounted) {
                        Navigator.pop(ctx);
                        String msg = 'Kelime listeye eklendi!';
                        if (addResult == 'FULL')
                          msg = 'Liste zaten 20 kelime (dolu)!';
                        if (addResult == 'EXISTS')
                          msg = 'Bu kelime zaten listede ekli!';
                        ScaffoldMessenger.of(context)
                            .showSnackBar(SnackBar(content: Text(msg)));
                      }
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _boxColor(int box) {
    if (box == 0) return const Color(0xFF5B21B6);
    if (box == 1) return const Color(0xFF7C3AED);
    if (box == 2) return const Color(0xFF059669);
    return AppTheme.green;
  }

  void _seviyeSecimPenceresi(String seviye) {
    double secilenSoruSayisi = 10;
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(builder: (context, setS) {
        return AlertDialog(
          backgroundColor: AppTheme.surface,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('$seviye Seviyesi', style: AppTheme.h(17)),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('Soru Sayısı: ${secilenSoruSayisi.toInt()}',
                style: AppTheme.b(14, color: AppTheme.textMuted)),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                  activeTrackColor: AppTheme.purple,
                  thumbColor: AppTheme.purpleLight),
              child: Slider(
                value: secilenSoruSayisi,
                min: 5,
                max: 50,
                divisions: 9,
                label: secilenSoruSayisi.toInt().toString(),
                onChanged: (v) => setS(() => secilenSoruSayisi = v),
              ),
            ),
          ]),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('İptal',
                  style: AppTheme.b(14, color: AppTheme.textMuted)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.purple,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                Navigator.pop(context);
                Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => QuizEkrani(
                          sayi: secilenSoruSayisi.toInt(), seviye: seviye),
                    )).then((_) => _checkSRSCount());
              },
              child: const Text('Başla',
                  style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Seviye verileri — build dışına taşındı, sabit listeler
    const palette = [
      [Color(0xFF6D28D9), Color(0xFF4C1D95)],
      [Color(0xFF7C3AED), Color(0xFF5B21B6)],
      [Color(0xFF8B5CF6), Color(0xFF6D28D9)],
      [Color(0xFFA78BFA), Color(0xFF7C3AED)],
      [Color(0xFFC4B5FD), Color(0xFF8B5CF6)],
    ];
    const descriptions = [
      'Başlangıç',
      'Başlangıç İleri',
      'Orta',
      'Orta İleri',
      'İleri Düzey',
    ];
    const emojis = ['🌱', '🌿', '📖', '🔥', '🏆'];

    return Scaffold(
        appBar: AppBar(
          title: ShaderMask(
            shaderCallback: (b) =>
                const LinearGradient(colors: [AppTheme.accent, AppTheme.purple])
                    .createShader(b),
            child: const Text('Vocab+',
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Colors.white)),
          ),
          centerTitle: true,
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: GestureDetector(
                onTap: _showSettingsDialog,
                child: _iconBox(const Icon(Icons.settings,
                    color: AppTheme.purpleLight, size: 20)),
              ),
            ),
          ],
        ),
        body: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),

                // ── Streak + Trophy
                Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(colors: [
                            AppTheme.purple.withOpacity(0.25),
                            AppTheme.purpleDeep.withOpacity(0.15),
                          ]),
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(
                              color: AppTheme.purpleLight.withOpacity(0.4)),
                        ),
                        child: Row(children: [
                          const Text('🔥', style: TextStyle(fontSize: 18)),
                          const SizedBox(width: 6),
                          Text('$streakCount',
                              style: AppTheme.h(17, color: AppTheme.accent)),
                        ]),
                      ),
                      Column(
                        children: [
                          GestureDetector(
                            onTap: _showAchievementsDialog,
                            child: _iconBox(const Text('🏆',
                                style: TextStyle(fontSize: 20))),
                          ),
                          const SizedBox(height: 8),
                          GestureDetector(
                            onTap: () {
                              Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) =>
                                          const KaydedilenListelerEkrani()));
                            },
                            child: _iconBox(const Icon(Icons.bookmarks,
                                color: AppTheme.gold, size: 20)),
                          ),
                        ],
                      ),
                    ]),

                const SizedBox(height: 28),

                // ── Başlık
                Text('Seviye Seç', style: AppTheme.h(22)),
                const SizedBox(height: 4),
                Text('Hangi seviyede çalışmak istersin?',
                    style: AppTheme.b(13, color: AppTheme.textMuted)),
                const SizedBox(height: 16),

                // ── Seviye kartları (yatay liste, balon yok)
                ...levels.asMap().entries.map((e) {
                  final c = palette[e.key];
                  return GestureDetector(
                    onTap: () => _seviyeSecimPenceresi(e.value),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 13),
                      decoration: BoxDecoration(
                        color: AppTheme.surface2,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppTheme.border),
                      ),
                      child: Row(children: [
                        // Renkli köşeli rozet
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [c[0], c[1]],
                            ),
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: [
                              BoxShadow(
                                color: c[0].withOpacity(0.45),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              )
                            ],
                          ),
                          child: Center(
                            child: Text(e.value,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  shadows: [
                                    Shadow(color: Colors.black38, blurRadius: 4)
                                  ],
                                )),
                          ),
                        ),
                        const SizedBox(width: 16),
                        // İsim + açıklama
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(descriptions[e.key],
                                  style:
                                      AppTheme.b(15, weight: FontWeight.w700)),
                              const SizedBox(height: 3),
                              Text(e.value + ' seviyesi kelimeler',
                                  style: AppTheme.b(12,
                                      color: AppTheme.textMuted)),
                            ],
                          ),
                        ),
                        // Emoji + ok
                        Text(emojis[e.key],
                            style: const TextStyle(fontSize: 20)),
                        const SizedBox(width: 6),
                        const Icon(Icons.chevron_right,
                            color: AppTheme.purpleDeep, size: 20),
                      ]),
                    ),
                  );
                }),

                const SizedBox(height: 32),

                // ── SRS Kartı
                GestureDetector(
                  onTap: () {
                    if (srsCount > 0) {
                      Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const SRSTekrarEkrani()))
                          .then((_) => _checkSRSCount());
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content:
                              Text('Bugün tekrar edilecek kelime yok! 🎉')));
                    }
                  },
                  child: Container(
                    height: 50,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [
                        Color(0xFF4C1D95),
                        Color(0xFF5B21B6),
                        Color(0xFF6D28D9)
                      ]),
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(
                          color: AppTheme.purpleLight.withOpacity(0.3)),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.purpleDeep.withOpacity(0.4),
                          blurRadius: 20,
                          offset: const Offset(0, 6),
                        )
                      ],
                    ),
                    child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Akıllı Tekrar (SRS)',
                                  style: AppTheme.b(13,
                                      color: Colors.white,
                                      weight: FontWeight.w700)),
                              Text(
                                  srsCount > 0
                                      ? '$srsCount kelime bekliyor!'
                                      : 'Tekrarlar tamam!',
                                  style: AppTheme.b(11, color: Colors.white70)),
                            ],
                          ),
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withOpacity(0.18),
                              border: Border.all(
                                  color: Colors.white.withOpacity(0.3)),
                            ),
                            child: Center(
                              child: Text('$srsCount',
                                  style: AppTheme.b(13,
                                      color: Colors.white,
                                      weight: FontWeight.w800)),
                            ),
                          ),
                        ]),
                  ),
                ),

                const SizedBox(height: 10),

                // ── Tüm Yanlışlarım
                GestureDetector(
                  onTap: _yanlislariGoster,
                  child: Container(
                    height: 50,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    decoration: BoxDecoration(
                      color: AppTheme.surface2,
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: AppTheme.border),
                    ),
                    child: Row(children: [
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: AppTheme.purple.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                              color: AppTheme.purple.withOpacity(0.3)),
                        ),
                        child: const Center(
                            child: Icon(Icons.list_alt,
                                color: AppTheme.purpleLight, size: 16)),
                      ),
                      const SizedBox(width: 12),
                      Text('Tüm Yanlışlarımı Gör',
                          style: AppTheme.b(14,
                              color: AppTheme.accent, weight: FontWeight.w600)),
                      const Spacer(),
                      const Icon(Icons.chevron_right,
                          color: AppTheme.purpleDeep),
                    ]),
                  ),
                ),

                const SizedBox(height: 24),
              ],
            ),
          ),
        ));
  }

  Widget _iconBox(Widget child) => Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: AppTheme.surface2,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppTheme.border),
        ),
        child: Center(child: child),
      );
}

// ═════════════════════════════════════════════════════════════════════════════
// 2. QUIZ EKRANI
// ═════════════════════════════════════════════════════════════════════════════
// ═════════════════════════════════════════════════════════════════════════════
// 2. QUIZ EKRANI
// ═════════════════════════════════════════════════════════════════════════════
class QuizEkrani extends StatefulWidget {
  final int sayi;
  final String seviye;
  final List<dynamic>? customWords;
  final String? customListName;
  const QuizEkrani(
      {super.key,
      required this.sayi,
      required this.seviye,
      this.customWords,
      this.customListName});
  @override
  State<QuizEkrani> createState() => _QuizEkraniState();
}

class _QuizEkraniState extends State<QuizEkrani> {
  List<Map<String, dynamic>> quizSet = [];
  int currentIndex = 0;
  bool isLoading = true;
  String? secilenCevap;
  bool cevaplandi = false;
  int dogruSayisi = 0;
  int yanlisSayisi = 0;
  int currentTimerValue = 15;
  Timer? _timer;
  late FlutterTts flutterTts;
  String? ornekCumle;
  bool isSentenceLoading = false;
  final translator = GoogleTranslator();

  @override
  void initState() {
    super.initState();
    flutterTts = FlutterTts();
    prepareQuiz();
  }

  @override
  void dispose() {
    _timer?.cancel();
    flutterTts.stop();
    super.dispose();
  }

  Future<void> prepareQuiz() async {
    final String response =
        await rootBundle.loadString('assets/kelimeler.json');
    final List<dynamic> allWords = json.decode(response);
    if (mounted) {
      setState(() {
        if (widget.customWords != null) {
          quizSet =
              QuizManager.generateCustomQuiz(widget.customWords!, allWords);
        } else {
          quizSet =
              QuizManager.generateQuiz(allWords, widget.sayi, widget.seviye);
        }
        isLoading = false;
        ornekCumle = null;
        isSentenceLoading = false;
      });
      startTimer();
      if (GameSettings.isListeningMode && quizSet.isNotEmpty)
        _seslendir(quizSet[0]['word']);
    }
  }

  void _listeyeEkleBottomSheet(Map<String, dynamic> soru) async {
    List<String> listNames = await CustomListManager.getAllListNames();
    if (!mounted) return;

    if (listNames.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Önce ana ekrandan bir liste oluşturmalısın!')));
      return;
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: AppTheme.surface3,
                    borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 16),
            Text('Hangi listeye eklensin?', style: AppTheme.h(18)),
            const SizedBox(height: 16),
            Expanded(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: listNames.length,
                itemBuilder: (ctx, i) {
                  return ListTile(
                    leading:
                        const Icon(Icons.list, color: AppTheme.purpleLight),
                    title: Text(listNames[i], style: AppTheme.b(15)),
                    onTap: () async {
                      Map<String, dynamic> wordToAdd = {
                        'en': soru['original_en'],
                        'tr': soru['original_tr'],
                        'level': widget.seviye
                      };
                      String addResult = await CustomListManager.addWordToList(
                          listNames[i], wordToAdd);
                      if (mounted) {
                        Navigator.pop(ctx);
                        String msg = 'Kelime listeye eklendi!';
                        if (addResult == 'FULL')
                          msg = 'Liste zaten 20 kelime (dolu)!';
                        if (addResult == 'EXISTS')
                          msg = 'Bu kelime zaten listede ekli!';
                        ScaffoldMessenger.of(context)
                            .showSnackBar(SnackBar(content: Text(msg)));
                      }
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _seslendir(String metin) async {
    await flutterTts
        .setLanguage(GameSettings.isTurkishToEnglish ? 'tr-TR' : 'en-US');
    await flutterTts.speak(metin);
  }

  Future<void> _ornekCumleGoster(String kelime) async {
    setState(() {
      isSentenceLoading = true;
      ornekCumle = null;
    });

    try {
      String? exampleSentence;
      final cleanWord = kelime.trim();
      final encodedWord = Uri.encodeComponent(cleanWord);
      final headers = {
        'User-Agent':
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
        'Accept': 'application/json',
      };

      try {
        final response = await http
            .get(
              Uri.parse(
                  'https://api.dictionaryapi.dev/api/v2/entries/en/$encodedWord'),
              headers: headers,
            )
            .timeout(const Duration(seconds: 5));

        if (response.statusCode == 200) {
          final List<dynamic> data = json.decode(response.body);

          for (var meaning in data[0]['meanings']) {
            for (var def in meaning['definitions']) {
              if (def['example'] != null) {
                exampleSentence = def['example'];
                break;
              }
            }
            if (exampleSentence != null) break;
          }
        }
      } catch (_) {}

      // FALLBACK TO TATOEBA API
      if (exampleSentence == null) {
        try {
          final tResponse = await http
              .get(
                Uri.parse(
                    'https://tatoeba.org/en/api_v0/search?from=eng&query=$encodedWord'),
                headers: headers,
              )
              .timeout(const Duration(seconds: 5));

          if (tResponse.statusCode == 200) {
            final tData = json.decode(tResponse.body);
            if (tData['results'] != null && tData['results'].isNotEmpty) {
              // Try to find an English sentence specifically
              for (var result in tData['results']) {
                if (result['text'] != null &&
                    result['text'].toString().trim().isNotEmpty) {
                  exampleSentence = result['text'];
                  break;
                }
              }
            }
          }
        } catch (_) {}
      }

      if (mounted) {
        if (exampleSentence != null && GameSettings.isTurkishToEnglish) {
          try {
            var translation = await translator.translate(exampleSentence,
                from: 'en', to: 'tr');
            exampleSentence = translation.text;
          } catch (e) {
            // Çeviri hatası olursa İngilizce kalır
          }
        }

        setState(() {
          ornekCumle =
              exampleSentence ?? "Bu kelime için örnek cümle bulunamadı.";
          isSentenceLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          ornekCumle = "Bağlantı hatası: Örnek cümle getirilemedi.";
          isSentenceLoading = false;
        });
      }
    }
  }

  void startTimer() {
    _timer?.cancel();
    if (!GameSettings.isTimerEnabled || cevaplandi) return;
    setState(() => currentTimerValue = GameSettings.timerDuration.toInt());
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (currentTimerValue > 0) {
        setState(() => currentTimerValue--);
      } else {
        t.cancel();
        _showTimeUpDialog();
      }
    });
  }

  void _showTimeUpDialog() {
    var q = quizSet[currentIndex];
    SRSManager.addOrUpdateItem(q['original_en'], q['original_tr'], false);
    StatsManager.recordAnswer(widget.seviye, false);
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('⏰ Süre Doldu!', style: AppTheme.h(17)),
        content: Text('Bu kelime tekrar listene eklendi.',
            style: AppTheme.b(14, color: AppTheme.textMuted)),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _nextQuestion();
            },
            child: Text('Devam Et',
                style: AppTheme.b(14,
                    color: AppTheme.accent, weight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  void cevapKontrol(String secim) {
    if (cevaplandi) return;
    _timer?.cancel();
    var q = quizSet[currentIndex];
    bool isCorrect = secim == q['correct'];
    StatsManager.recordAnswer(widget.seviye, isCorrect);
    setState(() {
      secilenCevap = secim;
      cevaplandi = true;
      if (isCorrect) {
        dogruSayisi++;
      } else {
        yanlisSayisi++;
        SRSManager.addOrUpdateItem(q['original_en'], q['original_tr'], false);
      }
    });
    Future.delayed(const Duration(milliseconds: 900), _nextQuestion);
  }

  // YENİ EKLENEN PAS GEÇME FONKSİYONU
  void _pasGec() {
    if (cevaplandi) return;
    _timer?.cancel();
    var q = quizSet[currentIndex];

    // Pas geçilen soruyu istatistiklerde yanlış olarak sayıyoruz
    StatsManager.recordAnswer(widget.seviye, false);

    setState(() {
      secilenCevap = "PAS"; // Şıklarla eşleşmeyecek özel bir değer
      cevaplandi = true;
      yanlisSayisi++;
      // Yanlışlarıma (SRS'e) ekliyoruz
      SRSManager.addOrUpdateItem(q['original_en'], q['original_tr'], false);
    });

    // Doğru cevabı görebilmesi için biraz daha uzun bekletip (1.2 sn) diğer soruya geçiyoruz
    Future.delayed(const Duration(milliseconds: 1200), _nextQuestion);
  }

  void _nextQuestion() {
    if (currentIndex < quizSet.length - 1) {
      if (mounted) {
        setState(() {
          currentIndex++;
          secilenCevap = null;
          cevaplandi = false;
          ornekCumle = null;
          isSentenceLoading = false;
        });
        startTimer();
        if (GameSettings.isListeningMode)
          _seslendir(quizSet[currentIndex]['word']);
      }
    } else {
      _sonucGoster();
    }
  }

  void _sonucGoster() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('🎉 Quiz Tamamlandı', style: AppTheme.h(17)),
        content: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          _resultStat('$dogruSayisi', 'Doğru', AppTheme.green),
          const SizedBox(width: 16),
          _resultStat('$yanlisSayisi', 'Yanlış/Pas', AppTheme.red),
        ]),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context);
            },
            child: Text('Çıkış',
                style: AppTheme.b(14,
                    color: AppTheme.accent, weight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  Widget _resultStat(String num, String label, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.4)),
        ),
        child: Column(children: [
          Text(num,
              style: TextStyle(
                  fontSize: 28, fontWeight: FontWeight.w800, color: color)),
          Text(label, style: AppTheme.b(12, color: AppTheme.textMuted)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    if (isLoading)
      return const Scaffold(
          body:
              Center(child: CircularProgressIndicator(color: AppTheme.purple)));

    var soru = quizSet[currentIndex];

    return Scaffold(
      appBar: AppBar(
        title: Text('Soru ${currentIndex + 1}/${quizSet.length}',
            style: AppTheme.b(15,
                color: AppTheme.textMuted, weight: FontWeight.w700)),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: AppTheme.surface2,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: AppTheme.border),
            ),
            child: Row(children: [
              const Icon(Icons.check_circle, color: AppTheme.green, size: 16),
              const SizedBox(width: 4),
              Text('$dogruSayisi',
                  style: AppTheme.b(14,
                      color: AppTheme.green, weight: FontWeight.w700)),
              const SizedBox(width: 10),
              const Icon(Icons.cancel, color: AppTheme.red, size: 16),
              const SizedBox(width: 4),
              Text('$yanlisSayisi',
                  style: AppTheme.b(14,
                      color: AppTheme.red, weight: FontWeight.w700)),
            ]),
          ),
        ],
      ),
      // SingleChildScrollView ile ekranı kaydırılabilir yaptık
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          child: Column(children: [
            if (GameSettings.isTimerEnabled) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: currentTimerValue / GameSettings.timerDuration,
                  backgroundColor: AppTheme.surface2,
                  valueColor: AlwaysStoppedAnimation(
                      currentTimerValue < 5 ? AppTheme.red : AppTheme.green),
                  minHeight: 6,
                ),
              ),
              const SizedBox(height: 16),
            ] else
              const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
              decoration: BoxDecoration(
                color: AppTheme.surface2,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppTheme.border),
              ),
              child: Column(children: [
                Container(
                  height: 3,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [
                      AppTheme.purpleDeep,
                      AppTheme.purpleMid,
                      AppTheme.purpleLight
                    ]),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                if (!GameSettings.isListeningMode)
                  Text(soru['word'],
                      style: AppTheme.h(22), textAlign: TextAlign.center),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    GestureDetector(
                      onTap: () => _seslendir(soru['word']),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppTheme.purple.withOpacity(0.2),
                          border: Border.all(
                              color: AppTheme.purple.withOpacity(0.4)),
                        ),
                        child: const Icon(Icons.volume_up,
                            color: AppTheme.purpleLight, size: 22),
                      ),
                    ),
                    const SizedBox(width: 16),
                    GestureDetector(
                      onTap: () => _ornekCumleGoster(soru['original_en']),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppTheme.gold.withOpacity(0.2),
                          border:
                              Border.all(color: AppTheme.gold.withOpacity(0.4)),
                        ),
                        child: const Icon(Icons.menu_book,
                            color: AppTheme.gold, size: 22),
                      ),
                    ),
                    const SizedBox(width: 16),
                    GestureDetector(
                      onTap: () => _listeyeEkleBottomSheet(soru),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppTheme.green.withOpacity(0.2),
                          border: Border.all(
                              color: AppTheme.green.withOpacity(0.4)),
                        ),
                        child: const Icon(Icons.bookmark_add,
                            color: AppTheme.green, size: 22),
                      ),
                    ),
                  ],
                ),
                if (isSentenceLoading)
                  const Padding(
                    padding: EdgeInsets.only(top: 16),
                    child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            color: AppTheme.gold, strokeWidth: 2)),
                  )
                else if (ornekCumle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Column(
                      children: [
                        Text('Örnek Cümle:',
                            style: AppTheme.b(13,
                                color: AppTheme.gold, weight: FontWeight.w600)),
                        const SizedBox(height: 4),
                        Text('"$ornekCumle"',
                            style: AppTheme.b(15,
                                color: AppTheme.textMuted,
                                weight: FontWeight.w500),
                            textAlign: TextAlign.center,
                            maxLines: 8,
                            overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  )
              ]),
            ),
            const SizedBox(height: 16),
            ...soru['options'].map<Widget>((opt) {
              Color bgColor = AppTheme.surface2;
              Color borderColor = AppTheme.border;
              Color textColor = AppTheme.text;
              Widget? trailing;

              if (cevaplandi) {
                if (opt == soru['correct']) {
                  bgColor = AppTheme.green.withOpacity(0.12);
                  borderColor = AppTheme.green.withOpacity(0.5);
                  textColor = AppTheme.green;
                  trailing = Container(
                    width: 24,
                    height: 24,
                    decoration: const BoxDecoration(
                        shape: BoxShape.circle, color: AppTheme.green),
                    child: const Icon(Icons.check,
                        size: 14, color: Color(0xFF052E16)),
                  );
                } else if (opt == secilenCevap) {
                  bgColor = AppTheme.red.withOpacity(0.12);
                  borderColor = AppTheme.red.withOpacity(0.5);
                  textColor = AppTheme.red;
                  trailing = Container(
                    width: 24,
                    height: 24,
                    decoration: const BoxDecoration(
                        shape: BoxShape.circle, color: AppTheme.red),
                    child: const Icon(Icons.close,
                        size: 14, color: Color(0xFF450A0A)),
                  );
                }
              }

              return GestureDetector(
                onTap: () => cevapKontrol(opt),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.only(bottom: 10),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: borderColor, width: 1.5),
                  ),
                  child: Row(children: [
                    Expanded(
                        child: Text(opt,
                            style: AppTheme.b(15,
                                color: textColor, weight: FontWeight.w500))),
                    if (trailing != null) trailing,
                  ]),
                ),
              );
            }).toList(),

            // YENİ EKLENEN PAS BUTONU UI KISMI
            const SizedBox(height: 10),
            if (!cevaplandi) // Sadece henüz cevap verilmemişse göster
              TextButton.icon(
                onPressed: _pasGec,
                icon: const Icon(Icons.skip_next_rounded,
                    color: AppTheme.textMuted, size: 20),
                label: Text('Bilmiyorum (Pas)',
                    style: AppTheme.b(15,
                        color: AppTheme.textMuted, weight: FontWeight.w600)),
                style: TextButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),

            // En alta rahat kaydırma için ekstra boşluk eklendi
            const SizedBox(height: 24),
          ]),
        ),
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// 3. SRS TEKRAR EKRANI
// ═════════════════════════════════════════════════════════════════════════════
class SRSTekrarEkrani extends StatefulWidget {
  const SRSTekrarEkrani({super.key});
  @override
  State<SRSTekrarEkrani> createState() => _SRSTekrarEkraniState();
}

class _SRSTekrarEkraniState extends State<SRSTekrarEkrani> {
  List<Map<String, dynamic>> dueItems = [];
  int currentIndex = 0;
  bool isRevealed = false;
  bool isLoading = true;
  late FlutterTts flutterTts;

  @override
  void initState() {
    super.initState();
    flutterTts = FlutterTts();
    _loadItems();
  }

  Future<void> _loadItems() async {
    var items = await SRSManager.getDueItems();
    setState(() {
      dueItems = items;
      isLoading = false;
    });
  }

  void _processResult(bool known) async {
    var current = dueItems[currentIndex];
    await SRSManager.addOrUpdateItem(current['word'], current['mean'], known);
    if (currentIndex < dueItems.length - 1) {
      setState(() {
        currentIndex++;
        isRevealed = false;
      });
    } else {
      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            backgroundColor: AppTheme.surface,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text('Tebrikler! 🎉', style: AppTheme.h(17)),
            content: Text('Bugünkü tüm tekrarlarını tamamladın.',
                style: AppTheme.b(14, color: AppTheme.textMuted)),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.pop(context);
                },
                child: Text('Ana Ekrana Dön',
                    style: AppTheme.b(14,
                        color: AppTheme.accent, weight: FontWeight.w600)),
              ),
            ],
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading)
      return const Scaffold(
          body:
              Center(child: CircularProgressIndicator(color: AppTheme.purple)));
    if (dueItems.isEmpty) return const Scaffold();

    var item = dueItems[currentIndex];

    return Scaffold(
      appBar: AppBar(
        title: Text('Akıllı Tekrar',
            style: AppTheme.b(17, weight: FontWeight.w700)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 18),
            child: Center(
              child: Text('${currentIndex + 1}/${dueItems.length}',
                  style: AppTheme.b(13,
                      color: AppTheme.textMuted, weight: FontWeight.w600)),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(children: [
          Row(
            children: List.generate(dueItems.length, (i) {
              Color c = i < currentIndex
                  ? AppTheme.green
                  : (i == currentIndex
                      ? AppTheme.purpleLight
                      : AppTheme.surface2);
              return Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  height: 5,
                  decoration: BoxDecoration(
                    color: c,
                    borderRadius: BorderRadius.circular(3),
                    boxShadow: i == currentIndex
                        ? [
                            BoxShadow(
                                color: AppTheme.purpleLight.withOpacity(0.6),
                                blurRadius: 6)
                          ]
                        : [],
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 24),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
            decoration: BoxDecoration(
              color: AppTheme.surface2,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppTheme.border),
            ),
            child: Column(children: [
              Container(
                height: 3,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [
                    Color(0xFFC026D3),
                    AppTheme.purple,
                    Color(0xFF4F46E5)
                  ]),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Text('KUTU SEVİYESİ · ${item['box']}',
                    style: AppTheme.b(11,
                        color: AppTheme.textMuted, weight: FontWeight.w600)),
              ),
              const SizedBox(height: 20),
              Text(item['word'],
                  style: AppTheme.h(32), textAlign: TextAlign.center),
              const SizedBox(height: 10),
              GestureDetector(
                onTap: () => flutterTts.speak(item['word']),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppTheme.purple.withOpacity(0.2),
                    border: Border.all(color: AppTheme.purple.withOpacity(0.4)),
                  ),
                  child: const Icon(Icons.volume_up,
                      color: AppTheme.purpleLight, size: 20),
                ),
              ),
              const SizedBox(height: 20),
              Container(height: 1, color: AppTheme.border),
              const SizedBox(height: 20),
              if (!isRevealed)
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.purple,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 28, vertical: 12),
                  ),
                  onPressed: () => setState(() => isRevealed = true),
                  child: const Text('Cevabı Göster',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                )
              else ...[
                ShaderMask(
                  shaderCallback: (b) => const LinearGradient(
                          colors: [AppTheme.purpleLight, AppTheme.purple])
                      .createShader(b),
                  child: Text(item['mean'],
                      style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: Colors.white),
                      textAlign: TextAlign.center),
                ),
                const SizedBox(height: 8),
                Text('Bunu hatırlıyor musun? Dürüst ol!',
                    style: AppTheme.b(12, color: AppTheme.textMuted),
                    textAlign: TextAlign.center),
              ],
            ]),
          ),
          const Spacer(),
          if (isRevealed)
            Row(children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => _processResult(false),
                  child: Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: AppTheme.red.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: AppTheme.red.withOpacity(0.4), width: 1.5),
                    ),
                    child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.refresh,
                              color: AppTheme.red, size: 18),
                          const SizedBox(width: 6),
                          Text('Unuttum',
                              style: AppTheme.b(14,
                                  color: AppTheme.red,
                                  weight: FontWeight.w700)),
                        ]),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: () => _processResult(true),
                  child: Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: AppTheme.green.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: AppTheme.green.withOpacity(0.4), width: 1.5),
                    ),
                    child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.check,
                              color: AppTheme.green, size: 18),
                          const SizedBox(width: 6),
                          Text('Hatırladım',
                              style: AppTheme.b(14,
                                  color: AppTheme.green,
                                  weight: FontWeight.w700)),
                        ]),
                  ),
                ),
              ),
            ]),
          const SizedBox(height: 24),
        ]),
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// MANAGERS
// ═════════════════════════════════════════════════════════════════════════════
class StatsManager {
  static const String _statsKey = 'level_stats_data_v1';

  static Future<void> recordAnswer(String level, bool isCorrect) async {
    final prefs = await SharedPreferences.getInstance();
    String? js = prefs.getString(_statsKey);
    Map<String, dynamic> stats = js != null ? jsonDecode(js) : {};
    if (!stats.containsKey(level)) stats[level] = {'correct': 0, 'total': 0};
    stats[level]['total'] = (stats[level]['total'] as int) + 1;
    if (isCorrect)
      stats[level]['correct'] = (stats[level]['correct'] as int) + 1;
    await prefs.setString(_statsKey, jsonEncode(stats));
  }

  static Future<Map<String, dynamic>> getStats() async {
    final prefs = await SharedPreferences.getInstance();
    String? js = prefs.getString(_statsKey);
    return js != null ? jsonDecode(js) : {};
  }
}

class SRSManager {
  static const String _key = 'srs_data_v1';

  static Future<void> addOrUpdateItem(
      String word, String meaning, bool isCorrect) async {
    final prefs = await SharedPreferences.getInstance();
    String? js = prefs.getString(_key);
    Map<String, dynamic> data = js != null ? jsonDecode(js) : {};
    DateTime now = DateTime.now();
    if (!data.containsKey(word)) {
      data[word] = {
        'mean': meaning,
        'box': 0,
        'nextDate': now.toIso8601String()
      };
    } else {
      var item = data[word];
      int box = item['box'] as int;
      if (isCorrect) {
        box++;
        item['box'] = box;
        item['nextDate'] =
            now.add(Duration(days: _getInterval(box))).toIso8601String();
      } else {
        item['box'] = 0;
        item['nextDate'] = now.add(const Duration(days: 1)).toIso8601String();
      }
      data[word] = item;
    }
    await prefs.setString(_key, jsonEncode(data));
  }

  static Future<void> removeItem(String word) async {
    final prefs = await SharedPreferences.getInstance();
    String? js = prefs.getString(_key);
    if (js == null) return;
    Map<String, dynamic> data = jsonDecode(js);
    data.remove(word);
    await prefs.setString(_key, jsonEncode(data));
  }

  static Future<List<Map<String, dynamic>>> getAllItems() async {
    final prefs = await SharedPreferences.getInstance();
    String? js = prefs.getString(_key);
    if (js == null) return [];
    Map<String, dynamic> data = jsonDecode(js);
    return data.entries
        .map((e) =>
            {'word': e.key, 'mean': e.value['mean'], 'box': e.value['box']})
        .toList();
  }

  static int _getInterval(int box) {
    switch (box) {
      case 1:
        return 1;
      case 2:
        return 2;
      case 3:
        return 3;
      case 4:
        return 5;
      default:
        return 5;
    }
  }

  static Future<List<Map<String, dynamic>>> getDueItems() async {
    final prefs = await SharedPreferences.getInstance();
    String? js = prefs.getString(_key);
    if (js == null) return [];
    Map<String, dynamic> data = jsonDecode(js);
    DateTime now = DateTime.now();
    List<Map<String, dynamic>> due = [];
    data.forEach((word, info) {
      DateTime next = DateTime.parse(info['nextDate']);
      if (!now.isBefore(next)) {
        due.add({'word': word, 'mean': info['mean'], 'box': info['box']});
      }
    });
    return due;
  }

  static Future<int> getDueCount() async => (await getDueItems()).length;
}

class QuizManager {
  static List<Map<String, dynamic>> generateCustomQuiz(
      List<dynamic> customWords, List<dynamic> allWords) {
    if (customWords.isEmpty) return [];
    List<Map<String, dynamic>> tempSet = [];
    for (int i = 0; i < customWords.length; i++) {
      var correctWord = customWords[i];
      String soruKelimesi = GameSettings.isTurkishToEnglish
          ? correctWord['tr']
          : correctWord['en'];
      String dogruCevap = GameSettings.isTurkishToEnglish
          ? correctWord['en']
          : correctWord['tr'];
      Set<String> opts = {dogruCevap};
      for (int rIdx in (List.generate(allWords.length, (idx) => idx)
        ..shuffle())) {
        if (opts.length >= 4) break;
        String distractor = GameSettings.isTurkishToEnglish
            ? allWords[rIdx]['en']
            : allWords[rIdx]['tr'];
        if (distractor != dogruCevap) opts.add(distractor);
      }
      tempSet.add({
        'word': soruKelimesi,
        'correct': dogruCevap,
        'options': opts.toList()..shuffle(),
        'original_en': correctWord['en'],
        'original_tr': correctWord['tr'],
      });
    }
    return tempSet..shuffle();
  }

  static List<Map<String, dynamic>> generateQuiz(
      List<dynamic> allWords, int count, String targetLevel) {
    List<dynamic> levelWords =
        allWords.where((w) => w['level'] == targetLevel).toList();
    if (levelWords.length < 4) return [];
    List<int> indices = List.generate(levelWords.length, (i) => i)..shuffle();
    int limit = count > indices.length ? indices.length : count;
    List<Map<String, dynamic>> tempSet = [];
    for (int i = 0; i < limit; i++) {
      var correctWord = levelWords[indices[i]];
      String soruKelimesi = GameSettings.isTurkishToEnglish
          ? correctWord['tr']
          : correctWord['en'];
      String dogruCevap = GameSettings.isTurkishToEnglish
          ? correctWord['en']
          : correctWord['tr'];
      Set<String> opts = {dogruCevap};
      for (int rIdx in (List.generate(levelWords.length, (i) => i)
        ..shuffle())) {
        if (opts.length >= 4) break;
        opts.add(GameSettings.isTurkishToEnglish
            ? levelWords[rIdx]['en']
            : levelWords[rIdx]['tr']);
      }
      tempSet.add({
        'word': soruKelimesi,
        'correct': dogruCevap,
        'options': opts.toList()..shuffle(),
        'original_en': correctWord['en'],
        'original_tr': correctWord['tr'],
      });
    }
    return tempSet;
  }
}

class StreakManager {
  static const _streakKey = 'user_streak_count';
  static const _lastLoginKey = 'user_last_login_date';

  static Future<int> checkAndUpdateStreak() async {
    final prefs = await SharedPreferences.getInstance();
    int streak = prefs.getInt(_streakKey) ?? 0;
    String? lastLoginStr = prefs.getString(_lastLoginKey);
    DateTime now = DateTime.now();
    DateTime today = DateTime(now.year, now.month, now.day);
    if (lastLoginStr == null) {
      streak = 1;
    } else {
      DateTime last = DateTime.parse(lastLoginStr);
      last = DateTime(last.year, last.month, last.day);
      int diff = today.difference(last).inDays;
      if (diff == 1) {
        streak++;
      } else if (diff > 1) {
        streak = 1;
      }
    }
    await prefs.setInt(_streakKey, streak);
    await prefs.setString(_lastLoginKey, today.toIso8601String());
    return streak;
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// 4. CUSTOM LIST MANAGER & SCREENS
// ═════════════════════════════════════════════════════════════════════════════
class CustomListManager {
  static const String _key = 'custom_word_lists_v1';

  // Returns all saved lists map
  static Future<Map<String, dynamic>> getAllLists() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload(); // Önbellek hatalarına karşı diskten zorunlu oku
      String? js = prefs.getString(_key);
      if (js == null || js.trim().isEmpty) return {};

      final decoded = jsonDecode(js);
      if (decoded is! Map) return {};

      // Hata ihtimaline karşı defensive copy
      Map<String, dynamic> result = {};
      decoded.forEach((key, value) {
        if (value is List) {
          result[key.toString()] = List<dynamic>.from(value);
        } else {
          result[key.toString()] = [];
        }
      });
      return result;
    } catch (e) {
      debugPrint("List_Error: $e");
      return {};
    }
  }

  static Future<List<String>> getAllListNames() async {
    Map<String, dynamic> lists = await getAllLists();
    return lists.keys.toList();
  }

  static Future<bool> createNewList(String name) async {
    final prefs = await SharedPreferences.getInstance();
    Map<String, dynamic> lists = await getAllLists();
    if (lists.containsKey(name)) return false; // Zaten var
    lists[name] = [];
    await prefs.setString(_key, jsonEncode(lists));
    return true;
  }

  static Future<void> deleteList(String name) async {
    final prefs = await SharedPreferences.getInstance();
    Map<String, dynamic> lists = await getAllLists();
    lists.remove(name);
    await prefs.setString(_key, jsonEncode(lists));
  }

  static Future<String> addWordToList(
      String listName, Map<String, dynamic> word) async {
    final prefs = await SharedPreferences.getInstance();
    Map<String, dynamic> lists = await getAllLists();
    if (!lists.containsKey(listName)) return 'ERROR';

    // Referans yerine kopyası üzerinden işlem yapıp tekrar atama
    List<dynamic> wordsList = List<dynamic>.from(lists[listName] ?? []);
    if (wordsList.length >= 20) return 'FULL'; // Max 20 kelime

    // Check if word already exists
    bool exists = wordsList.any((w) =>
        w is Map &&
        w['en'].toString().toLowerCase() ==
            word['en'].toString().toLowerCase());
    if (exists) return 'EXISTS'; // Zaten ekli

    wordsList.add(word);
    lists[listName] = wordsList;

    // Değişiklikleri diske yaz
    await prefs.setString(_key, jsonEncode(lists));
    return 'SUCCESS';
  }

  static Future<bool> removeWordFromList(
      String listName, String enWordToRemove) async {
    final prefs = await SharedPreferences.getInstance();
    Map<String, dynamic> lists = await getAllLists();
    if (!lists.containsKey(listName)) return false;

    List<dynamic> wordsList = List<dynamic>.from(lists[listName] ?? []);
    int initialLength = wordsList.length;
    wordsList.removeWhere((w) =>
        w is Map &&
        w['en'].toString().toLowerCase() == enWordToRemove.toLowerCase());

    if (wordsList.length < initialLength) {
      lists[listName] = wordsList;
      await prefs.setString(_key, jsonEncode(lists));
      return true;
    }
    return false;
  }
}

class KaydedilenListelerEkrani extends StatefulWidget {
  const KaydedilenListelerEkrani({super.key});
  @override
  State<KaydedilenListelerEkrani> createState() =>
      _KaydedilenListelerEkraniState();
}

class _KaydedilenListelerEkraniState extends State<KaydedilenListelerEkrani> {
  Map<String, dynamic> listeler = {};
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadListeler();
  }

  Future<void> _loadListeler() async {
    var data = await CustomListManager.getAllLists();
    if (mounted) {
      setState(() {
        listeler = data;
        isLoading = false;
      });
    }
  }

  void _listeOluSturmaDialog() {
    TextEditingController controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Yeni Liste', style: AppTheme.h(17)),
        content: TextField(
          controller: controller,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'Liste adını girin',
            hintStyle: TextStyle(color: AppTheme.textMuted),
            enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: AppTheme.border)),
            focusedBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: AppTheme.purple)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child:
                Text('İptal', style: AppTheme.b(14, color: AppTheme.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.purple,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () async {
              String name = controller.text.trim();
              if (name.isNotEmpty) {
                bool success = await CustomListManager.createNewList(name);
                if (mounted) {
                  Navigator.pop(ctx);
                  if (success) {
                    _loadListeler();
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('Bu isimde bir liste zaten var!')));
                  }
                }
              }
            },
            child: const Text('Oluştur',
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _kelimeEkleDialog(String listeAdi) {
    TextEditingController enController = TextEditingController();
    TextEditingController trController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Kelime Ekle', style: AppTheme.h(17)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: enController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'İngilizce Kelime',
                hintStyle: const TextStyle(color: AppTheme.textMuted),
                enabledBorder: const UnderlineInputBorder(
                    borderSide: BorderSide(color: AppTheme.border)),
                focusedBorder: const UnderlineInputBorder(
                    borderSide: BorderSide(color: AppTheme.purple)),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: trController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Türkçe Anlamı',
                hintStyle: const TextStyle(color: AppTheme.textMuted),
                enabledBorder: const UnderlineInputBorder(
                    borderSide: BorderSide(color: AppTheme.border)),
                focusedBorder: const UnderlineInputBorder(
                    borderSide: BorderSide(color: AppTheme.purple)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child:
                Text('İptal', style: AppTheme.b(14, color: AppTheme.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.purple,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () async {
              String enWord = enController.text.trim();
              String trWord = trController.text.trim();
              if (enWord.isNotEmpty && trWord.isNotEmpty) {
                Map<String, dynamic> newWord = {
                  'en': enWord,
                  'tr': trWord,
                };
                String addResult =
                    await CustomListManager.addWordToList(listeAdi, newWord);
                if (mounted) {
                  Navigator.pop(ctx);
                  if (addResult == 'SUCCESS') {
                    _loadListeler();
                  } else {
                    String msg = 'Kelime eklenemedi!';
                    if (addResult == 'FULL')
                      msg = 'Kelime eklenemedi (Liste dolu, maks 20 kelime)!';
                    if (addResult == 'EXISTS')
                      msg = 'Bu kelime zaten listede var!';
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text(msg)));
                  }
                }
              } else {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('Lütfen her iki alanı da doldurun!')));
              }
            },
            child: const Text('Ekle',
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    List<String> listNames = listeler.keys.toList();

    return Scaffold(
      appBar: AppBar(
        title: Text('Kaydedilen Listeler',
            style: AppTheme.b(17, weight: FontWeight.w700)),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.purple,
        onPressed: _listeOluSturmaDialog,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Yeni Liste',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.purple))
          : listNames.isEmpty
              ? Center(
                  child: Text('Henüz liste oluşturmadınız.',
                      style: AppTheme.b(15, color: AppTheme.textMuted)))
              : ListView.builder(
                  padding: const EdgeInsets.all(18),
                  itemCount: listNames.length,
                  itemBuilder: (ctx, i) {
                    String listeAdi = listNames[i];
                    List<dynamic> kelimeler = listeler[listeAdi];
                    return InkWell(
                      onTap: () {
                        Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) =>
                                        ListeDetayEkrani(listeAdi: listeAdi)))
                            .then((_) => _loadListeler());
                      },
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppTheme.surface2,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppTheme.border),
                        ),
                        child: Row(children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: AppTheme.purple.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                  color: AppTheme.purple.withOpacity(0.3)),
                            ),
                            child: const Center(
                                child: Icon(Icons.format_list_bulleted,
                                    color: AppTheme.purpleLight)),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                Text(listeAdi, style: AppTheme.h(16)),
                                const SizedBox(height: 4),
                                Text('${kelimeler.length}/20 Kelime',
                                    style: AppTheme.b(13,
                                        color: AppTheme.textMuted)),
                              ])),
                          IconButton(
                            icon: const Icon(Icons.edit,
                                color: AppTheme.gold, size: 28),
                            onPressed: () => _kelimeEkleDialog(listeAdi),
                          ),
                          IconButton(
                            icon: const Icon(Icons.play_circle_fill,
                                color: AppTheme.green, size: 36),
                            onPressed: () {
                              if (kelimeler.length < 4) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content: Text(
                                            'Quiz başlatmak için en az 4 kelime eklemelisin!')));
                                return;
                              }
                              Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) => QuizEkrani(
                                            sayi: kelimeler.length,
                                            seviye: "Karışık",
                                            customWords: kelimeler,
                                            customListName: listeAdi,
                                          )));
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: AppTheme.red),
                            onPressed: () {
                              showDialog(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                        backgroundColor: AppTheme.surface,
                                        shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(20)),
                                        title: Row(children: [
                                          const Icon(
                                              Icons.warning_amber_rounded,
                                              color: AppTheme.red,
                                              size: 28),
                                          const SizedBox(width: 8),
                                          Text('Emin misiniz?',
                                              style: AppTheme.h(17)),
                                        ]),
                                        content: Text(
                                            '"$listeAdi" listesini ve içindeki tüm kelimeleri kalıcı olarak silmek istediğinize emin misiniz?',
                                            style: AppTheme.b(14,
                                                color: AppTheme.textMuted)),
                                        actions: [
                                          TextButton(
                                            onPressed: () => Navigator.pop(ctx),
                                            child: Text('İptal',
                                                style: AppTheme.b(14,
                                                    color: AppTheme.textMuted)),
                                          ),
                                          ElevatedButton(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: AppTheme.red,
                                              shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          12)),
                                            ),
                                            onPressed: () async {
                                              Navigator.pop(ctx);
                                              await CustomListManager
                                                  .deleteList(listeAdi);
                                              _loadListeler();
                                              if (mounted) {
                                                ScaffoldMessenger.of(context)
                                                    .showSnackBar(SnackBar(
                                                        content: Text(
                                                            '"$listeAdi" başarıyla silindi.')));
                                              }
                                            },
                                            child: const Text('Sil',
                                                style: TextStyle(
                                                    color: Colors.white,
                                                    fontWeight:
                                                        FontWeight.bold)),
                                          ),
                                        ],
                                      ));
                            },
                          )
                        ]),
                      ),
                    );
                  },
                ),
    );
  }
}

class ListeDetayEkrani extends StatefulWidget {
  final String listeAdi;
  const ListeDetayEkrani({super.key, required this.listeAdi});

  @override
  State<ListeDetayEkrani> createState() => _ListeDetayEkraniState();
}

class _ListeDetayEkraniState extends State<ListeDetayEkrani> {
  List<dynamic> kelimeler = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadList();
  }

  Future<void> _loadList() async {
    Map<String, dynamic> data = await CustomListManager.getAllLists();
    if (mounted) {
      setState(() {
        kelimeler = data[widget.listeAdi] ?? [];
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.listeAdi} Detayı',
            style: AppTheme.b(17, weight: FontWeight.w700)),
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.purple))
          : kelimeler.isEmpty
              ? Center(
                  child: Text('Bu listede henüz kelime yok.',
                      style: AppTheme.b(15, color: AppTheme.textMuted)))
              : ListView.builder(
                  padding: const EdgeInsets.all(18),
                  itemCount: kelimeler.length,
                  itemBuilder: (context, i) {
                    var word = kelimeler[i];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: AppTheme.surface2,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppTheme.border),
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: AppTheme.surface3,
                          child: Text('${i + 1}',
                              style: const TextStyle(
                                  color: AppTheme.textMuted, fontSize: 13)),
                        ),
                        title: Text(word['en'] ?? '',
                            style: AppTheme.b(15, weight: FontWeight.w700)),
                        subtitle: Text(word['tr'] ?? '',
                            style: AppTheme.b(13, color: AppTheme.textMuted)),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline,
                              color: AppTheme.red),
                          onPressed: () {
                            showDialog(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                backgroundColor: AppTheme.surface,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20)),
                                title: Row(children: [
                                  const Icon(Icons.warning_amber_rounded,
                                      color: AppTheme.red, size: 28),
                                  const SizedBox(width: 8),
                                  Text('Kaldır?', style: AppTheme.h(17)),
                                ]),
                                content: Text(
                                  '"${word['en']}" kelimesini bu listeden çıkarmak istediğinize emin misiniz?',
                                  style:
                                      AppTheme.b(14, color: AppTheme.textMuted),
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx),
                                    child: Text('İptal',
                                        style: AppTheme.b(14,
                                            color: AppTheme.textMuted)),
                                  ),
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppTheme.red,
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(12)),
                                    ),
                                    onPressed: () async {
                                      Navigator.pop(ctx);
                                      await CustomListManager
                                          .removeWordFromList(widget.listeAdi,
                                              word['en'] ?? '');
                                      _loadList();
                                    },
                                    child: const Text('Kaldır',
                                        style: TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold)),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
