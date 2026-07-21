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
        home: const SplashScreen(),
      );
}

// ═════════════════════════════════════════════════════════════════════════════
// SPLASH EKRANI
// ═════════════════════════════════════════════════════════════════════════════
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _fade;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1200));
    _fade = Tween<double>(begin: 0, end: 1)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeIn));
    _scale = Tween<double>(begin: 0.7, end: 1.0)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack));

    _ctrl.forward();

    // 2 saniye sonra ana ekrana geçiş
    Future.delayed(const Duration(milliseconds: 2200), () {
      if (mounted) {
        Navigator.pushReplacement(
            context,
            PageRouteBuilder(
              pageBuilder: (_, __, ___) => const GirisEkrani(),
              transitionsBuilder: (_, anim, __, child) =>
                  FadeTransition(opacity: anim, child: child),
              transitionDuration: const Duration(milliseconds: 600),
            ));
      }
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: Center(
        child: FadeTransition(
          opacity: _fade,
          child: ScaleTransition(
            scale: _scale,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppTheme.surface2,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.purple.withOpacity(0.4),
                        blurRadius: 30,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: ShaderMask(
                    shaderCallback: (b) => const LinearGradient(
                            colors: [AppTheme.accent, AppTheme.purple])
                        .createShader(b),
                    child:
                        const Icon(Icons.school, size: 64, color: Colors.white),
                  ),
                ),
                const SizedBox(height: 24),
                ShaderMask(
                  shaderCallback: (b) => const LinearGradient(
                          colors: [AppTheme.accent, AppTheme.purple])
                      .createShader(b),
                  child: const Text(
                    'Vocab+',
                    style: TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      letterSpacing: 2,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// 1. GİRİŞ EKRANI
// ═════════════════════════════════════════════════════════════════════════════
class GirisEkrani extends StatefulWidget {
  const GirisEkrani({super.key});
  @override
  State<GirisEkrani> createState() => _GirisEkraniState();
}

class _GirisEkraniState extends State<GirisEkrani>
    with SingleTickerProviderStateMixin {
  final List<String> levels = ["A1", "A2", "B1", "B2", "C1"];
  int _selectedIndex = 0;
  int srsCount = 0;
  int oldStreak = 0;
  int streakCount = 0;
  late AnimationController _fireCtrl;
  final GlobalKey<_FlashcardTekrarEkraniState> _flashcardKey =
      GlobalKey<_FlashcardTekrarEkraniState>();

  @override
  void initState() {
    super.initState();
    _fireCtrl =
        AnimationController(vsync: this, duration: const Duration(seconds: 1))
          ..repeat(reverse: true);
    _checkSRSCount();
    _loadStreak();
  }

  @override
  void dispose() {
    _fireCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadStreak() async {
    Map<String, int> res = await StreakManager.checkAndUpdateStreak();
    if (mounted) {
      setState(() {
        oldStreak = res['old']!;
        streakCount = res['new']!;
      });
    }
  }

  Future<void> _checkSRSCount() async {
    int c = await SRSManager.getDueCount();
    if (mounted) setState(() => srsCount = c);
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

    void showBottomSheetWithLists(List<String> currentLists) {
      showModalBottomSheet(
        context: context,
        backgroundColor: AppTheme.surface,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        builder: (ctx) => Padding(
          padding:
              EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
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
                if (currentLists.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Text('Henüz bir listeniz yok.',
                        style: AppTheme.b(14, color: AppTheme.textMuted)),
                  )
                else
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: currentLists.length,
                      itemBuilder: (ctx, i) {
                        return ListTile(
                          leading: const Icon(Icons.list,
                              color: AppTheme.purpleLight),
                          title: Text(currentLists[i], style: AppTheme.b(15)),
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

                            String addResult =
                                await CustomListManager.addWordToList(
                                    currentLists[i], wordToAdd);
                            if (mounted) {
                              Navigator.pop(ctx);
                              String msg = 'Kelime listeye eklendi!';
                              if (addResult == 'FULL') {
                                msg = 'Liste zaten 20 kelime (dolu)!';
                              }
                              if (addResult == 'EXISTS') {
                                msg = 'Bu kelime zaten listede ekli!';
                              }
                              ScaffoldMessenger.of(context)
                                  .showSnackBar(SnackBar(content: Text(msg)));
                            }
                          },
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.purple,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 12),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    _yeniListeOlusturVeEkle(item);
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('Yeni Liste Oluştur',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ),
      );
    }

    showBottomSheetWithLists(listNames);
  }

  void _yeniListeOlusturVeEkle(Map<String, dynamic> item) {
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
          decoration: const InputDecoration(
            hintText: 'Liste adını girin',
            hintStyle: TextStyle(color: AppTheme.textMuted),
            enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: AppTheme.border)),
            focusedBorder: UnderlineInputBorder(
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
                    await CustomListManager.addWordToList(name, wordToAdd);
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('Liste oluşturuldu ve kelime eklendi!')));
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

  void _showHelpDialog(
    BuildContext context,
    String tabName,
    String emoji,
    List<(String, String)> items,
  ) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(children: [
          Text(emoji, style: const TextStyle(fontSize: 24)),
          const SizedBox(width: 8),
          Text(tabName, style: AppTheme.h(17)),
        ]),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: items
              .map((e) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          margin: const EdgeInsets.only(top: 4, right: 10),
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            color: AppTheme.purpleLight,
                            shape: BoxShape.circle,
                          ),
                        ),
                        Expanded(
                          child: RichText(
                            text: TextSpan(
                              children: [
                                TextSpan(
                                  text: '${e.$1}  ',
                                  style: AppTheme.b(13,
                                      color: AppTheme.accent,
                                      weight: FontWeight.w700),
                                ),
                                TextSpan(
                                  text: e.$2,
                                  style:
                                      AppTheme.b(13, color: AppTheme.textMuted),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ))
              .toList(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Anladım',
                style: AppTheme.b(14,
                    color: AppTheme.accent, weight: FontWeight.w600)),
          ),
        ],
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
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          _buildAnaSayfaSekmesi(),
          FlashcardTekrarEkrani(key: _flashcardKey),
          const BoslukDoldurmaKategoriEkrani(),
          const KaydedilenListelerEkrani(),
          const AyarlarSekmesi(),
        ],
      ),
      bottomNavigationBar: Theme(
        data: ThemeData(
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: AppTheme.surface,
            border: Border(top: BorderSide(color: AppTheme.border, width: 1)),
          ),
          child: BottomNavigationBar(
            backgroundColor: AppTheme.surface,
            type: BottomNavigationBarType.fixed,
            elevation: 0,
            currentIndex: _selectedIndex,
            selectedItemColor: AppTheme.purpleLight,
            unselectedItemColor: AppTheme.textMuted,
            selectedLabelStyle:
                const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
            unselectedLabelStyle:
                const TextStyle(fontWeight: FontWeight.w500, fontSize: 11),
            onTap: (index) {
              setState(() => _selectedIndex = index);
              if (index == 1) {
                _flashcardKey.currentState?.refresh();
              }
            },
            items: const [
              BottomNavigationBarItem(
                  icon: Icon(Icons.home_rounded), label: 'Ana Sayfa'),
              BottomNavigationBarItem(
                  icon: Icon(Icons.style_rounded), label: 'Tekrar'),
              BottomNavigationBarItem(
                  icon: Icon(Icons.edit_note_rounded), label: 'Boşluk'),
              BottomNavigationBarItem(
                  icon: Icon(Icons.folder_copy_rounded), label: 'Listeler'),
              BottomNavigationBarItem(
                  icon: Icon(Icons.settings_rounded), label: 'Ayarlar'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAnaSayfaSekmesi() {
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

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),

            // ── Streak + Trophy
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [
                    AppTheme.purple.withOpacity(0.25),
                    AppTheme.purpleDeep.withOpacity(0.15),
                  ]),
                  borderRadius: BorderRadius.circular(30),
                  border:
                      Border.all(color: AppTheme.purpleLight.withOpacity(0.4)),
                ),
                child: Row(children: [
                  AnimatedBuilder(
                      animation: _fireCtrl,
                      builder: (ctx, child) {
                        return Transform.scale(
                          scale: 1.0 + (_fireCtrl.value * 0.25),
                          child:
                              const Text('🔥', style: TextStyle(fontSize: 18)),
                        );
                      }),
                  const SizedBox(width: 6),
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(
                        begin: oldStreak.toDouble(),
                        end: streakCount.toDouble()),
                    duration: const Duration(seconds: 2),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, child) {
                      return Text('${value.toInt()}',
                          style: AppTheme.h(17, color: AppTheme.accent));
                    },
                  ),
                ]),
              ),
              Row(
                children: [
                  GestureDetector(
                    onTap: _showAchievementsDialog,
                    child: _iconBox(
                        const Text('🏆', style: TextStyle(fontSize: 20))),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => _showHelpDialog(
                      context,
                      'Ana Sayfa',
                      '🏠',
                      [
                        (
                          'Seviye Seç',
                          'A1–C1 seviyelerinden birini seç ve quiz çöz.'
                        ),
                        (
                          'Zamana Karşı',
                          'Süre baskısı ve jokerlerinle quizin daha eğlenceli hali.'
                        ),
                        (
                          'SRS Tekrar',
                          'Yanlış yaptığın kelimeler burada , tekrar tabında kartlarla öğren yanlışlarını.'
                        ),
                        (
                          'Öğrenme Listem',
                          'SRS havuzundaki tüm kelimeleri görüntüle veya sil.'
                        ),
                        (
                          'Streak 🔥',
                          'Her gün uygulama açtığında serin de artar!'
                        ),
                      ],
                    ),
                    child: _iconBox(
                        const Text('❓', style: TextStyle(fontSize: 20))),
                  ),
                ],
              ),
            ]),

            const SizedBox(height: 28),

            // ── Zamana Karşı Kartı
            GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ZamanaKarsiEkrani()),
                );
              },
              child: Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFFB45309),
                      Color(0xFFD97706),
                      Color(0xFFF59E0B)
                    ],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFD97706).withOpacity(0.4),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    )
                  ],
                ),
                child: Row(children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white.withOpacity(0.35)),
                    ),
                    child: const Center(
                      child: Text('⚡', style: TextStyle(fontSize: 26)),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Zamana Karşı',
                            style: AppTheme.b(16,
                                color: Colors.white, weight: FontWeight.w800)),
                        const SizedBox(height: 3),
                        Text('90 sn | Kombo',
                            style: TextStyle(
                                fontSize: 12,
                                color: Colors.white.withOpacity(0.8))),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right,
                      color: Colors.white, size: 22),
                ]),
              ),
            ),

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
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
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
                              style: AppTheme.b(15, weight: FontWeight.w700)),
                          const SizedBox(height: 3),
                          Text('${e.value} seviyesi kelimeler',
                              style: AppTheme.b(12, color: AppTheme.textMuted)),
                        ],
                      ),
                    ),
                    // Emoji + ok
                    Text(emojis[e.key], style: const TextStyle(fontSize: 20)),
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
                      content: Text('Bugün tekrar edilecek kelime yok! 🎉')));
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
                  border:
                      Border.all(color: AppTheme.purpleLight.withOpacity(0.3)),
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
                          border:
                              Border.all(color: Colors.white.withOpacity(0.3)),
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
                      border:
                          Border.all(color: AppTheme.purple.withOpacity(0.3)),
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
                  const Icon(Icons.chevron_right, color: AppTheme.purpleDeep),
                ]),
              ),
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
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
      if (GameSettings.isListeningMode && quizSet.isNotEmpty) {
        _seslendir(quizSet[0]['word']);
      }
    }
  }

  void _listeyeEkleBottomSheet(Map<String, dynamic> soru) async {
    List<String> listNames = await CustomListManager.getAllListNames();
    if (!mounted) return;

    void showBottomSheetWithLists(List<String> currentLists) {
      showModalBottomSheet(
        context: context,
        backgroundColor: AppTheme.surface,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        builder: (ctx) => Padding(
          padding:
              EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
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
                if (currentLists.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Text('Henüz bir listeniz yok.',
                        style: AppTheme.b(14, color: AppTheme.textMuted)),
                  )
                else
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: currentLists.length,
                      itemBuilder: (ctx, i) {
                        return ListTile(
                          leading: const Icon(Icons.list,
                              color: AppTheme.purpleLight),
                          title: Text(currentLists[i], style: AppTheme.b(15)),
                          onTap: () async {
                            Map<String, dynamic> wordToAdd = {
                              'en': soru['original_en'],
                              'tr': soru['original_tr'],
                              'level': widget.seviye
                            };
                            String addResult =
                                await CustomListManager.addWordToList(
                                    currentLists[i], wordToAdd);
                            if (mounted) {
                              Navigator.pop(ctx);
                              String msg = 'Kelime listeye eklendi!';
                              if (addResult == 'FULL') {
                                msg = 'Liste zaten 20 kelime (dolu)!';
                              }
                              if (addResult == 'EXISTS') {
                                msg = 'Bu kelime zaten listede ekli!';
                              }
                              ScaffoldMessenger.of(context)
                                  .showSnackBar(SnackBar(content: Text(msg)));
                            }
                          },
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.purple,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 12),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    _yeniListeOlusturVeEkle(soru);
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('Yeni Liste Oluştur',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ),
      );
    }

    showBottomSheetWithLists(listNames);
  }

  void _yeniListeOlusturVeEkle(Map<String, dynamic> soru) {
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
          decoration: const InputDecoration(
            hintText: 'Liste adını girin',
            hintStyle: TextStyle(color: AppTheme.textMuted),
            enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: AppTheme.border)),
            focusedBorder: UnderlineInputBorder(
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
                    Map<String, dynamic> wordToAdd = {
                      'en': soru['original_en'],
                      'tr': soru['original_tr'],
                      'level': widget.seviye
                    };
                    await CustomListManager.addWordToList(name, wordToAdd);
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('Liste oluşturuldu ve kelime eklendi!')));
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
    Future.delayed(const Duration(milliseconds: 900), () {
      if (mounted) _nextQuestion();
    });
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
    Future.delayed(const Duration(milliseconds: 1200), () {
      if (mounted) _nextQuestion();
    });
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
        if (GameSettings.isListeningMode) {
          _seslendir(quizSet[currentIndex]['word']);
        }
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
        content: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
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
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.4)),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(num,
              style: TextStyle(
                  fontSize: 28, fontWeight: FontWeight.w800, color: color)),
          Text(label,
              style: AppTheme.b(12, color: AppTheme.textMuted),
              textAlign: TextAlign.center),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
          body:
              Center(child: CircularProgressIndicator(color: AppTheme.purple)));
    }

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
    if (isLoading) {
      return const Scaffold(
          body:
              Center(child: CircularProgressIndicator(color: AppTheme.purple)));
    }
    if (dueItems.isEmpty) return const Scaffold();

    var item = dueItems[currentIndex];
    final bool trToEn = GameSettings.isTurkishToEnglish;
    final String soruKelimesi = trToEn ? item['mean'] : item['word'];
    final String cevapKelimesi = trToEn ? item['word'] : item['mean'];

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
              Text(soruKelimesi,
                  style: AppTheme.h(32), textAlign: TextAlign.center),
              const SizedBox(height: 10),
              GestureDetector(
                onTap: () => flutterTts.speak(soruKelimesi),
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
                  child: Text(cevapKelimesi,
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
    if (isCorrect) {
      stats[level]['correct'] = (stats[level]['correct'] as int) + 1;
    }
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

  /// Zamana Karşı modu için ağırlıklı kelime havuzu üretir.
  /// B1: %50  B2: %35  C1: %15
  static List<Map<String, dynamic>> generateTimedPool(List<dynamic> allWords) {
    final b1 = allWords.where((w) => w['level'] == 'B1').toList()..shuffle();
    final b2 = allWords.where((w) => w['level'] == 'B2').toList()..shuffle();
    final c1 = allWords.where((w) => w['level'] == 'C1').toList()..shuffle();
    // Havuzda her seviyeden orantılı kelime al (en az 4 şık oluşabilsin diye minimum 4 gerekli)
    List<dynamic> pool = [];
    if (b1.isNotEmpty) pool.addAll(b1.take((b1.length * 0.5).ceil()));
    if (b2.isNotEmpty) pool.addAll(b2.take((b2.length * 0.35).ceil()));
    if (c1.isNotEmpty) pool.addAll(c1.take((c1.length * 0.15).ceil()));
    pool.shuffle();
    return pool
        .map<Map<String, dynamic>>((w) => Map<String, dynamic>.from(w))
        .toList();
  }
}

class StreakManager {
  static const _streakKey = 'user_streak_count';
  static const _lastLoginKey = 'user_last_login_date';

  static Future<Map<String, int>> checkAndUpdateStreak() async {
    final prefs = await SharedPreferences.getInstance();
    int oldStreak = prefs.getInt(_streakKey) ?? 0;
    int streak = oldStreak;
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
    return {'old': oldStreak, 'new': streak};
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
          decoration: const InputDecoration(
            hintText: 'Liste adını girin',
            hintStyle: TextStyle(color: AppTheme.textMuted),
            enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: AppTheme.border)),
            focusedBorder: UnderlineInputBorder(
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
              decoration: const InputDecoration(
                hintText: 'İngilizce Kelime',
                hintStyle: TextStyle(color: AppTheme.textMuted),
                enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: AppTheme.border)),
                focusedBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: AppTheme.purple)),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: trController,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                hintText: 'Türkçe Anlamı',
                hintStyle: TextStyle(color: AppTheme.textMuted),
                enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: AppTheme.border)),
                focusedBorder: UnderlineInputBorder(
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
                    if (addResult == 'FULL') {
                      msg = 'Kelime eklenemedi (Liste dolu, maks 20 kelime)!';
                    }
                    if (addResult == 'EXISTS') {
                      msg = 'Bu kelime zaten listede var!';
                    }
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
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline_rounded,
                color: AppTheme.textMuted),
            tooltip: 'Nasıl çalışır?',
            onPressed: () {
              showDialog(
                context: context,
                builder: (_) => AlertDialog(
                  backgroundColor: AppTheme.surface,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20)),
                  title: Row(children: [
                    const Text('📁', style: TextStyle(fontSize: 24)),
                    const SizedBox(width: 8),
                    Text('Listeler', style: AppTheme.h(17)),
                  ]),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      (
                        'Yeni Liste',
                        '"+ Yeni Liste" butonuyla yeni kelime listelerini oluştur.'
                      ),
                      (
                        'Kelime Ekle',
                        'Listenin yanındaki ✏️ ikonu ile kendi kelimelerini ekle.'
                      ),
                      (
                        'Quiz Başlat',
                        '▶️ ikonu ile o listedeki kelimelerinle quiz oyna.'
                      ),
                      ('Liste Sil', '🗑️ ikonuyla listeyi silebilirsin.'),
                      (
                        'Kota',
                        'Her listede en fazla 20 kelime ekleyebilirsin.'
                      ),
                    ]
                        .map((e) => Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    margin: const EdgeInsets.only(
                                        top: 4, right: 10),
                                    width: 6,
                                    height: 6,
                                    decoration: const BoxDecoration(
                                      color: AppTheme.purpleLight,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  Expanded(
                                    child: RichText(
                                      text: TextSpan(children: [
                                        TextSpan(
                                          text: '${e.$1}  ',
                                          style: AppTheme.b(13,
                                              color: AppTheme.accent,
                                              weight: FontWeight.w700),
                                        ),
                                        TextSpan(
                                          text: e.$2,
                                          style: AppTheme.b(13,
                                              color: AppTheme.textMuted),
                                        ),
                                      ]),
                                    ),
                                  ),
                                ],
                              ),
                            ))
                        .toList(),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text('Anladım',
                          style: AppTheme.b(14,
                              color: AppTheme.accent, weight: FontWeight.w600)),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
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

