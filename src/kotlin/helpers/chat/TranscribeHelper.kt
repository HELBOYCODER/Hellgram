package desu.inugram.helpers.chat

import android.text.TextUtils
import android.util.Base64
import desu.inugram.InuConfig
import org.json.JSONObject
import org.telegram.messenger.AndroidUtilities
import org.telegram.messenger.FileLoader
import org.telegram.messenger.FileLog
import org.telegram.messenger.LocaleController
import org.telegram.messenger.MessageObject
import org.telegram.messenger.MessagesStorage
import org.telegram.messenger.NotificationCenter
import org.telegram.messenger.R
import org.telegram.tgnet.TLRPC
import org.telegram.ui.Components.BulletinFactory
import org.telegram.ui.Components.TranscribeButton
import java.io.File
import java.io.IOException
import java.io.FileInputStream
import java.io.OutputStream
import java.net.HttpURLConnection
import java.net.URL
import java.util.UUID
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicLong

object TranscribeHelper {

    private val inFlight = ConcurrentHashMap<String, Boolean>()
    private val cancelled = ConcurrentHashMap.newKeySet<String>()

    // P1-14: every transcribe() call gets a unique token. activeToken[key] is the token allowed to
    // commit results; cancel() drops it and disconnects the in-flight HTTP connection. A worker
    // whose token no longer matches never touches UI state or another request's in-flight flag.
    private val requestSeq = AtomicLong(0)
    private val activeToken = ConcurrentHashMap<String, Long>()
    private val activeConnection = ConcurrentHashMap<Long, HttpURLConnection>()

    private class CancelledException : Exception("Transcription cancelled")

    // entiny: dedicated thread pool avoids stalling Utilities.globalQueue during long uploads;
    // sized 4 so several voice notes pressed in a row (A-button spam) transcribe concurrently
    private val worker: ExecutorService = Executors.newFixedThreadPool(4) { r ->
        Thread(r, "inu-transcribe").apply { isDaemon = true }
    }

    private const val MAX_TRANSCRIPTION_BYTES = 32L * 1024L * 1024L

    // entiny: cap inline audio before Base64 4/3 expansion exceeds 20MB provider limits
    private const val MAX_INLINE_AUDIO_BYTES = 14L * 1024L * 1024L

    private const val MAX_ATTEMPTS = 3

    private const val MAX_RETRY_DELAY_MS = 15_000L

    private class TransientHttpException(message: String, val retryAfterMs: Long = 0L) : IOException(message)

    @JvmStatic
    fun isTranscribing(messageObject: MessageObject?): Boolean {
        if (messageObject == null) return false
        val key = reqKey(messageObject)
        return inFlight[key] == true
    }

    @JvmStatic
    fun cancel(messageObject: MessageObject?) {
        if (messageObject == null) return
        val key = reqKey(messageObject)
        cancelled.add(key)
        val token = activeToken.remove(key)
        // P1-14: abort the live HTTP upload/read instead of letting a 32MB upload run to timeout
        if (token != null) {
            activeConnection.remove(token)?.let { conn ->
                try { conn.disconnect() } catch (_: Throwable) {}
            }
        }
        if (inFlight.remove(key) != null) {
            notifyStateChange(messageObject.currentAccount, messageObject)
        }
    }

    @JvmStatic
    fun shouldUseCustomTranscribe(account: Int): Boolean = InuConfig.AI_TRANSCRIBE_ENABLED.value

    private fun isProviderConfigured(): Boolean = when (InuConfig.AI_TRANSCRIBE_PROVIDER.value) {
        InuConfig.TRANSCRIBE_PROVIDER_SOKHAN -> InuConfig.AI_TRANSCRIBE_SOKHAN_KEY.value.isNotBlank()
        InuConfig.TRANSCRIBE_PROVIDER_CF ->
            InuConfig.AI_TRANSCRIBE_CF_ACCOUNT_ID.value.isNotBlank() && InuConfig.AI_TRANSCRIBE_CF_API_TOKEN.value.isNotBlank()
        InuConfig.TRANSCRIBE_PROVIDER_CUSTOM ->
            InuConfig.AI_TRANSCRIBE_CUSTOM_URL.value.isNotBlank()
        InuConfig.TRANSCRIBE_PROVIDER_GEMINI -> InuConfig.AI_PROVIDER_GEMINI_KEY.value.isNotBlank()
        InuConfig.TRANSCRIBE_PROVIDER_OPENAI -> InuConfig.AI_PROVIDER_OPENAI_KEY.value.isNotBlank()
        InuConfig.TRANSCRIBE_PROVIDER_GROQ -> InuConfig.AI_PROVIDER_GROQ_KEY.value.isNotBlank()
        else -> true
    }

