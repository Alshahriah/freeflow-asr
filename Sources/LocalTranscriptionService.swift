import Foundation
#if FREEFLOW_TINYASR
import AVFoundation
import CTinyASR
#endif

enum DictationBackend: String, CaseIterable, Identifiable, Sendable {
    case cloud
    case localEnglish = "local-english"
    case localHindi = "local-hindi"
    case localHinglish = "local-hinglish"

    static let storageKey = "dictation_backend"

    static var includesLocalEngine: Bool {
        #if FREEFLOW_TINYASR
        true
        #else
        false
        #endif
    }

    var id: String { rawValue }
    var isLocal: Bool { self != .cloud }

    var title: String {
        switch self {
        case .cloud: "API provider"
        case .localEnglish: "On-device English"
        case .localHindi: "On-device Hindi"
        case .localHinglish: "On-device Hinglish"
        }
    }

    var localModel: (language: String, filename: String)? {
        switch self {
        case .cloud: nil
        case .localEnglish: ("en", "en-ru-uk.tzf")
        case .localHindi, .localHinglish: ("hi", "hi-mr-ur.tzf")
        }
    }
}

enum LocalTranscriptionError: LocalizedError {
    case unavailable
    case missingModels
    case audioFormat
    case engine(String)

    var errorDescription: String? {
        switch self {
        case .unavailable: "This FreeFlow build does not include TinyASR."
        case .missingModels: "TinyASR model files are missing from the FreeFlow app."
        case .audioFormat: "On-device dictation requires 16 kHz mono audio."
        case .engine(let message): "TinyASR could not transcribe the recording. \(message)"
        }
    }
}

actor LocalTranscriptionService {
    static let shared = LocalTranscriptionService()

    #if FREEFLOW_TINYASR
    private var model: OpaquePointer?
    private var loadedModelURL: URL?
    #endif

    func transcribe(
        fileURL: URL,
        backend: DictationBackend,
        modelsDirectory: URL? = Bundle.main.resourceURL?.appendingPathComponent("TinyASR")
    ) throws -> String {
        #if FREEFLOW_TINYASR
        try Task.checkCancellation()
        guard let selection = backend.localModel else { throw LocalTranscriptionError.unavailable }
        guard let modelsDirectory else { throw LocalTranscriptionError.missingModels }
        let modelURL = modelsDirectory.appendingPathComponent(selection.filename)
        let vadURL = modelsDirectory.appendingPathComponent("silero_vad.onnx")
        let model = try loadModel(from: modelURL, vadURL: vadURL)

        var error = [CChar](repeating: 0, count: 512)
        guard let decoder = tinyasr_file_new(model, selection.language, 4, &error, error.count) else {
            throw LocalTranscriptionError.engine(String(cString: error))
        }
        defer { tinyasr_file_free(decoder) }

        let audio = try AVAudioFile(forReading: fileURL, commonFormat: .pcmFormatFloat32, interleaved: false)
        let format = audio.processingFormat
        guard format.sampleRate == 16_000, format.channelCount == 1,
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 16_000),
              let samples = buffer.floatChannelData?[0] else {
            throw LocalTranscriptionError.audioFormat
        }

        var transcript = ""
        while audio.framePosition < audio.length {
            try Task.checkCancellation()
            try audio.read(into: buffer)
            guard buffer.frameLength > 0 else { break }
            tinyasr_file_push(decoder, samples, Int(buffer.frameLength))
            try appendDecodedWords(from: decoder, to: &transcript)
        }
        try Task.checkCancellation()
        tinyasr_file_finish(decoder)
        try appendDecodedWords(from: decoder, to: &transcript)
        try Task.checkCancellation()
        return backend == .localHinglish ? HinglishTransliteration.romanize(transcript) : transcript
        #else
        throw LocalTranscriptionError.unavailable
        #endif
    }

    #if FREEFLOW_TINYASR
    private func loadModel(from url: URL, vadURL: URL) throws -> OpaquePointer {
        if let model, loadedModelURL == url {
            return model
        }

        guard FileManager.default.isReadableFile(atPath: url.path),
              FileManager.default.isReadableFile(atPath: vadURL.path) else {
            throw LocalTranscriptionError.missingModels
        }
        guard tinyasr_version() >= 10 else {
            throw LocalTranscriptionError.engine("The bundled models require TinyASR version 10 or newer.")
        }

        if let model { tinyasr_free(model) }
        model = nil
        loadedModelURL = nil

        var error = [CChar](repeating: 0, count: 512)
        guard let loaded = tinyasr_load_file(url.path, vadURL.path, &error, error.count) else {
            throw LocalTranscriptionError.engine(String(cString: error))
        }
        tinyasr_set_threads(loaded, UInt32(min(4, ProcessInfo.processInfo.activeProcessorCount)))
        model = loaded
        loadedModelURL = url
        return loaded
    }

    private struct Word: Decodable {
        var text: String
        var join: Bool?
    }

    private func appendDecodedWords(from decoder: OpaquePointer, to transcript: inout String) throws {
        while let json = tinyasr_file_next(decoder) {
            try Task.checkCancellation()
            let words = try JSONDecoder().decode([Word].self, from: Data(String(cString: json).utf8))
            for word in words {
                if !transcript.isEmpty && word.join != true { transcript.append(" ") }
                transcript.append(word.text)
            }
        }
    }
    #endif
}
