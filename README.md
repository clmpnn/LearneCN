# LearneCN

[![CI](https://github.com/clmpnn/LearneCN/actions/workflows/ci.yml/badge.svg)](https://github.com/clmpnn/LearneCN/actions/workflows/ci.yml)

A free study site for Mandarin, from the first tone to HSK 6. It runs in the browser,
with no account and no server, and keeps working without internet.

**Open it:** https://clmpnn.github.io/LearneCN/

![The writing page. The character 学 is being drawn stroke by stroke in a grid with numbered strokes. Beside it are its pinyin, meaning, radical and level.](screenshots/writing.png)

## What it does

- Plans every review for shortly before you would forget the word (spaced repetition)
- Leads through 30 stages, from no Mandarin at all to HSK 6
- Lets you draw characters, and tells you at once when a stroke goes the wrong way
- Asks 344,567 practice questions. Scripts made nearly all of them from open data
- Shows pinyin and zhuyin charts, with sound
- Looks up 120,594 dictionary entries by character, by pinyin or in English
- Lets you add your own questions, with pictures and spoken text

## How it is built

- Plain JavaScript, HTML and CSS, with no framework and no build step
- A service worker keeps the pages and the data you have opened, for use without
  internet
- The review plan follows [FSRS](https://github.com/open-spaced-repetition/fsrs4anki),
  the open formula that the flashcard app Anki also uses
- Python scripts prepare the study data

GitHub checks everything on every push: that each question has four different answers and
exactly one right one, that no link is broken, that the numbers on the home page are true,
and 138 checks of the review plan, the pinyin comparison and the color contrast.

If you have two minutes, these show the project best:

- [What is checked in the data](tools/validate.py)
- [The contrast check](tools/test-contrast.js), which reads the real colors from the
  style sheet
- [A small web server in PowerShell](serve.ps1) and [its tests](tools/test-serve.ps1)

## Run it on your machine

    git clone https://github.com/clmpnn/LearneCN.git
    cd LearneCN
    python -m http.server 8000

Then open http://localhost:8000. On Windows it works without Python too:

    powershell -ExecutionPolicy Bypass -File .\serve.ps1

## Run the checks

    python tools/validate.py
    node tools/test-srs.js
    node tools/test-pinyin.js
    node tools/test-contrast.js
    powershell -ExecutionPolicy Bypass -File tools\test-serve.ps1

## License

The code is GPL-3.0-or-later, see [LICENSE](LICENSE). The dictionary and
character data keep their own licenses, see
[THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).
