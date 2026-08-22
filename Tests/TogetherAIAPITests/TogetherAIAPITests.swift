import OpenAPIAsyncHTTPClient
import OpenAPIRuntime
import Testing
import TogetherAIAPI
import TogetherAIAPITypes
import UsefulThings

#if os(Linux)
@preconcurrency import struct Foundation.URL
@preconcurrency import struct Foundation.Data
@preconcurrency import struct Foundation.Date
#else
import struct Foundation.URL
import struct Foundation.Data
import struct Foundation.Date
#endif

struct TogetherAIAPITests {
    @Test func audioTranscriptions() async throws {
        let apiKey = togetherAPIKey()!

        let client = Client(
            serverURL: URL(string: "https://api.together.ai/v1")!,
            transport: AsyncHTTPClientTransport(),
            middlewares: [AuthenticationMiddleware(apiKey: apiKey)]
        )

        let request = Operations.audio_hyphen_transcriptions.Input(
            body: .multipartForm(
                MultipartBody([
                    .file(
                        .init(
                            payload: .init(
                                body: HTTPBody(
                                    try audioFileData()
                                )
                            ),
                            filename: "silence.wav"
                        )
                    ),
                    .model(
                        .init(
                            payload: .init(
                                body: HTTPBody(
                                    // "openai/whisper-large-v3"
                                    "nvidia/parakeet-tdt-0.6b-v3"
                                )
                            )
                        )
                    ),
                ])
            )
        )

        let response = try await client.audio_hyphen_transcriptions(request)
        let successfulResponse = try response.ok

        // Accessing the typed JSON body verifies that the endpoint returned a
        // documented transcription response rather than an error payload.
        switch try successfulResponse.body.json {
        case .AudioTranscriptionJsonResponse(let value):
            dump(value)
        case .AudioTranscriptionVerboseJsonResponse(let value):
            dump(value)
        }
    }

    @Test func chatCompletionsWithInputAudio() async throws {
        let apiKey = togetherAPIKey()!

        let client = Client(
            serverURL: URL(string: "https://api.together.ai/v1")!,
            transport: AsyncHTTPClientTransport(),
            middlewares: [AuthenticationMiddleware(apiKey: apiKey)]
        )

        let request = Operations.chat_hyphen_completions.Input(
            body: .json(
                Components.Schemas.ChatCompletionRequest(
                    messages: [
                        .ChatCompletionUserMessageParam(
                            .init(
                                content: .ChatCompletionUserMessageContentMultimodal([
                                    .case1(
                                        .init(
                                            _type: .text,
                                            text: "Can you transcribe this voice recording?"
                                        )
                                    ),
                                    .case5(
                                        .init(
                                            _type: .input_audio,
                                            input_audio: .init(
                                                data: Base64EncodedData(try audioFileData()),
                                                format: .wav
                                            )
                                        )
                                    ),
                                ]),
                                role: .user
                            )
                        )
                    ],
                    model: "thinkingmachines/Inkling-Small"
                )
            )
        )

        let response = try await client.chat_hyphen_completions(request)
        let successfulResponse = try response.ok

        // Accessing the typed JSON body verifies that the endpoint returned a
        // documented chat completion response rather than an error payload.
        dump(try successfulResponse.body.json)
    }

    private func togetherAPIKey() -> String? {
        let envFileURL = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent(".env")

        for name in ["TOGETHER_API_KEY", "API_KEY"] {
            guard let value = getEnvironmentVariable(name, from: envFileURL), !value.isEmpty else {
                continue
            }
            guard !value.hasPrefix("your_") else {
                continue
            }
            return value
        }
        return nil
    }

    private func audioFileData() throws -> Data {
        let audioFileURL = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("60s_speech.wav")
        return try Data(contentsOf: audioFileURL)
    }

    private func silentWAV() -> [UInt8] {
        let sampleRate: UInt32 = 16_000
        let sampleData = [UInt8](repeating: 0, count: Int(sampleRate))
        var wav: [UInt8] = []

        wav.append(contentsOf: "RIFF".utf8)
        appendLittleEndian(UInt32(36 + sampleData.count), to: &wav)
        wav.append(contentsOf: "WAVE".utf8)
        wav.append(contentsOf: "fmt ".utf8)
        appendLittleEndian(UInt32(16), to: &wav)
        appendLittleEndian(UInt16(1), to: &wav)  // PCM
        appendLittleEndian(UInt16(1), to: &wav)  // mono
        appendLittleEndian(sampleRate, to: &wav)
        appendLittleEndian(sampleRate * 2, to: &wav)  // byte rate
        appendLittleEndian(UInt16(2), to: &wav)  // block alignment
        appendLittleEndian(UInt16(16), to: &wav)  // bits per sample
        wav.append(contentsOf: "data".utf8)
        appendLittleEndian(UInt32(sampleData.count), to: &wav)
        wav.append(contentsOf: sampleData)
        return wav
    }
}

private func appendLittleEndian<T: FixedWidthInteger>(_ value: T, to bytes: inout [UInt8]) {
    var littleEndianValue = value.littleEndian
    withUnsafeBytes(of: &littleEndianValue) {
        bytes.append(contentsOf: $0)
    }
}
