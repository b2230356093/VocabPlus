"""
Kelimeler.json -> sentences.json
Gemini API ile her kelime için boşluklu İngilizce örnek cümle üretir.
Dakikada max 20 istek (3s bekleme), kesintisiz devam (progress.json).

Kullanım: py generate_sentences.py
"""

import json, time, pathlib, sys, re
import urllib.request, urllib.error

# ── Ayarlar ──────────────────────────────────────────────────────────────────
try:
    with open("api_key.txt", "r") as f:
        # Ilk satiri atla, 2. satirdaki (veya ilk bos olmayan satirdaki) key'i al
        API_KEY = [line.strip() for line in f if line.strip() and not line.startswith('#')][0]
except FileNotFoundError:
    API_KEY = "YOUR_API_KEY_HERE"
    
MODEL        = "gemini-flash-lite-latest"
DELAY        = 3.1          # saniye (dakikada ~19 istek)
MAX_RETRIES  = 3

BASE = pathlib.Path(r"C:\Projects\vocab")
SRC  = BASE / "assets" / "kelimeler.json"
OUT  = BASE / "assets" / "sentences.json"
PROG = BASE / "assets" / "sentences_progress.json"   # resume checkpoint

# ── Yardımcılar ───────────────────────────────────────────────────────────────
def call_gemini(prompt: str) -> str:
    url = (
        f"https://generativelanguage.googleapis.com/v1beta/models/"
        f"{MODEL}:generateContent?key={API_KEY}"
    )
    body = json.dumps({
        "contents": [{"parts": [{"text": prompt}]}],
        "generationConfig": {"temperature": 0.4, "maxOutputTokens": 300}
    }).encode()
    req = urllib.request.Request(
        url, data=body, headers={"Content-Type": "application/json"}, method="POST"
    )
    with urllib.request.urlopen(req, timeout=30) as r:
        data = json.loads(r.read())
    try:
        content = data["candidates"][0]["content"]["parts"][0]["text"].strip()
        return content
    except (KeyError, IndexError):
        raise ValueError(f"Geçersiz API cevabı: {data}")

def make_prompt(word: str, tr: str, level: str) -> str:
    return f"""You are an English language teacher creating vocabulary exercises.

For the English word "{word}" (Turkish: {tr}, CEFR level: {level}), do TWO things:

1. Choose ONE category that best fits this word from these options:
   Günlük Yaşam, Seyahat, İş & Kariyer, Eğitim, Teknoloji, Sağlık,
   Duygular, Doğa & Çevre, Yiyecek & İçecek, Spor & Hobiler,
   Sosyal Hayat, Ekonomi, Bilim, Sanat & Kültür, Politika, Diğer

2. Write one natural English FILL-IN-THE-BLANK sentence (max 10 words total).
   Replace exactly the word "{word}" with ___.

Return ONLY this JSON (no markdown, no extra text):
{{"category": "...", "sentence_en": "..."}}"""

def parse_response(raw: str) -> dict:
    # JSON bloğunu ayıkla
    m = re.search(r'\{.*?\}', raw, re.DOTALL)
    if not m:
        raise ValueError(f"JSON bulunamadı: {raw[:120]}")
    return json.loads(m.group())

# ── Ana akış ──────────────────────────────────────────────────────────────────
def main():
    words = json.loads(SRC.read_text(encoding="utf-8"))
    total = len(words)

    # Mevcut çıktıyı yükle (resume)
    done: dict[str, dict] = {}
    if OUT.exists():
        existing = json.loads(OUT.read_text(encoding="utf-8"))
        done = {e["word"]: e for e in existing}

    results = list(done.values())
    done_words = set(done.keys())

    remaining = [w for w in words if w["en"] not in done_words]
    print(f"Toplam: {total} | Tamamlanan: {len(done_words)} | Kalan: {len(remaining)}")

    for idx, w in enumerate(remaining, 1):
        en    = w["en"]
        tr    = w.get("tr", "")
        level = w.get("level", "B1")

        for attempt in range(1, MAX_RETRIES + 1):
            try:
                raw  = call_gemini(make_prompt(en, tr, level))
                data = parse_response(raw)
                entry = {
                    "word":        en,
                    "translation": tr,
                    "category":    data.get("category", "Diğer"),
                    "level":       level,
                    "sentence_en": data.get("sentence_en", "")
                }
                results.append(entry)
                done_words.add(en)

                pct = (len(done_words) / total) * 100
                print(f"[{len(done_words)}/{total} %{pct:.1f}] {en}: {entry['sentence_en']}", flush=True)
                # Her kelimede kaydet
                OUT.write_text(json.dumps(results, ensure_ascii=False, indent=2), encoding="utf-8")
                break

            except urllib.error.HTTPError as e:
                body = e.read().decode(errors="ignore")
                print(f"  HTTP {e.code} – {en} (deneme {attempt}): {body[:120]}", flush=True)
                if e.code in (429, 500, 503):
                    time.sleep(10 * attempt)
                else:
                    break

            except Exception as ex:
                print(f"  Hata – {en} (deneme {attempt}): {ex}", flush=True)
                time.sleep(5)

        time.sleep(DELAY)

    print(f"\nTamamlandı! {len(results)} giriş → {OUT}", flush=True)

if __name__ == "__main__":
    main()