    @JvmStatic
    fun canShowTranscribeButton(account: Int, messageObject: MessageObject?): Boolean {
        if (messageObject == null) return false
        if (InuConfig.AI_TRANSCRIBE_ENABLED.value) return true
        return false
    }

    private fun reqKey(messageObject: MessageObject): String {
        return "${messageObject.currentAccount}_${messageObject.dialogId}_${messageObject.id}"
    }

    @JvmStatic
    fun transcribe(account: Int, messageObject: MessageObject?, delegate: Any? = null) {
        if (messageObject?.messageOwner == null) return

        val key = reqKey(messageObject)
        if (inFlight[key] == true) return
        cancelled.remove(key)
        val token = requestSeq.incrementAndGet()
        activeToken[key] = token

        if (!isProviderConfigured()) {
            activeToken.remove(key, token)
            BulletinFactory.global().createSimpleBulletin(
                R.raw.info,
                LocaleController.getString(R.string.InuAiTranscribeNoKey)
            ).show()
            return
        }

        inFlight[key] = true
        notifyStateChange(account, messageObject)

        val owner = messageObject.messageOwner
        // entiny: voice notes land in the CACHE path first and only move to the final attach path
        // after the download finishes. Checking just getPathToMessage() made every fresh voice note
        // fail with "Could not download the voice message" while the file was actually there.
        val audioFile = resolveLocalAudio(account, messageObject)

        if (audioFile != null) {
            processAudioFile(account, messageObject, audioFile, key, token)
        } else {
            val doc = messageObject.document
            if (doc != null) {
                FileLoader.getInstance(account).loadFile(doc, messageObject, 1, 0)
                pollFileDownload(account, messageObject, doc, token)
            } else {
                inFlight.remove(key)
                activeToken.remove(key, token)
                notifyStateChange(account, messageObject)
                showError(LocaleController.getString(R.string.InuAiTranscribeErrorNoAudio))
            }
        }
    }

    private fun pollFileDownload(account: Int, messageObject: MessageObject, doc: TLRPC.Document, token: Long, attempts: Int = 0) {
        val key = reqKey(messageObject)
        if (isCancelled(key, token)) return
        if (attempts > 60) {
            inFlight.remove(key)
            activeToken.remove(key, token)
            notifyStateChange(account, messageObject)
            showError(LocaleController.getString(R.string.InuAiTranscribeErrorDownload))
            return
        }

        AndroidUtilities.runOnUIThread({
            if (isCancelled(key, token)) return@runOnUIThread
            val file = resolveLocalAudio(account, messageObject)
            if (file != null) {
                processAudioFile(account, messageObject, file, key, token)
            } else {
                pollFileDownload(account, messageObject, doc, token, attempts + 1)
            }
        }, 500)
    }

    /**
     * entiny: find the voice/round-video file wherever Telegram actually put it.
     * Order matters: the message path covers finished downloads, the cache attach path covers
     * in-flight downloads (which is where a freshly pressed voice note lives), and the final
     * attach path covers files whose "final" flag is already set.
     */
    private fun resolveLocalAudio(account: Int, messageObject: MessageObject): File? {
        val loader = FileLoader.getInstance(account)
        val owner = messageObject.messageOwner
        val candidates = ArrayList<File?>(3)
        try {
            candidates.add(loader.getPathToMessage(owner))
        } catch (_: Throwable) {
        }
        val doc = messageObject.document
        if (doc != null) {
            try {
                candidates.add(loader.getPathToAttach(doc, false)) // cache path (in-flight download)
            } catch (_: Throwable) {
            }
            try {
                candidates.add(loader.getPathToAttach(doc, true)) // final path
            } catch (_: Throwable) {
            }
        }
        return candidates.firstOrNull { it != null && it.exists() && it.length() > 0 }
    }

