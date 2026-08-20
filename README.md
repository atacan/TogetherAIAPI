# TogetherAIAPI

Swift client generated from Together AI's OpenAPI document with the
[Swift OpenAPI bootstrapper](https://github.com/atacan/swift-package-generator-based-on-openapi).

## Live transcription test

The test for `POST /audio/transcriptions` uses the generated multipart request
and bearer-authentication middleware. Configure credentials when ready:

```sh
cp .env.example .env
# Edit .env and set TOGETHER_API_KEY
swift test --filter audioTranscriptions
```

The test is intentionally skipped when no non-placeholder API key is present.

## Regenerate

`original_openapi.yaml` is the source document. To regenerate the sanitized
specification and Swift sources with the requested tool:

```sh
uvx --from git+https://github.com/atacan/swift-package-generator-based-on-openapi.git \
  swift-bootstrapper bootstrap . --name TogetherAIAPI
```