// =============================================================================
// ZAMANA KARSI EKRANI
// =============================================================================
class ZamanaKarsiEkrani extends StatefulWidget {
  const ZamanaKarsiEkrani({super.key});
  @override
  State<ZamanaKarsiEkrani> createState() => _ZamanaKarsiEkraniState();
}

class _ZamanaKarsiEkraniState extends State<ZamanaKarsiEkrani>
    with SingleTickerProviderStateMixin {
  List<Map<String, dynamic>> _pool = [];
  bool _isLoading = true;
  int _timeLeft = 90;
  int _combo = 0;
  int _score = 0;
  int _questionIndex = 0;
  int _maxCombo = 0;
  int _correct = 0;
  int _wrong = 0;
  Timer? _globalTimer;
  bool _gameOver = false;
  Map<String, dynamic>? _currentQ;
  String? _secilenCevap;
  bool _cevaplandi = false;
  late AnimationController _shakeCtrl;
  late Animation<double> _shakeAnim;
  bool _showBonusTime = false;

  // Joker States
  bool _joker50Used = false;
  bool _jokerX2Used = false;
  bool _jokerSkipUsed = false;
  Set<String> _disabledOptions = {};
  bool _isX2Active = false;
  // Cevap gecmisi: {word, meaning, level, isCorrect}
  final List<Map<String, dynamic>> _history = [];

  @override
  void initState() {
    super.initState();
    _shakeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 400));
    _shakeAnim = Tween<double>(begin: 0, end: 12)
        .chain(CurveTween(curve: Curves.elasticIn))
        .animate(_shakeCtrl);
    _loadPool();
  }

  @override
  void dispose() {
    _globalTimer?.cancel();
    _shakeCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadPool() async {
    final raw = await rootBundle.loadString('assets/kelimeler.json');
    final allWords = json.decode(raw) as List<dynamic>;
    final pool = QuizManager.generateTimedPool(allWords);
    if (!mounted) return;
    setState(() {
      _pool = pool;
      _isLoading = false;
    });
    _nextQuestion();
    _startTimer();
  }

  void _startTimer() {
    _globalTimer?.cancel();
    _globalTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_timeLeft > 0) {
        setState(() => _timeLeft--);
      } else {
        t.cancel();
        _endGame();
      }
    });
  }

  void _nextQuestion() {
    if (_pool.isEmpty) return;
    final correct = _pool[_questionIndex % _pool.length];
    _questionIndex++;
    final String word = GameSettings.isTurkishToEnglish
        ? correct['tr'] as String
        : correct['en'] as String;
    final String answer = GameSettings.isTurkishToEnglish
        ? correct['en'] as String
        : correct['tr'] as String;
    final Set<String> opts = {answer};
    final shuffled = List<Map<String, dynamic>>.from(_pool)..shuffle();
    for (final w in shuffled) {
      if (opts.length >= 4) break;
      final d = GameSettings.isTurkishToEnglish
          ? w['en'] as String
          : w['tr'] as String;
      if (d != answer) opts.add(d);
    }
    setState(() {
      _currentQ = {
        'word': word,
        'correct': answer,
        'options': opts.toList()..shuffle(),
        'original_en': correct['en'],
        'original_tr': correct['tr'],
        'level': correct['level'] ?? 'B1',
      };
      _secilenCevap = null;
      _cevaplandi = false;
      _disabledOptions.clear();
      _isX2Active = false;
    });
  }

  void _cevapKontrol(String secim) {
    if (_cevaplandi || _gameOver || _disabledOptions.contains(secim)) return;

    final bool isCorrect = secim == _currentQ!['correct'];

    // Joker x2 (Çift Cevap) devredeyse ve yanlış yapıldıysa:
    if (!isCorrect && _isX2Active) {
      setState(() {
        _disabledOptions.add(secim);
        _isX2Active = false;
      });
      return; // Hakkını kullandı, devam
    }

    setState(() {
      _secilenCevap = secim;
      _cevaplandi = true;
    });

    // Gecmise kaydet
    _history.add({
      'en': _currentQ!['original_en'],
      'tr': _currentQ!['original_tr'],
      'level': _currentQ!['level'] ?? 'B1',
      'isCorrect': isCorrect,
    });

    if (isCorrect) {
      _combo++;
      _score++;
      _correct++;
      if (_combo > _maxCombo) _maxCombo = _combo;
      if (_combo >= 7) {
        setState(() {
          _timeLeft = (_timeLeft + 4).clamp(0, 9999);
          _showBonusTime = true;
        });
        Future.delayed(const Duration(milliseconds: 900), () {
          if (mounted) setState(() => _showBonusTime = false);
        });
      }
      StatsManager.recordAnswer('B1', true);
    } else {
      _wrong++;
      _combo = 0;
      setState(() {
        _timeLeft = (_timeLeft - 4).clamp(0, 9999);
      });
      _shakeCtrl.forward(from: 0);
      SRSManager.addOrUpdateItem(
          _currentQ!['original_en'], _currentQ!['original_tr'], false);
      StatsManager.recordAnswer('B1', false);
      if (_timeLeft <= 0) {
        Future.delayed(const Duration(milliseconds: 600), _endGame);
        return;
      }
    }
    Future.delayed(const Duration(milliseconds: 700), () {
      if (mounted && !_gameOver) _nextQuestion();
    });
  }

  void _endGame() {
    if (_gameOver) return;
    _globalTimer?.cancel();
    setState(() => _gameOver = true);
    _showEndGameDialog();
  }

  void _showEndGameDialog() {
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Center(
            child: Text('Süre Doldu!',
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Colors.white))),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _statCard('$_score', 'Skor', AppTheme.accent),
                _statCard('$_correct', 'Doğru', AppTheme.green),
                _statCard('$_wrong', 'Yanlış', AppTheme.red),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: AppTheme.gold.withOpacity(0.12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.gold.withOpacity(0.4)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Text('  ', style: TextStyle(fontSize: 20)),
                const SizedBox(width: 8),
                Text('En Yüksek Kombo: $_maxCombo',
                    style: AppTheme.b(14,
                        color: AppTheme.gold, weight: FontWeight.w700)),
              ]),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context);
            },
            child:
                Text('Çıkış', style: AppTheme.b(14, color: AppTheme.textMuted)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await _showHistory();
              if (mounted) _showEndGameDialog();
            },
            child: Text('Cevap Geçmişi',
                style: AppTheme.b(14,
                    color: AppTheme.purpleLight, weight: FontWeight.w600)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFD97706),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              setState(() {
                _timeLeft = 90;
                _combo = 0;
                _score = 0;
                _questionIndex = 0;
                _maxCombo = 0;
                _correct = 0;
                _wrong = 0;
                _gameOver = false;
                _joker50Used = false;
                _jokerX2Used = false;
                _jokerSkipUsed = false;
                _history.clear();
                _pool.shuffle();
              });
              _nextQuestion();
              _startTimer();
            },
            child: const Text('Tekrar Oyna',
                style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Future<void> _showHistory() async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.85,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (_, scrollCtrl) => Column(
          children: [
            const SizedBox(height: 12),
            Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: AppTheme.surface3,
                    borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(children: [
                Text('Cevap Gecmisi', style: AppTheme.h(18)),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.green.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text('\ Dogru',
                      style: AppTheme.b(12,
                          color: AppTheme.green, weight: FontWeight.w700)),
                ),
                const SizedBox(width: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.red.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text('\ Yanlis',
                      style: AppTheme.b(12,
                          color: AppTheme.red, weight: FontWeight.w700)),
                ),
              ]),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.builder(
                controller: scrollCtrl,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                itemCount: _history.length,
                itemBuilder: (_, i) {
                  final item = _history[i];
                  final bool ok = item['isCorrect'] as bool;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: ok
                          ? AppTheme.green.withOpacity(0.08)
                          : AppTheme.red.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: ok
                              ? AppTheme.green.withOpacity(0.3)
                              : AppTheme.red.withOpacity(0.3)),
                    ),
                    child: Row(children: [
                      Text(ok ? 'OK' : 'X',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: ok ? AppTheme.green : AppTheme.red,
                          )),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item['en'] as String,
                                style: AppTheme.b(14, weight: FontWeight.w700)),
                            Text(item['tr'] as String,
                                style:
                                    AppTheme.b(12, color: AppTheme.textMuted)),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppTheme.surface3,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(item['level'] as String,
                            style: AppTheme.b(11, color: AppTheme.purpleLight)),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () => _listeyeEkle(ctx, item),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: AppTheme.purple.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                                color: AppTheme.purple.withOpacity(0.4)),
                          ),
                          child: const Icon(Icons.bookmark_add,
                              color: AppTheme.purpleLight, size: 18),
                        ),
                      ),
                    ]),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _listeyeEkle(BuildContext sheetCtx, Map<String, dynamic> item) async {
    List<String> listNames = await CustomListManager.getAllListNames();
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx2) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx2).viewInsets.bottom),
        child: Container(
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
              Text('Listeye Ekle', style: AppTheme.h(18)),
              const SizedBox(height: 16),
              if (listNames.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Text('Henuz bir listeniz yok.',
                      style: AppTheme.b(14, color: AppTheme.textMuted)),
                )
              else
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: listNames.length,
                    itemBuilder: (_, i) => ListTile(
                      leading:
                          const Icon(Icons.list, color: AppTheme.purpleLight),
                      title: Text(listNames[i], style: AppTheme.b(15)),
                      onTap: () async {
                        final wordToAdd = {
                          'en': item['en'],
                          'tr': item['tr'],
                          'level': item['level'],
                        };
                        final result = await CustomListManager.addWordToList(
                            listNames[i], wordToAdd);
                        if (mounted) {
                          Navigator.pop(ctx2);
                          String msg = 'Kelime listeye eklendi!';
                          if (result == 'FULL') msg = 'Liste dolu (max 20)!';
                          if (result == 'EXISTS') msg = 'Kelime zaten listede!';
                          ScaffoldMessenger.of(context)
                              .showSnackBar(SnackBar(content: Text(msg)));
                        }
                      },
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.purple,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
                onPressed: () {
                  Navigator.pop(ctx2);
                  _yeniListeOlusturVeEkle(item);
                },
                icon: const Icon(Icons.add),
                label: const Text('Yeni Liste Olustur',
                    style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _yeniListeOlusturVeEkle(Map<String, dynamic> item) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Yeni Liste', style: AppTheme.h(17)),
        content: TextField(
          controller: ctrl,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'Liste adini girin',
            hintStyle: TextStyle(color: AppTheme.textMuted),
            enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: AppTheme.border)),
            focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: AppTheme.purple)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child:
                Text('Iptal', style: AppTheme.b(14, color: AppTheme.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.purple,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () async {
              final name = ctrl.text.trim();
              if (name.isNotEmpty) {
                final ok = await CustomListManager.createNewList(name);
                if (mounted) {
                  Navigator.pop(ctx);
                  if (ok) {
                    final wordToAdd = {
                      'en': item['en'],
                      'tr': item['tr'],
                      'level': item['level'],
                    };
                    await CustomListManager.addWordToList(name, wordToAdd);
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('Liste olusturuldu ve kelime eklendi!')));
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('Bu isimde bir liste zaten var!')));
                  }
                }
              }
            },
            child: const Text('Olustur',
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _statCard(String val, String label, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.35)),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(val,
              style: TextStyle(
                  fontSize: 22, fontWeight: FontWeight.w800, color: color)),
          Text(label,
              style: TextStyle(fontSize: 11, color: color.withOpacity(0.8))),
        ]),
      );

  Widget _jokerButton(
      {String? label,
      IconData? icon,
      required bool isUsed,
      required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 300),
        opacity: isUsed ? 0.3 : 1.0,
        child: Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            color: isUsed
                ? Colors.grey.withOpacity(0.2)
                : AppTheme.purple.withOpacity(0.2),
            shape: BoxShape.circle,
            border: Border.all(
                color: isUsed ? Colors.grey.withOpacity(0.5) : AppTheme.purple,
                width: 2),
            boxShadow: isUsed
                ? []
                : [
                    BoxShadow(
                        color: AppTheme.purple.withOpacity(0.3), blurRadius: 8),
                  ],
          ),
          alignment: Alignment.center,
          child: icon != null
              ? Icon(icon,
                  color: isUsed ? Colors.grey : AppTheme.gold, size: 22)
              : Text(label!,
                  style: TextStyle(
                      color: isUsed ? Colors.grey : AppTheme.gold,
                      fontWeight: FontWeight.w900,
                      fontSize: 13)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final bool comboActive = _combo >= 7;
    final double timerRatio = (_timeLeft / 90).clamp(0.0, 1.0);
    final Color timerColor = timerRatio < 0.25
        ? AppTheme.red
        : timerRatio < 0.5
            ? const Color(0xFFD97706)
            : AppTheme.green;

    // Combo bar: 7 segments, each filled if combo >= segment index
    final int comboSegments = 7;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Zamana Karsi',
            style: TextStyle(fontWeight: FontWeight.w800, color: Colors.white)),
        centerTitle: true,
      ),
      body: _currentQ == null
          ? const SizedBox()
          : Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
              child: Column(
                children: [
                  // ── Timer bar + seconds
                  Row(children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: TweenAnimationBuilder<double>(
                          tween:
                              Tween<double>(begin: timerRatio, end: timerRatio),
                          duration: const Duration(milliseconds: 900),
                          builder: (_, val, __) => LinearProgressIndicator(
                            value: val,
                            minHeight: 10,
                            backgroundColor: AppTheme.surface3,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(timerColor),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      transitionBuilder: (child, anim) =>
                          ScaleTransition(scale: anim, child: child),
                      child: Text(
                        '$_timeLeft s',
                        key: ValueKey<int>(_timeLeft),
                        style: AppTheme.b(14,
                            color: timerColor, weight: FontWeight.w700),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 10),

                  // ── Dogru / Yanlis + Combo bar
                  Row(
                    children: [
                      // Dogru / Yanlis
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppTheme.surface2,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppTheme.border),
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Text('$_correct',
                              style: AppTheme.b(13,
                                  color: AppTheme.green,
                                  weight: FontWeight.w700)),
                          Text(' / ',
                              style: AppTheme.b(13, color: AppTheme.textMuted)),
                          Text('$_wrong',
                              style: AppTheme.b(13,
                                  color: AppTheme.red,
                                  weight: FontWeight.w700)),
                        ]),
                      ),
                      const SizedBox(width: 10),

                      // Combo progress bar (7 segments)
                      Expanded(
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Row(
                              children: List.generate(comboSegments, (i) {
                                final bool filled = _combo > i;
                                final Color segColor = comboActive
                                    ? AppTheme.gold
                                    : AppTheme.accent;
                                return Expanded(
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 250),
                                    margin: const EdgeInsets.only(right: 3),
                                    height: 12,
                                    decoration: BoxDecoration(
                                      color:
                                          filled ? segColor : AppTheme.surface3,
                                      borderRadius: BorderRadius.circular(4),
                                      boxShadow: filled
                                          ? [
                                              BoxShadow(
                                                color:
                                                    segColor.withOpacity(0.4),
                                                blurRadius: 6,
                                              )
                                            ]
                                          : [],
                                    ),
                                  ),
                                );
                              }),
                            ),
                            if (_showBonusTime)
                              Positioned(
                                top: -20,
                                right: 0,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 7, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: AppTheme.green,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Text('+4s',
                                      style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800)),
                                ),
                              ),
                          ],
                        ),
                      ),

                      // Combo number
                      const SizedBox(width: 8),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: Text(
                          '${_combo > 7 ? 7 : _combo}/7',
                          key: ValueKey<int>(_combo),
                          style: AppTheme.b(13,
                              color: comboActive
                                  ? AppTheme.gold
                                  : AppTheme.textMuted,
                              weight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // ── Kelime karti
                  AnimatedBuilder(
                    animation: _shakeAnim,
                    builder: (ctx, child) => Transform.translate(
                      offset: Offset(_shakeAnim.value, 0),
                      child: child,
                    ),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 28),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF4C1D95), Color(0xFF6D28D9)],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                              color: AppTheme.purpleDeep.withOpacity(0.4),
                              blurRadius: 20,
                              offset: const Offset(0, 8)),
                        ],
                      ),
                      child: Text(
                        _currentQ!['word'] as String,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── Siklar (alta alta, 4 tane) ve Jokerler
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.only(bottom: 20),
                      children: [
                        ...(_currentQ!['options'] as List<String>).map((opt) {
                          Color bg = AppTheme.surface2;
                          Color borderColor = AppTheme.border;
                          Color textColor = AppTheme.text;
                          bool isDisabled = _disabledOptions.contains(opt);

                          if (_cevaplandi && !isDisabled) {
                            if (opt == _currentQ!['correct']) {
                              bg = AppTheme.green.withOpacity(0.18);
                              borderColor = AppTheme.green;
                              textColor = AppTheme.green;
                            } else if (opt == _secilenCevap) {
                              bg = AppTheme.red.withOpacity(0.18);
                              borderColor = AppTheme.red;
                              textColor = AppTheme.red;
                            }
                          }

                          // X2'de ayni soruya tekrar basildiginda secilen yanlislari karart
                          if (isDisabled) {
                            bg = Colors.grey.withOpacity(0.1);
                            borderColor = Colors.grey.withOpacity(0.2);
                            textColor = Colors.grey.withOpacity(0.5);
                          }

                          return GestureDetector(
                            onTap: () => _cevapKontrol(opt),
                            child: AnimatedOpacity(
                              duration: const Duration(milliseconds: 300),
                              opacity: isDisabled ? 0.3 : 1.0,
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 15),
                                decoration: BoxDecoration(
                                  color: bg,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                      color: borderColor, width: 1.5),
                                ),
                                child: Text(
                                  opt,
                                  style: AppTheme.b(14,
                                      color: textColor,
                                      weight: FontWeight.w600),
                                ),
                              ),
                            ),
                          );
                        }),

                        const SizedBox(height: 16),
                        // ── Joker Paneli (Şıkların hemen altında)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _jokerButton(
                              label: '50/50',
                              isUsed: _joker50Used,
                              onTap: () {
                                if (_joker50Used ||
                                    _currentQ == null ||
                                    _cevaplandi) return;
                                setState(() {
                                  _joker50Used = true;
                                  final ans = _currentQ!['correct'] as String;
                                  final ops =
                                      List<String>.from(_currentQ!['options']);
                                  ops.remove(ans);
                                  ops.shuffle();
                                  _disabledOptions.add(ops[0]);
                                  _disabledOptions.add(ops[1]);
                                });
                              },
                            ),
                            _jokerButton(
                              label: 'x2',
                              isUsed: _jokerX2Used,
                              onTap: () {
                                if (_jokerX2Used || _cevaplandi) return;
                                setState(() {
                                  _jokerX2Used = true;
                                  _isX2Active = true;
                                });
                              },
                            ),
                            _jokerButton(
                              icon: Icons.sync,
                              isUsed: _jokerSkipUsed,
                              onTap: () {
                                if (_jokerSkipUsed || _cevaplandi) return;
                                setState(() {
                                  _jokerSkipUsed = true;
                                });
                                _nextQuestion();
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// AYARLAR SEKMESI
// ═════════════════════════════════════════════════════════════════════════════

class AyarlarSekmesi extends StatefulWidget {
  const AyarlarSekmesi({super.key});
  @override
  State<AyarlarSekmesi> createState() => _AyarlarSekmesiState();
}

class _AyarlarSekmesiState extends State<AyarlarSekmesi> {
  Widget _settingSwitch(
      String title, String sub, bool val, Function(bool) onChanged) {
    return SwitchListTile(
      title: Text(title, style: AppTheme.b(14, weight: FontWeight.w600)),
      subtitle: Text(sub, style: AppTheme.b(12, color: AppTheme.textMuted)),
      value: val,
      activeThumbColor: AppTheme.purple,
      onChanged: (v) => setState(() => onChanged(v)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: AppBar(
          title:
              Text('Ayarlar', style: AppTheme.b(17, weight: FontWeight.w700)),
          centerTitle: true,
        ),
        body: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
          children: [
            _settingSwitch(
                'Dil Tercihi',
                GameSettings.isTurkishToEnglish
                    ? 'Türkçe → İngilizce'
                    : 'İngilizce → Türkçe',
                GameSettings.isTurkishToEnglish,
                (v) => GameSettings.isTurkishToEnglish = v),
            const Divider(color: AppTheme.border),
            _settingSwitch(
                'Dinleme Modu',
                GameSettings.isListeningMode ? 'Açık (Sadece Ses)' : 'Kapalı',
                GameSettings.isListeningMode,
                (v) => GameSettings.isListeningMode = v),
            const Divider(color: AppTheme.border),
            _settingSwitch(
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
                  onChanged: (v) =>
                      setState(() => GameSettings.timerDuration = v),
                ),
              ),
            ],
          ],
        ));
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// BOŞLUK DOLDURMA EKRANI
// ═════════════════════════════════════════════════════════════════════════════

const _kCategoryEmojis = {
  'Günlük Yaşam': '🏠',
  'Seyahat': '✈️',
  'İş & Kariyer': '💼',
  'Eğitim': '📚',
  'Teknoloji': '💻',
  'Sağlık': '🩺',
  'Duygular': '❤️',
  'Doğa & Çevre': '🌿',
  'Yiyecek & İçecek': '🍕',
  'Spor & Hobiler': '⚽',
  'Sosyal Hayat': '👥',
  'Ekonomi': '💰',
  'Bilim': '🔬',
  'Sanat & Kültür': '🎨',
  'Politika': '🏛️',
  'Diğer': '📌',
};

// ── KATEGORİ SEÇİM EKRANI ────────────────────────────────────────────────────
class BoslukDoldurmaKategoriEkrani extends StatefulWidget {
  const BoslukDoldurmaKategoriEkrani({super.key});
  @override
  State<BoslukDoldurmaKategoriEkrani> createState() =>
      _BoslukDoldurmaKategoriEkraniState();
}

class _BoslukDoldurmaKategoriEkraniState
    extends State<BoslukDoldurmaKategoriEkrani> {
  List<Map<String, dynamic>> _all = [];
  Map<String, List<Map<String, dynamic>>> _byCategory = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final raw = await rootBundle.loadString('assets/sentences.json');
    final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    // Sadece dolu cümleleri al
    final valid = list
        .where((e) => (e['sentence_en'] as String?)?.contains('___') == true)
        .toList();
    final Map<String, List<Map<String, dynamic>>> grouped = {};
    for (final e in valid) {
      final cat = (e['category'] as String?) ?? 'Diğer';
      grouped.putIfAbsent(cat, () => []).add(e);
    }
    if (mounted) {
      setState(() {
        _all = valid;
        _byCategory = grouped;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Boşluk Doldurma',
            style: AppTheme.b(18, weight: FontWeight.w700)),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline_rounded,
                color: AppTheme.textMuted),
            onPressed: () => showDialog(
              context: context,
              builder: (_) => AlertDialog(
                backgroundColor: AppTheme.surface,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20)),
                title: Row(children: [
                  const Text('📝', style: TextStyle(fontSize: 24)),
                  const SizedBox(width: 8),
                  Text('Boşluk Doldurma', style: AppTheme.h(17)),
                ]),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ('Kategori Seç', 'İlgilendiğin bir kategori seç.'),
                    (
                      'Cümleyi Oku',
                      'Boşluklu İngilizce cümleyi oku ve hangi kelime eksik olduğunu bul.'
                    ),
                    ('Şık Seç', '4 seçenekten doğru kelimeyi seç.'),
                    (
                      'SRS',
                      'Yanlış yaptıkların otomatik Tekrar listene eklenir.'
                    ),
                  ]
                      .map((e) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  margin:
                                      const EdgeInsets.only(top: 5, right: 10),
                                  width: 6,
                                  height: 6,
                                  decoration: const BoxDecoration(
                                    color: AppTheme.purpleLight,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                Expanded(
                                  child: RichText(
                                    text: TextSpan(children: [
                                      TextSpan(
                                        text: '${e.$1}  ',
                                        style: AppTheme.b(13,
                                            color: AppTheme.accent,
                                            weight: FontWeight.w700),
                                      ),
                                      TextSpan(
                                        text: e.$2,
                                        style: AppTheme.b(13,
                                            color: AppTheme.textMuted),
                                      ),
                                    ]),
                                  ),
                                ),
                              ],
                            ),
                          ))
                      .toList(),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text('Anladım',
                        style: AppTheme.b(14,
                            color: AppTheme.accent, weight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.purple))
          : _byCategory.isEmpty
              ? Center(
                  child: Text('Henüz cümle verisi yok.',
                      style: AppTheme.b(15, color: AppTheme.textMuted)))
              : GridView.builder(
                  padding: const EdgeInsets.all(18),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                    childAspectRatio: 1.15,
                  ),
                  itemCount: _byCategory.length,
                  itemBuilder: (ctx, i) {
                    final cat = _byCategory.keys.elementAt(i);
                    final count = _byCategory[cat]!.length;
                    final emoji = _kCategoryEmojis[cat] ?? '📌';
                    return GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => BoslukDoldurmaQuizEkrani(
                            category: cat,
                            sentences: _byCategory[cat]!,
                            allSentences: _all,
                          ),
                        ),
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              AppTheme.surface2,
                              AppTheme.surface3,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppTheme.border),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.purple.withOpacity(0.1),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(emoji, style: const TextStyle(fontSize: 36)),
                            const SizedBox(height: 10),
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 8),
                              child: Text(
                                cat,
                                style: AppTheme.b(13, weight: FontWeight.w700),
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppTheme.purple.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '$count soru',
                                style: AppTheme.b(11, color: AppTheme.accent),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}