    private fun processAudioFile(account: Int, messageObject: MessageObject, file: File, key: String, token: Long) {
        worker.execute {
            try {
                if (isCancelled(key, token)) return@execute
                if (file.length() > MAX_TRANSCRIPTION_BYTES) {
                    throw IOException(LocaleController.getString(R.string.InuAiTranscribeErrorTooLarge))
                }
                val isRound = messageObject.isRoundVideo
                val mime = if (isRound) "video/mp4" else "audio/ogg"
                val fileName = if (isRound) "video.mp4" else "voice.ogg"

                val provider = InuConfig.AI_TRANSCRIBE_PROVIDER.value
                val customPrompt = InuConfig.AI_TRANSCRIBE_PROMPT.value.trim()

                val transcribedText = withRetry(key, token) {
                    val primary = tryProviderOrNull(provider, file, fileName, mime, customPrompt, key, token)
                    if (!primary.first.isNullOrBlank()) primary.first
                    else tryFallbackChain(provider, file, fileName, mime, customPrompt, key, token, primary.second)
                }

                AndroidUtilities.runOnUIThread {
                    if (isCancelled(key, token)) return@runOnUIThread
                    inFlight.remove(key)
                    activeToken.remove(key, token)
                    if (!TextUtils.isEmpty(transcribedText)) {
                        val owner = messageObject.messageOwner
                        owner.voiceTranscription = transcribedText
                        owner.voiceTranscriptionFinal = true
                        owner.voiceTranscriptionOpen = true
                        TranscribeButton.openVideoTranscription(messageObject)
                        MessagesStorage.getInstance(account).updateMessageVoiceTranscription(
                            messageObject.dialogId,
                            messageObject.id,
                            transcribedText,
                            owner
                        )
                        NotificationCenter.getInstance(account).postNotificationName(
                            NotificationCenter.voiceTranscriptionUpdate,
                            messageObject,
                            null,
                            transcribedText,
                            true,
                            true
                        )
                    } else {
                        notifyStateChange(account, messageObject)
                        showError(LocaleController.getString(R.string.InuAiTranscribeErrorEmpty))
                    }
                }
            } catch (e: CancelledException) {
                return@execute
            } catch (e: Exception) {
                if (isCancelled(key, token)) return@execute
                FileLog.e("TranscribeHelper error", e)
                desu.inugram.helpers.diagnostics.ErrorLog.record(
                    "transcribe",
                    "provider=${InuConfig.AI_TRANSCRIBE_PROVIDER.value} file=${file.name} size=${file.length()}",
                    e
                )
                AndroidUtilities.runOnUIThread {
                    if (isCancelled(key, token)) return@runOnUIThread
                    inFlight.remove(key)
                    activeToken.remove(key, token)
                    notifyStateChange(account, messageObject)
                    showError(e.message?.takeIf { it.isNotBlank() } ?: e.javaClass.simpleName)
                }
            } finally {
                // close any connection this request left open and only clear state that is still ours
                activeConnection.remove(token)?.let { conn ->
                    try { conn.disconnect() } catch (_: Throwable) {}
                }
                if (activeToken.remove(key, token) || activeToken[key] == null) {
                    cancelled.remove(key)
                }
            }
        }
    }

    private fun registerConnection(token: Long, conn: HttpURLConnection) {
        activeConnection.put(token, conn)?.let { old ->
            try { old.disconnect() } catch (_: Throwable) {}
        }
    }

    private fun unregisterConnection(token: Long, conn: HttpURLConnection) {
        activeConnection.remove(token, conn)
    }

