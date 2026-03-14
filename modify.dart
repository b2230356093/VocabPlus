import 'dart:io';

void main() {
  File file = File('lib/main.dart');
  String content = file.readAsStringSync();

  // 1. Modify Giris Ekranı Layout
  String girisOld = """              GestureDetector(
                onTap: _showAchievementsDialog,
                child: _iconBox(const Text('🏆', style: TextStyle(fontSize: 20))),
              ),
            ]),

            const SizedBox(height: 16),
            GestureDetector(
              onTap: () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const KaydedilenListelerEkrani()));
              },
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
                     width: 30, height: 30,
                     decoration: BoxDecoration(
                       color: AppTheme.gold.withOpacity(0.2),
                       borderRadius: BorderRadius.circular(8),
                       border: Border.all(color: AppTheme.gold.withOpacity(0.3)),
                     ),
                     child: const Center(
                         child: Icon(Icons.bookmarks, color: AppTheme.gold, size: 16)),
                   ),
                   const SizedBox(width: 12),
                   Text('Kaydedilen Kelime Listeleri',
                       style: AppTheme.b(14, color: AppTheme.accent, weight: FontWeight.w600)),
                   const Spacer(),
                   const Icon(Icons.chevron_right, color: AppTheme.purpleDeep),
                ]),
              ),
            ),

            const SizedBox(height: 28),""";

  String girisNew = """              Column(
                children: [
                  GestureDetector(
                    onTap: _showAchievementsDialog,
                    child: _iconBox(const Text('🏆', style: TextStyle(fontSize: 20))),
                  ),
                  const SizedBox(height: 10),
                  GestureDetector(
                    onTap: () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const KaydedilenListelerEkrani()));
                    },
                    child: _iconBox(const Icon(Icons.bookmarks, color: AppTheme.gold, size: 20)),
                  ),
                ],
              ),
            ]),

            const SizedBox(height: 28),""";
  content = content.replaceAll(girisOld, girisNew);

  // 2. Modify trailing in _yanlislariGoster
  String trailingOld = """                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline, color: AppTheme.red),
                            onPressed: () async {
                              await SRSManager.removeItem(item['word']);
                              if (context.mounted) {
                                Navigator.pop(context);
                                _yanlislariGoster();
                                _checkSRSCount();
                              }
                            },
                          ),""";

  String trailingNew = """                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.bookmark_add, color: AppTheme.green),
                                onPressed: () {
                                  Navigator.pop(context);
                                  CustomListManager.showAddToListBottomSheet(
                                    context,
                                    item['word'],
                                    item['mean'],
                                    "Karışık",
                                  );
                                },
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline, color: AppTheme.red),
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
                          ),""";
  content = content.replaceAll(trailingOld, trailingNew);

  // 3. Add CustomListManager.showAddToListBottomSheet
  String customManagerOld = """class CustomListManager {
  static const String _key = 'custom_word_lists_v1';""";

  String customManagerNew = """class CustomListManager {
  static const String _key = 'custom_word_lists_v1';

  static void showAddToListBottomSheet(BuildContext context, String enWord, String trWord, String seviye) async {
    List<String> listNames = await CustomListManager.getAllListNames();
    if (!context.mounted) return;
    
    if (listNames.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Önce ana ekrandan bir liste oluşturmalısın!'))
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: AppTheme.surface3, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 16),
            Text('Hangi listeye eklensin?', style: AppTheme.h(18)),
            const SizedBox(height: 16),
            Expanded(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: listNames.length,
                itemBuilder: (ctxInner, i) {
                  return ListTile(
                    leading: const Icon(Icons.list, color: AppTheme.purpleLight),
                    title: Text(listNames[i], style: AppTheme.b(15)),
                    onTap: () async {
                      Map<String, dynamic> wordToAdd = {
                        'en': enWord,
                        'tr': trWord,
                        'level': seviye
                      };
                      bool success = await CustomListManager.addWordToList(listNames[i], wordToAdd);
                      if (ctxInner.mounted) {
                        Navigator.pop(ctxInner);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(success ? 'Kelime listeye eklendi!' : 'Liste zaten 20 kelime (dolu)!'))
                        );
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
  }""";
  content = content.replaceAll(customManagerOld, customManagerNew);

  // 4. Update the call in QuizEkrani and remove the old _listeyeEkleBottomSheet using Regex
  String quizEkraniTapOld = """                    GestureDetector(
                      onTap: () => _listeyeEkleBottomSheet(soru),
                      child: Container(""";

  String quizEkraniTapNew = """                    GestureDetector(
                      onTap: () => CustomListManager.showAddToListBottomSheet(
                        context,
                        soru['original_en'],
                        soru['original_tr'],
                        widget.seviye,
                      ),
                      child: Container(""";
  content = content.replaceAll(quizEkraniTapOld, quizEkraniTapNew);

  // Use regex to remove _listeyeEkleBottomSheet from _QuizEkraniState
  var pattern = RegExp(r'  void _listeyeEkleBottomSheet\(Map<String, dynamic> soru\) async \{.*?\n  \}\n', dotAll: true);
  content = content.replaceAll(pattern, '');

  file.writeAsStringSync(content);
  print('Changes applied successfully!');
}
