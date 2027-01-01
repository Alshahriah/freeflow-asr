# freeflow-asr

I forked [FreeFlow](https://github.com/zachlatta/freeflow) for my own Mac and
integrated [Telegram's TinyASR](https://huggingface.co/TelegramMessenger/TinyASR)
as an on-device speech recognizer. I wanted to hold the same dictation shortcut
while switching between English and Hindi, then paste something like
`Kal hamari meeting hai.` without sending the recording to an API.

## What I changed

FreeFlow already had the macOS pieces I needed. It records from the microphone,
handles the dictation shortcuts, and inserts the result in the active text field.
I added TinyASR at the point where the app turns a finished recording into text.
The rest of the dictation flow still runs through FreeFlow.

### Build TinyASR as a library

[Upstream TinyASR](https://github.com/dkaraush/tinyasr) is written in Rust and has
a C API. I kept FreeFlow's Make and `swiftc` build. The `tinyasr-app` target
fetches only the Rust sources and C header from a pinned upstream commit, builds
`libtinyasr.a` with Cargo's `c-api` feature, and links it into the Swift app. A
small Clang module lets Swift call the C API. The build unpacks the model files
into the app's resources, alongside the model licenses.

See [Makefile](Makefile), [the source fetcher](Support/CTinyASR/fetch-source.py),
and [the C module](Support/CTinyASR/module.modulemap).

### Decode the recording locally

FreeFlow already writes a 16 kHz mono WAV. When I release the shortcut,
[the Swift adapter](Sources/LocalTranscriptionService.swift) reads that WAV in
chunks, converts the samples to the float format TinyASR expects, and feeds them
to TinyASR's file decoder. The adapter runs outside the main actor and keeps the
selected model in memory between dictations. Both speech models share the Silero
voice activity detector.

[AppState](Sources/AppState.swift) remembers the selected backend for that
recording. In an on-device mode it takes the decoded text straight to FreeFlow's
insertion code. That path skips cloud streaming, transcription uploads, app
context capture, and AI cleanup. It saves the transcript in the local Run Log
and discards the temporary WAV. Setup can use a local mode without an API key.

### Write Hindi in Latin letters

English uses TinyASR's `en` mode. Hindi and Hinglish both use its `hi` mode,
which can return Hindi in Devanagari alongside English words in Latin letters.
I added a [local transliteration step](Sources/HinglishTransliteration.swift)
for Hinglish. It uses macOS's text transform for the Devanagari words and applies
a few Hindi spelling rules, such as dropping the unwritten vowel that would
otherwise turn `kal` into `kala`. English text passes through unchanged.

| Mode | Example output |
| --- | --- |
| On-device English | `Our meeting is tomorrow.` |
| On-device Hindi | `कल हमारी meeting है.` |
| On-device Hinglish | `Kal hamari meeting hai.` |

For a recording with full English sentences and Hindi mixed in, I select
**On-device Hinglish**. The app uses the selected mode for the whole recording.
Roman Hindi spelling can vary, so the transliteration is approximate.

## Build it

Install the macOS command-line developer tools, Rust with Cargo, and Python 3.
From a checkout of this fork, download these three archives into
`tinyasr/models/`.

| File | Used for |
| --- | --- |
| [en-ru-uk.tzf.gz](https://huggingface.co/TelegramMessenger/TinyASR/resolve/main/models/en-ru-uk.tzf.gz) | English |
| [hi-mr-ur.tzf.gz](https://huggingface.co/TelegramMessenger/TinyASR/resolve/main/models/hi-mr-ur.tzf.gz) | Hindi and Hinglish |
| [silero_vad.onnx.gz](https://huggingface.co/TelegramMessenger/TinyASR/resolve/main/models/silero_vad.onnx.gz) | Detecting speech for both models |

Then build and open the development app.

```sh
make tinyasr-app CODESIGN_IDENTITY=-
open "build/tinyasr-app/FreeFlow Dev.app"
```

The first build needs a network connection to fetch the pinned TinyASR source.
The app bundles the models so it can transcribe offline. Git ignores the
archives and the built app.

Choose a mode in setup or under **Settings → General → Transcription**. Hold
`Fn` to speak and release it to transcribe, or use your configured shortcut.
The **API provider** option still uses the original FreeFlow provider settings.
See the [upstream README](https://github.com/zachlatta/freeflow#readme) for that
workflow.

## What I tested

`make check` passed and I built the app on Apple Silicon. I tested the adapter
with synthetic English, Hindi, and mixed recordings. One recording started
with a full English sentence, switched to `Kal hamari meeting hai`, then
switched back to English. The Hinglish mode kept all three parts. There are
[tests for the transliteration](Tests/HinglishTransliterationTests.swift),
including the example above and preservation of English text.

Live microphone, shortcut, and paste testing is still pending.

## Credits and licenses

[FreeFlow](https://github.com/zachlatta/freeflow) is the original macOS app and
is licensed under the [MIT License](LICENSE). This fork uses the
[TinyASR library and TelegramMessenger model packs](https://huggingface.co/TelegramMessenger/TinyASR)
and [Silero VAD](https://github.com/snakers4/silero-vad). The build includes both
licenses. See [third-party notices](ThirdPartyNotices.md).