    // entiny: try a single provider. P1-13: TransientHttpException is rethrown so withRetry() actually
    // retries 429/5xx instead of it being swallowed here; other failures are returned for the final
    // error message.
    private fun tryProviderOrNull(
        provider: Int, file: File, fileName: String, mime: String, prompt: String, key: String, token: Long
    ): Pair<String?, Exception?> {
        if (isCancelled(key, token)) throw CancelledException()
        return try {
            val result = when (provider) {
                InuConfig.TRANSCRIBE_PROVIDER_SOKHAN -> desu.inugram.helpers.stt.SokhanSttEngine.transcribe(file) { conn ->
                    if (conn != null) registerConnection(token, conn)
                }
                InuConfig.TRANSCRIBE_PROVIDER_GROQ -> transcribeGroq(file, fileName, mime, prompt, token)
                InuConfig.TRANSCRIBE_PROVIDER_GEMINI -> transcribeGemini(file, mime, prompt, token)
                InuConfig.TRANSCRIBE_PROVIDER_OPENAI -> transcribeOpenAI(file, fileName, mime, prompt, token)
                InuConfig.TRANSCRIBE_PROVIDER_CF -> transcribeCloudflare(file, prompt, token)
                InuConfig.TRANSCRIBE_PROVIDER_CUSTOM -> transcribeCustom(file, fileName, mime, prompt, token)
                else -> return null to null
            }
            result?.takeIf { it.isNotBlank() } to null
        } catch (e: TransientHttpException) {
            throw e
        } catch (e: Exception) {
            FileLog.e("TranscribeHelper fallback: provider $provider failed", e)
            null to e
        }
    }

    // entiny: when primary provider fails, try remaining providers in priority order
    private fun tryFallbackChain(
        primary: Int, file: File, fileName: String, mime: String, prompt: String, key: String, token: Long, primaryError: Exception?
    ): String {
        val fallbackOrder = listOf(
            InuConfig.TRANSCRIBE_PROVIDER_GROQ,
            InuConfig.TRANSCRIBE_PROVIDER_GEMINI,
            InuConfig.TRANSCRIBE_PROVIDER_OPENAI,
            InuConfig.TRANSCRIBE_PROVIDER_CF,
            InuConfig.TRANSCRIBE_PROVIDER_CUSTOM,
            InuConfig.TRANSCRIBE_PROVIDER_SOKHAN
        )
        var lastError: Exception? = primaryError
        for (fb in fallbackOrder) {
            if (fb == primary) continue
            if (!isProviderConfiguredFor(fb)) continue
            if (isCancelled(key, token)) throw CancelledException()
            val result = tryProviderOrNull(fb, file, fileName, mime, prompt, key, token)
            val text = result.first
            if (!text.isNullOrBlank()) return text
            if (result.second != null) lastError = result.second
        }
        // P1-13: report the real failure instead of always claiming no provider is configured
        val cause = lastError
        if (cause != null) {
            throw IOException("Transcription failed: ${cause.message ?: cause.javaClass.simpleName}", cause)
        }
        throw IOException("No transcription provider is configured. Add an API key in Settings → AI → AI Providers.")
    }

    private fun isProviderConfiguredFor(provider: Int): Boolean = when (provider) {
        InuConfig.TRANSCRIBE_PROVIDER_SOKHAN -> InuConfig.AI_TRANSCRIBE_SOKHAN_KEY.value.isNotBlank()
        InuConfig.TRANSCRIBE_PROVIDER_GROQ -> InuConfig.AI_PROVIDER_GROQ_KEY.value.isNotBlank()
        InuConfig.TRANSCRIBE_PROVIDER_GEMINI -> InuConfig.AI_PROVIDER_GEMINI_KEY.value.isNotBlank()
        InuConfig.TRANSCRIBE_PROVIDER_OPENAI -> InuConfig.AI_PROVIDER_OPENAI_KEY.value.isNotBlank()
        InuConfig.TRANSCRIBE_PROVIDER_CF ->
            InuConfig.AI_TRANSCRIBE_CF_ACCOUNT_ID.value.isNotBlank() && InuConfig.AI_TRANSCRIBE_CF_API_TOKEN.value.isNotBlank()
        InuConfig.TRANSCRIBE_PROVIDER_CUSTOM -> InuConfig.AI_TRANSCRIBE_CUSTOM_URL.value.isNotBlank()
        else -> false
    }

    private fun <T> withRetry(key: String, token: Long, block: () -> T): T {
        var attempt = 0
        while (true) {
            if (isCancelled(key, token)) throw CancelledException()
            try {
                return block()
            } catch (e: TransientHttpException) {
                attempt++
                if (attempt >= MAX_ATTEMPTS || e.retryAfterMs > MAX_RETRY_DELAY_MS) throw e
                try {
                    Thread.sleep(maxOf(1500L * attempt, e.retryAfterMs))
                } catch (ie: InterruptedException) {
                    Thread.currentThread().interrupt()
                    throw e
                }
            }
        }
    }