// ── QUIZ EKRANI ───────────────────────────────────────────────────────────────
class BoslukDoldurmaQuizEkrani extends StatefulWidget {
  final String category;
  final List<Map<String, dynamic>> sentences;
  final List<Map<String, dynamic>> allSentences;

  const BoslukDoldurmaQuizEkrani({
    super.key,
    required this.category,
    required this.sentences,
    required this.allSentences,
  });

  @override
  State<BoslukDoldurmaQuizEkrani> createState() =>
      _BoslukDoldurmaQuizEkraniState();
}

class _BoslukDoldurmaQuizEkraniState
    extends State<BoslukDoldurmaQuizEkrani> {
  late List<Map<String, dynamic>> _questions;
  int _current = 0;
  int _correct = 0;
  int _wrong = 0;
  String? _dropped;
  bool _answered = false;
  late List<String> _choices;
  bool _finished = false;
  bool _isOver = false;

  @override
  void initState() {
    super.initState();
    final shuffled = List<Map<String, dynamic>>.from(widget.sentences)
      ..shuffle();
    _questions = shuffled.take(10).toList();
    _buildChoices();
  }

  void _buildChoices() {
    if (_questions.isEmpty) return;
    final q = _questions[_current];
    final correct = q['word'] as String;
    final cat = q['category'] as String? ?? '';
    final level = q['level'] as String? ?? '';

    final pool = widget.allSentences
        .where((e) => e['word'] != correct)
        .toList()
      ..sort((a, b) {
        int scoreA = 0, scoreB = 0;
        if (a['category'] == cat) scoreA += 2;
        if (a['level'] == level) scoreA += 1;
        if (b['category'] == cat) scoreB += 2;
        if (b['level'] == level) scoreB += 1;
        return scoreB.compareTo(scoreA);
      });
    pool.shuffle();
    final distractors = pool.take(3).map((e) => e['word'] as String).toList();
    _choices = [correct, ...distractors]..shuffle();
  }

  void _onDrop(String choice) async {
    if (_answered) return;
    final correct = _questions[_current]['word'] as String;
    final isCorrect = choice == correct;
    setState(() {
      _dropped = choice;
      _answered = true;
      _isOver = false;
      if (isCorrect) {
        _correct++;
      } else {
        _wrong++;
        SRSManager.addOrUpdateItem(
          correct,
          _questions[_current]['translation'] as String? ?? '',
          false,
        );
      }
    });
    await Future.delayed(const Duration(milliseconds: 1400));
    if (!mounted) return;
    if (_current + 1 >= _questions.length) {
      setState(() => _finished = true);
    } else {
      setState(() {
        _current++;
        _dropped = null;
        _answered = false;
        _isOver = false;
        _buildChoices();
      });
    }
  }

  Widget _buildSonuc() {
    final total = _questions.length;
    final pct = total == 0 ? 0 : (_correct * 100 ~/ total);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              pct >= 80 ? '🏆' : (pct >= 50 ? '👍' : '💪'),
              style: const TextStyle(fontSize: 64),
            ),
            const SizedBox(height: 20),
            Text('Bitti!', style: AppTheme.h(28)),
            const SizedBox(height: 8),
            Text(widget.category,
                style: AppTheme.b(15, color: AppTheme.textMuted)),
            const SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _statBox('$_correct', 'Doğru', AppTheme.green),
                const SizedBox(width: 20),
                _statBox('$_wrong', 'Yanlış', AppTheme.red),
                const SizedBox(width: 20),
                _statBox('%$pct', 'Başarı', AppTheme.gold),
              ],
            ),
            const SizedBox(height: 40),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.purple,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                padding:
                    const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
              ),
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back_rounded),
              label: const Text('Kategorilere Dön',
                  style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statBox(String val, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Column(children: [
        Text(val, style: AppTheme.h(22, color: color)),
        const SizedBox(height: 2),
        Text(label, style: AppTheme.b(12, color: AppTheme.textMuted)),
      ]),
    );
  }

  Widget _wordChip(String word) {
    final correct = _questions[_current]['word'] as String;
    Color chipColor = AppTheme.surface3;
    Color borderColor = AppTheme.border;
    if (_answered) {
      if (word == correct) {
        chipColor = AppTheme.green.withOpacity(0.2);
        borderColor = AppTheme.green;
      } else if (word == _dropped && word != correct) {
        chipColor = AppTheme.red.withOpacity(0.2);
        borderColor = AppTheme.red;
      }
    }

    final chip = AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: chipColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: AppTheme.purple.withOpacity(0.12),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Center(
        child: Text(
          word,
          style: AppTheme.b(15, weight: FontWeight.w700),
          textAlign: TextAlign.center,
        ),
      ),
    );

    if (_answered) return chip;

    return Draggable<String>(
      data: word,
      feedback: Material(
        color: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          decoration: BoxDecoration(
            color: AppTheme.purple,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: AppTheme.purple.withOpacity(0.5),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Text(
            word,
            style:
                AppTheme.b(15, color: Colors.white, weight: FontWeight.w800),
          ),
        ),
      ),
      childWhenDragging: Opacity(opacity: 0.35, child: chip),
      child: chip,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_finished) {
      return Scaffold(
        appBar: AppBar(
          title: Text(widget.category,
              style: AppTheme.b(17, weight: FontWeight.w700)),
        ),
        body: _buildSonuc(),
      );
    }

    final q = _questions[_current];
    final sentence = q['sentence_en'] as String? ?? '___';
    final translation = q['translation'] as String? ?? '';
    final correct = q['word'] as String;
    final parts = sentence.split('___');
    final emoji = _kCategoryEmojis[widget.category] ?? '📌';

    Color boxColor = _isOver
        ? AppTheme.purple.withOpacity(0.25)
        : (_answered
            ? (_dropped == correct
                ? AppTheme.green.withOpacity(0.2)
                : AppTheme.red.withOpacity(0.2))
            : AppTheme.surface3);
    Color boxBorder = _isOver
        ? AppTheme.purpleLight
        : (_answered
            ? (_dropped == correct ? AppTheme.green : AppTheme.red)
            : AppTheme.border);

    return Scaffold(
      appBar: AppBar(
        title: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(emoji, style: const TextStyle(fontSize: 18)),
          const SizedBox(width: 8),
          Text(widget.category,
              style: AppTheme.b(16, weight: FontWeight.w700)),
        ]),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // İlerleme
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${_current + 1} / ${_questions.length}',
                      style: AppTheme.b(13, color: AppTheme.textMuted)),
                  Row(children: [
                    const Icon(Icons.check_circle,
                        color: AppTheme.green, size: 16),
                    const SizedBox(width: 4),
                    Text('$_correct',
                        style: AppTheme.b(13, color: AppTheme.green)),
                    const SizedBox(width: 12),
                    const Icon(Icons.cancel, color: AppTheme.red, size: 16),
                    const SizedBox(width: 4),
                    Text('$_wrong',
                        style: AppTheme.b(13, color: AppTheme.red)),
                  ]),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: (_current + 1) / _questions.length,
                  backgroundColor: AppTheme.surface2,
                  valueColor: const AlwaysStoppedAnimation(AppTheme.purple),
                  minHeight: 6,
                ),
              ),
              const SizedBox(height: 28),

              // Cümle Kartı + Drop Target
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppTheme.surface2,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.border),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.purple.withOpacity(0.1),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 6,
                      runSpacing: 8,
                      children: [
                        if (parts.isNotEmpty)
                          Text(parts[0].trim(), style: AppTheme.b(17)),
                        DragTarget<String>(
                          onWillAcceptWithDetails: (_) {
                            if (!_answered) setState(() => _isOver = true);
                            return !_answered;
                          },
                          onLeave: (_) => setState(() => _isOver = false),
                          onAcceptWithDetails: (d) => _onDrop(d.data),
                          builder: (ctx, candidate, rejected) {
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              constraints: const BoxConstraints(
                                  minWidth: 100, minHeight: 40),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                color: boxColor,
                                borderRadius: BorderRadius.circular(10),
                                border:
                                    Border.all(color: boxBorder, width: 2),
                              ),
                              child: Center(
                                child: _dropped == null
                                    ? Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(Icons.drag_indicator,
                                              color: AppTheme.textMuted,
                                              size: 16),
                                          const SizedBox(width: 4),
                                          Text('buraya bırak',
                                              style: AppTheme.b(13,
                                                  color:
                                                      AppTheme.textMuted)),
                                        ],
                                      )
                                    : Text(
                                        _dropped!,
                                        style: AppTheme.b(15,
                                            color: _answered
                                                ? (_dropped == correct
                                                    ? AppTheme.green
                                                    : AppTheme.red)
                                                : AppTheme.accent,
                                            weight: FontWeight.w800),
                                      ),
                              ),
                            );
                          },
                        ),
                        if (parts.length > 1)
                          Text(parts[1].trim(), style: AppTheme.b(17)),
                      ],
                    ),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 300),
                      child: _answered
                          ? Padding(
                              padding: const EdgeInsets.only(top: 14),
                              child: Text(
                                '"$correct" → $translation',
                                style: AppTheme.b(13, color: AppTheme.gold),
                                textAlign: TextAlign.center,
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),
              Text(
                '☝️ Doğru kelimeyi sürükleyip boşluğa bırak',
                style: AppTheme.b(12, color: AppTheme.textMuted),
                textAlign: TextAlign.center,
              ),
              const Spacer(),

              // 2×2 Kelime Grid
              GridView.count(
                shrinkWrap: true,
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 2.8,
                physics: const NeverScrollableScrollPhysics(),
                children: _choices.map(_wordChip).toList(),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// FLASHCARD (TINDER STİLİ) EKRANI
// ═════════════════════════════════════════════════════════════════════════════

class FlashcardTekrarEkrani extends StatefulWidget {
  const FlashcardTekrarEkrani({super.key});

  @override
  State<FlashcardTekrarEkrani> createState() => _FlashcardTekrarEkraniState();
}

class _FlashcardTekrarEkraniState extends State<FlashcardTekrarEkrani> {
  List<Map<String, dynamic>> _dueItems = [];
  bool _isLoading = true;
  double _dragX = 0;
  double _dragY = 0;
  double _angle = 0;

  @override
  void initState() {
    super.initState();
    _loadItems();
  }

  /// Tab'a geçildiğinde dışarıdan çağrılır – SRS listesini yeniler.
  Future<void> refresh() => _loadItems();

  Future<void> _loadItems() async {
    final items = await SRSManager.getDueItems();
    if (mounted) {
      setState(() {
        _dueItems = List<Map<String, dynamic>>.from(items.reversed);
        _isLoading = false;
      });
    }
  }

  void _onPanUpdate(DragUpdateDetails details) {
    setState(() {
      _dragX += details.delta.dx;
      _dragY += details.delta.dy;
      _angle = _dragX / 500.0;
    });
  }

  void _onPanEnd(DragEndDetails details) {
    if (_dragX > 120) {
      _processSwipe(true);
    } else if (_dragX < -120) {
      _processSwipe(false);
    } else {
      setState(() {
        _dragX = 0;
        _dragY = 0;
        _angle = 0;
      });
    }
  }

  void _processSwipe(bool knewIt) async {
    if (_dueItems.isEmpty) return;

    final item = _dueItems.last;
    await SRSManager.addOrUpdateItem(
        item['word'] ?? '', item['mean'] ?? item['meaning'] ?? '', knewIt);

    setState(() {
      _dueItems.removeLast();
      _dragX = 0;
      _dragY = 0;
      _angle = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Akıllı Tekrar',
            style: AppTheme.b(18, weight: FontWeight.w700)),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline_rounded,
                color: AppTheme.textMuted),
            tooltip: 'Nasıl çalışır?',
            onPressed: () {
              final ctx = context;
              showDialog(
                context: ctx,
                builder: (_) => AlertDialog(
                  backgroundColor: AppTheme.surface,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20)),
                  title: Row(children: [
                    const Text('🃏', style: TextStyle(fontSize: 24)),
                    const SizedBox(width: 8),
                    Text('Akıllı Tekrar', style: AppTheme.h(17)),
                  ]),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ('Kartı Çevir', 'Karta dokun → Türkçe anlamını gör.'),
                      (
                        'Sağa Kaydır',
                        'Kelimeyi biliyorsan sağa swipe yap → Kutu artar.'
                      ),
                      (
                        'Sola Kaydır',
                        'Bilmiyorsan sola swipe yap → Kutu sıfırlanır, yakında tekrar gelir.'
                      ),
                      (
                        'Kutular',
                        'Kutu ne kadar yüksekse tekrar aralığı o kadar uzundur.'
                      ),
                    ]
                        .map((e) => Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    margin: const EdgeInsets.only(
                                        top: 4, right: 10),
                                    width: 6,
                                    height: 6,
                                    decoration: const BoxDecoration(
                                      color: AppTheme.purpleLight,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  Expanded(
                                    child: RichText(
                                      text: TextSpan(children: [
                                        TextSpan(
                                          text: '${e.$1}  ',
                                          style: AppTheme.b(13,
                                              color: AppTheme.accent,
                                              weight: FontWeight.w700),
                                        ),
                                        TextSpan(
                                          text: e.$2,
                                          style: AppTheme.b(13,
                                              color: AppTheme.textMuted),
                                        ),
                                      ]),
                                    ),
                                  ),
                                ],
                              ),
                            ))
                        .toList(),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text('Anladım',
                          style: AppTheme.b(14,
                              color: AppTheme.accent, weight: FontWeight.w600)),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.purple))
          : _dueItems.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('🎉', style: TextStyle(fontSize: 60)),
                      const SizedBox(height: 16),
                      Text('Tüm tekrarlarını bitirdin!', style: AppTheme.h(20)),
                      const SizedBox(height: 8),
                      Text('Harika gidiyorsun.',
                          style: AppTheme.b(15, color: AppTheme.textMuted)),
                    ],
                  ),
                )
              : SafeArea(
                  child: Center(
                    child: Builder(builder: (context) {
                      final item = _dueItems.last;
                      Widget card = FlipCardWidget(
                        key: ValueKey(item['word']),
                        word: item['word'] ?? 'Bilinmeyen Kelime',
                        meaning:
                            item['mean'] ?? item['meaning'] ?? 'Bilinmiyor',
                        box: item['box'] ?? 0,
                        swipeInstruction: _getSwipeInstruction(),
                        swipeColor: _getSwipeColor(),
                      );

                      return GestureDetector(
                        onPanUpdate: _onPanUpdate,
                        onPanEnd: _onPanEnd,
                        child: Transform.translate(
                          offset: Offset(_dragX, _dragY),
                          child: Transform.rotate(
                            angle: _angle,
                            child: card,
                          ),
                        ),
                      );
                    }),
                  ),
                ),
    );
  }

  String? _getSwipeInstruction() {
    if (_dragX > 50) return 'BİLİYORUM';
    if (_dragX < -50) return 'TEKRAR ÇALIŞ';
    return null;
  }

  Color? _getSwipeColor() {
    if (_dragX > 50)
      return Colors.green.withOpacity((_dragX.abs() / 200).clamp(0, 0.6));
    if (_dragX < -50)
      return Colors.red.withOpacity((_dragX.abs() / 200).clamp(0, 0.6));
    return null;
  }
}

