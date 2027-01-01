# FreeFlow with TinyASR

I forked FreeFlow for my own Mac. I wanted to switch between English and Hindi in
one recording and get Roman Hindi back, like `Kal hamari meeting hai.` This is a
personal fork of [FreeFlow](https://github.com/zachlatta/freeflow).

## Build

Install the macOS command-line developer tools, Rust (with Cargo), and Python 3.
Download these files into `tinyasr/models/` in the checkout. The build unpacks
them into the app bundle.

- [English model](https://huggingface.co/TelegramMessenger/TinyASR/resolve/main/models/en-ru-uk.tzf.gz)
- [Hindi model](https://huggingface.co/TelegramMessenger/TinyASR/resolve/main/models/hi-mr-ur.tzf.gz)
- [Silero voice activity detector](https://huggingface.co/TelegramMessenger/TinyASR/resolve/main/models/silero_vad.onnx.gz)

```sh
make tinyasr-app CODESIGN_IDENTITY=-
open "build/tinyasr-app/FreeFlow Dev.app"
```

The first build downloads the pinned [TinyASR](https://github.com/dkaraush/tinyasr)
source. Git ignores the model files and the built app.

## Dictate

Choose a mode during setup or in **Settings → General → Transcription**.

| Mode | Output |
| --- | --- |
| On-device English | `Our meeting is tomorrow.` |
| On-device Hindi | `कल हमारी meeting है.` |
| On-device Hinglish | `Kal hamari meeting hai.` |

I added Hinglish for recordings that contain both languages. It converts the Hindi
words to Latin letters and leaves English words as the model wrote them. Hold
`Fn` to record and release it to transcribe, or use your configured shortcut.

The on-device modes work without an API key. FreeFlow saves the transcript in
the local Run Log and discards the temporary recording. These modes skip app
context capture and AI cleanup. **API provider** is available for the original
provider-based workflow. The [upstream README](https://github.com/zachlatta/freeflow#readme)
covers that setup and the original app features.

## Checks

Run `make check` for the Swift checks and tests. The TinyASR adapter was also
tested with synthetic English, Hindi, and mixed speech. The live microphone,
shortcut, and paste flow still needs a manual check.

## License

FreeFlow is licensed under the [MIT License](LICENSE). The development build
includes the [TinyASR and Silero notices](ThirdPartyNotices.md).