    private fun languageHint(): String = InuConfig.AI_TRANSCRIBE_LANGUAGE.value.trim()

    private fun isCancelled(key: String, token: Long): Boolean =
        activeToken[key] != token || cancelled.contains(key)

    private fun notifyStateChange(account: Int, messageObject: MessageObject) {
        AndroidUtilities.runOnUIThread {
            NotificationCenter.getInstance(account).postNotificationName(
                NotificationCenter.voiceTranscriptionUpdate,
                messageObject
            )
            NotificationCenter.getInstance(account).postNotificationName(
                NotificationCenter.updateTranscriptionLock
            )
        }
    }

    // entiny: a thin bulletin hides the actual cause. Record the full failure in the shared
    // Hellgram error journal and open a copyable report dialog, so "transcription failed" can
    // always be handed back with its real cause (provider, HTTP code, response body).
    private fun showError(msg: String) {
        desu.inugram.helpers.diagnostics.ErrorLog.record("transcribe", msg)
        AndroidUtilities.runOnUIThread {
            try {
                val activity = AndroidUtilities.findActivity(org.telegram.ui.LaunchActivity.instance)
                    ?: throw IllegalStateException("no activity")
                val body = "Hellgram transcription error\n\n" +
                    desu.inugram.helpers.diagnostics.ErrorLog.text()
                val tv = android.widget.TextView(activity).apply {
                    text = body
                    setTextIsSelectable(true)
                    textSize = 11f
                    setPadding(48, 32, 48, 16)
                }
                val scroll = android.widget.ScrollView(activity).apply { addView(tv) }
                org.telegram.ui.ActionBar.AlertDialog.Builder(activity)
                    .setTitle(
                        LocaleController.formatString(R.string.InuAiTranscribeFailed, "transcription")
                            .substringBefore(":").trim()
                    )
                    .setView(scroll)
                    .setPositiveButton(LocaleController.getString(R.string.InuCopyLogs)) { _, _ ->
                        org.telegram.messenger.AndroidUtilities.addToClipboard(body)
                    }
                    .setNegativeButton(LocaleController.getString(R.string.Cancel), null)
                    .show()
            } catch (_: Throwable) {
                BulletinFactory.global().createSimpleBulletin(
                    R.raw.error,
                    LocaleController.formatString(R.string.InuAiTranscribeFailed, msg)
                ).show()
            }
        }
    }

    private fun transcribeGroq(file: File, fileName: String, mime: String, prompt: String, token: Long): String {
        val apiKey = InuConfig.AI_PROVIDER_GROQ_KEY.value.trim()
        val url = "https://api.groq.com/openai/v1/audio/transcriptions"
        val parts = mutableMapOf(
            "model" to InuConfig.AI_TRANSCRIBE_GROQ_MODEL.value.trim().ifBlank { "whisper-large-v3-turbo" },
            "response_format" to "json",
            "temperature" to "0"
        )
        if (prompt.isNotBlank()) parts["prompt"] = prompt
        languageHint().takeIf { it.isNotBlank() }?.let { parts["language"] = it }

        val headers = mapOf("Authorization" to "Bearer $apiKey")
        val resp = postMultipart(url, headers, parts, "file", fileName, mime, file, token)
        val json = JSONObject(resp)
        if (json.has("error")) {
            throw IOException(json.getJSONObject("error").optString("message", "Groq error"))
        }
        return json.optString("text", "").trim()
    }

    private fun transcribeOpenAI(file: File, fileName: String, mime: String, prompt: String, token: Long): String {
        val apiKey = InuConfig.AI_PROVIDER_OPENAI_KEY.value.trim()
        val url = "https://api.openai.com/v1/audio/transcriptions"
        val parts = mutableMapOf(
            "model" to InuConfig.AI_TRANSCRIBE_OPENAI_MODEL.value.trim().ifBlank { "whisper-1" },
            "response_format" to "json",
            "temperature" to "0"
        )
        if (prompt.isNotBlank()) parts["prompt"] = prompt
        languageHint().takeIf { it.isNotBlank() }?.let { parts["language"] = it }

        val headers = mapOf("Authorization" to "Bearer $apiKey")
        val resp = postMultipart(url, headers, parts, "file", fileName, mime, file, token)
        val json = JSONObject(resp)
        if (json.has("error")) {
            throw IOException(json.getJSONObject("error").optString("message", "OpenAI error"))
        }
        return json.optString("text", "").trim()
    }