class FlipCardWidget extends StatefulWidget {
  final String word;
  final String meaning;
  final int box;
  final String? swipeInstruction;
  final Color? swipeColor;

  const FlipCardWidget({
    super.key,
    required this.word,
    required this.meaning,
    required this.box,
    this.swipeInstruction,
    this.swipeColor,
  });

  @override
  State<FlipCardWidget> createState() => _FlipCardWidgetState();
}

class _FlipCardWidgetState extends State<FlipCardWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;
  bool isFront = true;
  final FlutterTts flutterTts = FlutterTts();

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 350));
    _anim = Tween<double>(begin: 0, end: 1)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _flip() {
    if (isFront) {
      _ctrl.forward();
    } else {
      _ctrl.reverse();
    }
    isFront = !isFront;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
        onTap: _flip,
        child: AnimatedBuilder(
          animation: _anim,
          builder: (ctx, child) {
            final angle = _anim.value * 3.14159;
            bool showFront = angle <= 1.57;

            return Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.001)
                ..rotateY(angle),
              child: showFront
                  ? _buildCard(true)
                  : Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.identity()..rotateY(3.14159),
                      child: _buildCard(false),
                    ),
            );
          },
        ));
  }

  Widget _buildCard(bool isFrontFace) {
    return Container(
      width: MediaQuery.of(context).size.width * 0.85,
      height: MediaQuery.of(context).size.height * 0.55,
      decoration: BoxDecoration(
        color: AppTheme.surface2,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(
            color: widget.swipeColor != null
                ? widget.swipeColor!.withOpacity(0.5)
                : AppTheme.border,
            width: 2),
        boxShadow: [
          BoxShadow(
            color: widget.swipeColor ?? AppTheme.purple.withOpacity(0.15),
            blurRadius: 30,
            spreadRadius: 2,
            offset: const Offset(0, 10),
          )
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: Stack(
          children: [
            if (widget.swipeColor != null)
              Positioned.fill(
                child: Container(color: widget.swipeColor),
              ),
            Padding(
              padding: const EdgeInsets.all(32.0),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppTheme.surface3,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text('Kutu ${widget.box}',
                          style: AppTheme.b(12,
                              color: AppTheme.textMuted,
                              weight: FontWeight.w700)),
                    ),
                    const Spacer(),
                    if (isFrontFace) ...[
                      Text(widget.word,
                          style: AppTheme.h(40), textAlign: TextAlign.center),
                      const SizedBox(height: 16),
                      Text('Çevirmek için dokun',
                          style: AppTheme.b(14, color: AppTheme.textMuted)),
                    ] else ...[
                      Text(widget.meaning,
                          style: AppTheme.h(32, color: AppTheme.gold),
                          textAlign: TextAlign.center),
                      const SizedBox(height: 24),
                      GestureDetector(
                        onTap: () => flutterTts.speak(widget.word),
                        child: Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppTheme.purple.withOpacity(0.2),
                            border: Border.all(
                                color: AppTheme.purple.withOpacity(0.5)),
                          ),
                          child: const Icon(Icons.volume_up_rounded,
                              color: AppTheme.purpleLight, size: 30),
                        ),
                      )
                    ],
                    const Spacer(),
                    if (isFrontFace)
                      const Text('BİLİYORUM 👉',
                          style: TextStyle(
                              color: AppTheme.textMuted,
                              fontSize: 10,
                              letterSpacing: 1.5))
                    else
                      const Text('👈 TEKRAR ÇALIŞ',
                          style: TextStyle(
                              color: AppTheme.textMuted,
                              fontSize: 10,
                              letterSpacing: 1.5)),
                  ],
                ),
              ),
            ),
            if (widget.swipeInstruction != null)
              Positioned(
                  top: 40,
                  left: 0,
                  right: 0,
                  child: Center(
                      child: Transform.rotate(
                          angle: widget.swipeInstruction == 'BİLİYORUM'
                              ? -0.2
                              : 0.2,
                          child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 8),
                              decoration: BoxDecoration(
                                border: Border.all(
                                    color:
                                        widget.swipeInstruction == 'BİLİYORUM'
                                            ? Colors.green
                                            : Colors.red,
                                    width: 3),
                                borderRadius: BorderRadius.circular(12),
                                color: widget.swipeInstruction == 'BİLİYORUM'
                                    ? Colors.green.withOpacity(0.2)
                                    : Colors.red.withOpacity(0.2),
                              ),
                              child: Text(widget.swipeInstruction!,
                                  style: TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 2,
                                    color:
                                        widget.swipeInstruction == 'BİLİYORUM'
                                            ? Colors.green
                                            : Colors.red,
                                  ))))))
          ],
        ),
      ),
    );
  }
}
