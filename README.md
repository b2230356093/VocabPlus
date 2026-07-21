# Vocab+

A Flutter (Dart) mobile app for learning English vocabulary. Published on Google Play as `app.vocabplus`.

## Overview

Vocab+ helps Turkish-speaking users learn English vocabulary across CEFR levels A1 through C1. It combines classic multiple-choice quizzes with spaced repetition (SRS), a timed "Time Attack" mode, swipeable flashcards, and fill-in-the-blank exercises.

## Features

### Home
- Level selection: A1, A2, B1, B2, C1
- Daily streak tracker
- Achievements dialog — per-level correct/total stats
- Quick access to Time Attack and Smart Review (SRS), with a badge showing words due
- "Show all my mistakes" shortcut

### Quiz
- Multiple-choice (4 options), question count adjustable via slider (5-50)
- Direction: English→Turkish or Turkish→English (set in Settings)
- Optional per-question timer
- "Listening Mode": the word is read aloud (TTS) instead of shown on screen
- On-demand pronunciation (TTS) and example sentences — fetched from the Free Dictionary API, falling back to Tatoeba, auto-translated to Turkish when that's the active direction
- Save any word straight to a custom list mid-quiz

### Time Attack (Zamana Karşı)
- 90-second timed round drawing from a weighted B1/B2/C1 word pool (50/35/15%)
- Score + combo system with max-combo tracking
- Three power-ups: 50/50 (removes two wrong options), 2x score, and skip
- End-of-round answer history

### Smart Review / SRS (Akıllı Tekrar)
- Leitner-box spaced repetition (5 boxes; review intervals grow from 1 day up to 5+ days)
- Home screen shows how many words are due
- Review is presented as flip flashcards

### Flashcards (Tekrar)
- Swipeable flip cards: tap to flip, swipe right = "I know it", swipe left = "study again"
- Cards labeled by Leitner box
- Pronunciation button on each card

### Fill in the Blank (Boşluk Doldurma)
- Sentence-completion exercise, browsable by 16 categories (Daily Life, Business & Career, Social Life, Emotions, Education, Politics, Art & Culture, Health, Technology, Economy, Nature & Environment, Travel, Food & Drink, Sports & Hobbies, Science, Other)

### Custom Lists (Listelerim)
- Create and manage custom word lists (up to 20 words each)
- Add words while quizzing, review list contents separately

### Settings
- **Language Direction**: quiz direction (English→Turkish / Turkish→English)
- **Listening Mode**: audio-only toggle
- **Timer**: on/off + duration slider (5-30s)

## Tech Stack

From `pubspec.yaml` (app version `1.0.1+10`, Dart SDK `>=3.0.0 <4.0.0`):

- Flutter / Dart
- `shared_preferences ^2.2.2` — local persistence (streaks, stats, SRS state, custom lists)
- `flutter_tts ^4.2.5` — text-to-speech for pronunciation
- `http ^1.6.0` — calls to dictionaryapi.dev and Tatoeba for example sentences
- `translator ^1.0.4+1` (`GoogleTranslator`) — auto-translates example sentences to Turkish
- `cupertino_icons ^1.0.8` — iOS-style icon set

Dev dependencies: `flutter_test`, `flutter_lints ^3.0.0`, `flutter_launcher_icons ^0.13.1` (generates the app icon from `assets/logo.png`)

## Data Files

- `assets/kelimeler.json` — 4,604 English/Turkish word pairs tagged by CEFR level: A1 (820), A2 (731), B1 (664), B2 (1,185), C1 (1,204). Used by Quiz, Flashcards, and Time Attack.
- `assets/sentences.json` — 2,340 fill-in-the-blank sentences (`sentence_en` with a `___` gap), tagged by level (A1 276, A2 276, B1 234, B2 672, C1 882) and category.

## Project Structure

All screens, manager classes, and widgets currently live in a single file (`main.dart`). App data lives in `assets/kelimeler.json` and `assets/sentences.json`; the launcher icon is generated from `assets/logo.png` via `flutter_launcher_icons`.

## Running the app

```
flutter pub get
flutter run
```

## Distribution

Published on Google Play as `app.vocabplus`, currently at version `1.0.1+10`.