    private fun transcribeCustom(file: File, fileName: String, mime: String, prompt: String, token: Long): String {
        var rawUrl = InuConfig.AI_TRANSCRIBE_CUSTOM_URL.value.trim()
        if (rawUrl.isEmpty()) throw IOException("Custom endpoint URL is empty")
        if (!rawUrl.endsWith("/audio/transcriptions")) {
            rawUrl = rawUrl.trimEnd('/') + "/audio/transcriptions"
        }
        val apiKey = InuConfig.AI_TRANSCRIBE_CUSTOM_KEY.value.trim()
        val model = InuConfig.AI_TRANSCRIBE_CUSTOM_MODEL.value.trim().ifBlank { "whisper-1" }
        val parts = mutableMapOf(
            "model" to model,
            "response_format" to "json",
            "temperature" to "0"
        )
        if (prompt.isNotBlank()) parts["prompt"] = prompt
        languageHint().takeIf { it.isNotBlank() }?.let { parts["language"] = it }

        val headers = mutableMapOf<String, String>()
        if (apiKey.isNotBlank()) headers["Authorization"] = "Bearer $apiKey"

        val resp = postMultipart(rawUrl, headers, parts, "file", fileName, mime, file, token)
        val json = JSONObject(resp)
        if (json.has("error")) {
            throw IOException(json.getJSONObject("error").optString("message", "Custom API error"))
        }
        return json.optString("text", "").trim()
    }

    private fun transcribeGemini(file: File, mime: String, prompt: String, token: Long): String {
        if (file.length() > MAX_INLINE_AUDIO_BYTES) {
            throw IOException(LocaleController.formatString(R.string.InuAiTranscribeErrorTooLargeInline, "Gemini"))
        }
        val apiKey = InuConfig.AI_PROVIDER_GEMINI_KEY.value.trim()
        val model = InuConfig.AI_TRANSCRIBE_GEMINI_MODEL.value.trim().ifBlank { "gemini-3.5-flash" }
        val url = "https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$apiKey"

        val instruction = buildString {
            append(
                if (prompt.isNotBlank()) prompt
                else "Transcribe the audio verbatim in its original language. Output ONLY the transcription text without speaker labels, introductions, or commentary."
            )
            languageHint().takeIf { it.isNotBlank() }?.let {
                append(" The audio is spoken in \"")
                append(it)
                append("\"; transcribe it in that language.")
            }
        }

        val conn = (URL(url).openConnection() as HttpURLConnection).apply {
            requestMethod = "POST"
            connectTimeout = 30_000
            readTimeout = 120_000
            doOutput = true
            // entiny: chunked streaming prevents buffering entire Base64 audio in memory
            setChunkedStreamingMode(0)
            setRequestProperty("Content-Type", "application/json")
        }
        registerConnection(token, conn)

        val head = "{\"contents\":[{\"parts\":[" +
            JSONObject().put("text", instruction).toString() +
            ",{\"inlineData\":{\"mimeType\":" + JSONObject.quote(mime) + ",\"data\":\""
        val tail = "\"}}]}],\"generationConfig\":{\"temperature\":0}}"

        conn.outputStream.buffered().use { out ->
            out.write(head.toByteArray())
            streamBase64(file, out)
            out.write(tail.toByteArray())
        }

        val code = conn.responseCode
        val resp = (if (code in 200..299) conn.inputStream else conn.errorStream)
            ?.bufferedReader()?.use { it.readText() } ?: ""
        unregisterConnection(token, conn)
        conn.disconnect()

        if (code !in 200..299) throw geminiError(code, resp)

        val parts = JSONObject(resp)
            .optJSONArray("candidates")?.optJSONObject(0)
            ?.optJSONObject("content")?.optJSONArray("parts")
            ?: return ""
        // entiny: concatenate all candidate parts to avoid truncating long Gemini transcripts
        return buildString {
            for (i in 0 until parts.length()) {
                append(parts.optJSONObject(i)?.optString("text").orEmpty())
            }
        }.trim()
    }

