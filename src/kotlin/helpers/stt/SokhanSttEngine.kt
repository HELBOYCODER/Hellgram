package desu.inugram.helpers.stt

import desu.inugram.InuConfig
import org.json.JSONObject
import org.telegram.messenger.LocaleController
import java.io.File
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL
import java.net.URLEncoder

/**
 * Speech-to-Text engine powered by Google's online speech API (Sokhan request format).
 *
 * SECURITY (P0-02): this object used to ship a hardcoded Google Speech API key, which is now
 * public in the repo history. That key must be revoked/rotated in Google Cloud Console and is
 * no longer used here. The key is read from the user-configured `InuConfig.AI_TRANSCRIBE_SOKHAN_KEY`
 * (Settings → AI → AI Providers → Sokhan); when it is empty transcription fails with a clear
 * message instead of silently using a shared key.
 */
object SokhanSttEngine {
    private const val BASE_URL = "https://www.google.com/speech-api/v2/recognize"

    class MissingApiKeyException :
        IOException("Sokhan STT is not configured. Add your Google Speech API key in Settings → AI → AI Providers → Sokhan.")

    private fun speechKey(): String {
        val key = InuConfig.AI_TRANSCRIBE_SOKHAN_KEY.value.trim()
        if (key.isEmpty()) throw MissingApiKeyException()
        return key
    }

    @JvmStatic
    @JvmOverloads
    fun transcribe(file: File, onConnection: ((HttpURLConnection?) -> Unit)? = null): String {
        val key = speechKey()
        val pcm = AudioDecoder.decodeToPcm16(file)
            ?: throw IOException("Failed to decode audio file")
        if (pcm.isEmpty()) return ""

        val flacBytes = FlacEncoder.encodePcm16(pcm)
        val lang = resolveLanguage()

        val urlString = "$BASE_URL?output=json&lang=${URLEncoder.encode(lang, "UTF-8")}&key=${URLEncoder.encode(key, "UTF-8")}"
        val connection = (URL(urlString).openConnection() as HttpURLConnection).apply {
            requestMethod = "POST"
            doOutput = true
            connectTimeout = 15000
            readTimeout = 40000
            setRequestProperty("Content-Type", "audio/x-flac; rate=16000")
            setRequestProperty("User-Agent", "Mozilla/5.0 (Linux; Android 14) Chrome/124.0.0.0")
        }
        onConnection?.invoke(connection)
        try {
            connection.outputStream.use { it.write(flacBytes) }
            val code = connection.responseCode
            if (code !in 200..299) {
                val err = connection.errorStream?.bufferedReader()?.use { it.readText() } ?: ""
                // entiny: surface the real cause (HTTP code + body) so the copyable error report
                // shows exactly why Google rejected the request.
                desu.inugram.helpers.diagnostics.ErrorLog.record(
                    "sokhan-stt",
                    "provider=Sokhan lang=$lang audio=${flacBytes.size}B HTTP $code body=${err.take(400)}"
                )
                throw IOException("Google Speech error HTTP $code: ${err.take(300)}")
            }

            val response = connection.inputStream.bufferedReader().use { it.readText() }
            var result = parseGoogleResponse(response)

            if (result.isNotEmpty() && (lang.startsWith("fa") || isPersian(result))) {
                result = PersianHalfspace.apply(result)
            }
            if (result.isEmpty()) {
                // entiny: HTTP 200 with empty result is the most common silent failure (unsupported
                // audio, too short, wrong codec rate). Record context for the error report.
                desu.inugram.helpers.diagnostics.ErrorLog.record(
                    "sokhan-stt",
                    "provider=Sokhan lang=$lang audio=${flacBytes.size}B HTTP 200 but empty result"
                )
            }
            return result
        } finally {
            onConnection?.invoke(null)
            try {
                connection.disconnect()
            } catch (_: Throwable) {
            }
        }
    }

    private fun resolveLanguage(): String {
        val custom = InuConfig.AI_TRANSCRIBE_LANGUAGE.value.trim()
        if (custom.isNotEmpty()) return custom

        val cur = try {
            LocaleController.getInstance().currentLocale?.toLanguageTag() ?: "fa-IR"
        } catch (_: Throwable) {
            "fa-IR"
        }
        return when {
            cur.startsWith("fa", ignoreCase = true) -> "fa-IR"
            cur.startsWith("en", ignoreCase = true) -> "en-US"
            cur.startsWith("ru", ignoreCase = true) -> "ru-RU"
            cur.startsWith("ar", ignoreCase = true) -> "ar-SA"
            cur.startsWith("tr", ignoreCase = true) -> "tr-TR"
            cur.startsWith("uk", ignoreCase = true) -> "uk-UA"
            else -> cur
        }
    }

    private fun parseGoogleResponse(response: String): String {
        val sb = StringBuilder()
        for (line in response.lines()) {
            val trimmed = line.trim()
            if (trimmed.isEmpty()) continue
            try {
                val json = JSONObject(trimmed)
                val resultArr = json.optJSONArray("result") ?: continue
                for (i in 0 until resultArr.length()) {
                    val resObj = resultArr.optJSONObject(i) ?: continue
                    val altArr = resObj.optJSONArray("alternative") ?: continue
                    val alt = altArr.optJSONObject(0) ?: continue
                    val transcript = alt.optString("transcript", "").trim()
                    if (transcript.isNotEmpty()) {
                        if (sb.isNotEmpty()) sb.append(" ")
                        sb.append(transcript)
                    }
                }
            } catch (_: Exception) {}
        }
        return sb.toString().trim()
    }

    private fun isPersian(text: String): Boolean =
        text.any { it in '\u0600'..'\u06FF' }
}