    private fun geminiError(code: Int, resp: String): IOException {
        val error = runCatching { JSONObject(resp).getJSONObject("error") }.getOrNull()
        val detail = error?.optString("message").orEmpty().ifBlank { resp }.take(300)

        if (code != 429) {
            val message = "Gemini API error ($code): $detail"
            return if (code >= 500) TransientHttpException(message) else IOException(message)
        }

        var retryMs = 0L
        var quotaId = ""
        var quotaValue = ""
        val details = error?.optJSONArray("details")
        if (details != null) {
            for (i in 0 until details.length()) {
                val d = details.optJSONObject(i) ?: continue
                val type = d.optString("@type")
                when {
                    type.endsWith("RetryInfo") -> retryMs = parseProtoDuration(d.optString("retryDelay"))
                    type.endsWith("QuotaFailure") -> {
                        val violation = d.optJSONArray("violations")?.optJSONObject(0)
                        quotaId = violation?.optString("quotaId").orEmpty()
                        quotaValue = violation?.optString("quotaValue").orEmpty()
                    }
                }
            }
        }

        if (quotaValue == "0") {
            return IOException(LocaleController.getString(R.string.InuAiTranscribeErrorNoFreeQuota))
        }
        if (quotaId.contains("PerDay", ignoreCase = true)) {
            return IOException(LocaleController.getString(R.string.InuAiTranscribeErrorDailyQuota))
        }
        return TransientHttpException(
            LocaleController.getString(R.string.InuAiTranscribeErrorRateLimited),
            retryMs
        )
    }

    private fun parseProtoDuration(value: String): Long {
        val seconds = value.trim().removeSuffix("s").toDoubleOrNull() ?: return 0L
        return (seconds * 1000).toLong().coerceAtLeast(0L)
    }

    private fun retryAfterMs(conn: HttpURLConnection): Long {
        val header = conn.getHeaderField("Retry-After")?.trim().orEmpty()
        val seconds = header.toLongOrNull() ?: return 0L
        return (seconds * 1000).coerceAtLeast(0L)
    }

    // entiny: stream Base64 in 3-byte-aligned chunks to avoid mid-stream padding corruption
    private fun streamBase64(file: File, out: OutputStream) {
        val buf = ByteArray(3 * 16 * 1024)
        FileInputStream(file).use { input ->
            while (true) {
                var read = 0
                while (read < buf.size) {
                    val n = input.read(buf, read, buf.size - read)
                    if (n < 0) break
                    read += n
                }
                if (read <= 0) break
                out.write(Base64.encode(if (read == buf.size) buf else buf.copyOf(read), Base64.NO_WRAP))
                if (read < buf.size) break
            }
        }
    }

    // entiny: only standard whisper models accept raw binary; others require Base64 JSON payload
    private val CF_BINARY_MODELS = setOf("@cf/openai/whisper", "@cf/openai/whisper-tiny-en")

    private fun transcribeCloudflare(file: File, prompt: String, token: Long): String {
        val accountId = InuConfig.AI_TRANSCRIBE_CF_ACCOUNT_ID.value.trim()
        val apiToken = InuConfig.AI_TRANSCRIBE_CF_API_TOKEN.value.trim()
        if (accountId.isEmpty() || apiToken.isEmpty()) {
            throw IOException("Cloudflare Account ID or API Token missing")
        }
        val model = InuConfig.AI_TRANSCRIBE_CF_MODEL.value.trim().ifBlank { "@cf/openai/whisper" }
        val binary = CF_BINARY_MODELS.contains(model.lowercase())
        if (!binary && file.length() > MAX_INLINE_AUDIO_BYTES) {
            throw IOException(LocaleController.formatString(R.string.InuAiTranscribeErrorTooLargeInline, "Cloudflare"))
        }
        val url = "https://api.cloudflare.com/client/v4/accounts/$accountId/ai/run/$model"

        val conn = (URL(url).openConnection() as HttpURLConnection).apply {
            requestMethod = "POST"
            connectTimeout = 30_000
            readTimeout = 120_000
            doOutput = true
            setChunkedStreamingMode(0)
            setRequestProperty("Authorization", "Bearer $apiToken")
            setRequestProperty("Content-Type", if (binary) "application/octet-stream" else "application/json")
        }
        registerConnection(token, conn)
        if (binary) {
            FileInputStream(file).use { input ->
                conn.outputStream.use { output -> input.copyTo(output) }
            }
        } else {
            val head = StringBuilder("{\"task\":\"transcribe\"")
            languageHint().takeIf { it.isNotBlank() }?.let { head.append(",\"language\":").append(JSONObject.quote(it)) }
            prompt.takeIf { it.isNotBlank() }?.let { head.append(",\"prompt\":").append(JSONObject.quote(it)) }
            head.append(",\"audio\":\"")
            conn.outputStream.buffered().use { out ->
                out.write(head.toString().toByteArray())
                streamBase64(file, out)
                out.write("\"}".toByteArray())
            }
        }
        val code = conn.responseCode
        val retryAfter = retryAfterMs(conn)
        val resp = (if (code in 200..299) conn.inputStream else conn.errorStream)
            ?.bufferedReader()?.use { it.readText() } ?: ""
        unregisterConnection(token, conn)
        conn.disconnect()

        if (code !in 200..299) {
            val message = "Cloudflare error ($code): ${resp.take(300)}"
            throw if (code == 429 || code >= 500) TransientHttpException(message, retryAfter) else IOException(message)
        }

        val json = JSONObject(resp)
        if (json.optBoolean("success", false)) {
            val result = json.optJSONObject("result")
            return result?.optString("text", "")?.trim() ?: ""
        }
        val errors = json.optJSONArray("errors")
        val errMsg = if (errors != null && errors.length() > 0) errors.getJSONObject(0).optString("message", "CF error") else "CF error"
        throw IOException(errMsg)
    }

    private fun postMultipart(
        urlStr: String,
        headers: Map<String, String>,
        parts: Map<String, String>,
        fileField: String,
        fileName: String,
        fileMime: String,
        file: File,
        token: Long
    ): String {
        val boundary = "Boundary-" + UUID.randomUUID().toString()
        val lineEnd = "\r\n"
        val twoHyphens = "--"

        val conn = (URL(urlStr).openConnection() as HttpURLConnection).apply {
            requestMethod = "POST"
            connectTimeout = 30_000
            readTimeout = 120_000
            doOutput = true
            // entiny: chunked streaming avoids OOM from buffering multipart audio in memory
            setChunkedStreamingMode(0)
            setRequestProperty("Content-Type", "multipart/form-data; boundary=$boundary")
            for ((k, v) in headers) setRequestProperty(k, v)
        }
        registerConnection(token, conn)

        conn.outputStream.buffered().use { out ->
            for ((k, v) in parts) {
                out.write(("$twoHyphens$boundary$lineEnd").toByteArray())
                out.write(("Content-Disposition: form-data; name=\"$k\"$lineEnd$lineEnd").toByteArray())
                out.write(("$v$lineEnd").toByteArray())
            }
            out.write(("$twoHyphens$boundary$lineEnd").toByteArray())
            out.write(("Content-Disposition: form-data; name=\"$fileField\"; filename=\"$fileName\"$lineEnd").toByteArray())
            out.write(("Content-Type: $fileMime$lineEnd$lineEnd").toByteArray())
            FileInputStream(file).use { input -> input.copyTo(out) }
            out.write(lineEnd.toByteArray())
            out.write(("$twoHyphens$boundary$twoHyphens$lineEnd").toByteArray())
        }

        val code = conn.responseCode
        val retryAfter = retryAfterMs(conn)
        val resp = (if (code in 200..299) conn.inputStream else conn.errorStream)
            ?.bufferedReader()?.use { it.readText() } ?: ""
        unregisterConnection(token, conn)
        conn.disconnect()

        if (code !in 200..299) {
            val err = try {
                val j = JSONObject(resp)
                if (j.has("error")) j.getJSONObject("error").optString("message", resp) else resp
            } catch (_: Exception) {
                resp
            }
            val message = "HTTP $code: ${err.take(300)}"
            throw if (code == 429 || code >= 500) TransientHttpException(message, retryAfter) else IOException(message)
        }
        return resp
    }
}
