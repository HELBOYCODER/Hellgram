package desu.inugram.ui.settings

import android.text.InputType
import android.text.SpannableString
import android.text.SpannableStringBuilder
import android.text.Spanned
import android.view.View
import desu.inugram.InuConfig
import desu.inugram.helpers.InuUtils
import desu.inugram.helpers.ai.AiComposeHelper
import desu.inugram.helpers.ai.AiModelsHelper
import org.telegram.messenger.AndroidUtilities
import org.telegram.messenger.LocaleController
import org.telegram.messenger.R
import org.telegram.messenger.browser.Browser
import org.telegram.ui.Components.BulletinFactory
import org.telegram.ui.Components.ColoredImageSpan
import org.telegram.ui.Components.URLSpanNoUnderline
import org.telegram.ui.Components.UItem
import org.telegram.ui.Components.UniversalAdapter

class AiProvidersSettingsActivity : SettingsPageActivity() {

    private var expandedProvider: Int = InuConfig.AI_CHAT_ACTIVE_PROVIDER.value

    override fun getTitle(): CharSequence = LocaleController.getString(R.string.InuAiProvidersTitle)

    override fun onResume() {
        super.onResume()
        listView?.adapter?.update(true)
    }

    override fun fillItems(items: ArrayList<UItem>, adapter: UniversalAdapter) {
        items.add(UItem.asHeader(LocaleController.getString(R.string.InuAiProvidersTitle)))
        ALL_PROVIDERS.forEach { addProviderRow(items, it) }
        items.add(UItem.asShadow(LocaleController.getString(R.string.InuAiProvidersUniversalDesc)))
    }

    private fun addProviderRow(items: ArrayList<UItem>, meta: ProviderMeta) {
        items.add(UItem.asButton(PROVIDER_BASE + meta.id, badgeLabel(meta), statusFor(meta)))
        if (expandedProvider != meta.id) return

        val chatOn = InuConfig.AI_CHAT_ACTIVE_PROVIDER.value == meta.id

        if (meta.id == InuConfig.AI_PROVIDER_CUSTOM) {
            keyField(items, R.string.InuAiProviderCustomNameHint, InuConfig.AI_CHAT_CUSTOM_NAME.value, InputType.TYPE_CLASS_TEXT) { InuConfig.AI_CHAT_CUSTOM_NAME.value = it }
            keyField(items, R.string.InuAiEndpointUrl, InuConfig.AI_CHAT_CUSTOM_URL.value, InputType.TYPE_TEXT_VARIATION_URI) { InuConfig.AI_CHAT_CUSTOM_URL.value = it }
        }
        keyField(items, R.string.InuAiApiKeyHint, AiComposeHelper.chatProviderKey(meta.id)) { AiComposeHelper.setProviderKey(meta.id, it) }
        keyField(items, R.string.InuAiEndpointModel, AiComposeHelper.chatProviderModel(meta.id), InputType.TYPE_CLASS_TEXT, showCounter = true) { setChatModel(meta.id, it) }
        items.add(UItem.asButton(BUTTON_FETCH_MODELS, LocaleController.getString(R.string.InuAiTranscribeFetchModels)))
        items.add(
            UItem.asCheck(ACTIVE_CHAT_BASE + meta.id, LocaleController.getString(R.string.InuAiProvidersActiveForChat)).also { it.checked = chatOn }
        )
        items.add(UItem.asShadow(footerFor(meta.id)))
    }

    private fun keyField(items: ArrayList<UItem>, titleRes: Int, value: String, type: Int = InputType.TYPE_TEXT_VARIATION_PASSWORD, showCounter: Boolean = false, onChanged: (String) -> Unit) {
        items.add(UItem.asCustom(InuUtils.generateId(), AiServiceFieldCell(context!!, LocaleController.getString(titleRes), value, type, showCounter, onChanged)))
    }

    override fun onClick(item: UItem, view: View, position: Int, x: Float, y: Float) {
        val allIds = ALL_PROVIDERS.map { it.id }
        if (item.id - PROVIDER_BASE in allIds) {
            val id = item.id - PROVIDER_BASE
            expandedProvider = if (expandedProvider == id) -1 else id
            listView.adapter.update(true)
            return
        }
        if (item.id - ACTIVE_CHAT_BASE in allIds) {
            InuConfig.AI_CHAT_ACTIVE_PROVIDER.value = item.id - ACTIVE_CHAT_BASE
            listView.adapter.update(true)
            return
        }
        when (item.id) {
            BUTTON_FETCH_MODELS -> fetchModels()
        }
    }

    private fun setChatModel(id: Int, value: String) {
        when (id) {
            InuConfig.AI_PROVIDER_GEMINI -> InuConfig.AI_CHAT_GEMINI_MODEL.value = value
            InuConfig.AI_PROVIDER_OPENAI -> InuConfig.AI_CHAT_OPENAI_MODEL.value = value
            InuConfig.AI_PROVIDER_GROQ -> InuConfig.AI_CHAT_GROQ_MODEL.value = value
            InuConfig.AI_PROVIDER_OPENROUTER -> InuConfig.AI_CHAT_OPENROUTER_MODEL.value = value
            InuConfig.AI_PROVIDER_CUSTOM -> InuConfig.AI_CHAT_CUSTOM_MODEL.value = value
        }
    }

    private fun fetchModels() {
        val id = expandedProvider
        val key = AiComposeHelper.chatProviderKey(id).trim()
        if (key.isBlank()) { showFetchError(LocaleController.getString(R.string.InuAiApiKeyHint)); return }
        val baseUrl = AiComposeHelper.chatProviderBaseUrl(id).trim()
        if (baseUrl.isBlank()) { showFetchError(LocaleController.getString(R.string.InuAiEndpointUrl)); return }
        AiModelsHelper.fetchOpenAiCompatModels(baseUrl, key, callback = { onModelsFetched(it) { model -> setChatModel(id, model) } })
    }

    private fun onModelsFetched(result: Result<List<String>>, onPick: (String) -> Unit) {
        result.onSuccess { models ->
            if (models.isEmpty()) { showFetchError(null); return@onSuccess }
            val ctx = context ?: return@onSuccess
            showDialog(
                RadioDialogBuilder(ctx, resourceProvider)
                    .setTitle(LocaleController.getString(R.string.InuAiTranscribeFetchModels))
                    .setItems(models.map { RadioDialogBuilder.Item(it) }, -1) { _, index ->
                        onPick(models[index])
                        listView.adapter.update(true)
                    }
                    .setNegativeButton(LocaleController.getString(R.string.Cancel), null)
                    .create()
            )
        }.onFailure { e -> showFetchError(e.message) }
    }

    private fun showFetchError(detail: String?) {
        val message = if (detail.isNullOrBlank()) {
            LocaleController.getString(R.string.InuAiTranscribeFetchModelsEmpty)
        } else {
            LocaleController.formatString(R.string.InuAiTranscribeFetchModelsFailed, detail)
        }
        BulletinFactory.of(this).createErrorBulletin(message).show()
    }

    private fun statusFor(meta: ProviderMeta): CharSequence {
        val chatActive = InuConfig.AI_CHAT_ACTIVE_PROVIDER.value == meta.id
        return if (chatActive) LocaleController.getString(R.string.InuAiProvidersActiveForChat) else ""
    }

    private fun displayName(meta: ProviderMeta): String {
        if (meta.id == InuConfig.AI_PROVIDER_CUSTOM) {
            val name = InuConfig.AI_CHAT_CUSTOM_NAME.value
            if (name.isNotBlank()) return name
        }
        return AiComposeHelper.providerDisplayName(meta.id)
    }

    private fun badgeLabel(meta: ProviderMeta): CharSequence {
        val span = ColoredImageSpan(R.drawable.inu_tabler_keyboard, ColoredImageSpan.ALIGN_CENTER)
        span.setSize(AndroidUtilities.dp(14f))
        val badge = SpannableString(" ")
        badge.setSpan(span, 0, 1, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
        return SpannableStringBuilder().append(badge).append(" ").append(displayName(meta))
    }

    private fun footerFor(id: Int): CharSequence = when (id) {
        InuConfig.AI_PROVIDER_GROQ -> linkFooter(R.string.InuAiProvidersGroqInfo, "https://console.groq.com/keys")
        InuConfig.AI_PROVIDER_GEMINI -> linkFooter(R.string.InuAiProvidersGeminiInfo, "https://aistudio.google.com/apikey")
        InuConfig.AI_PROVIDER_OPENAI -> linkFooter(R.string.InuAiProvidersOpenAiInfo, "https://platform.openai.com/api-keys")
        InuConfig.AI_PROVIDER_OPENROUTER -> linkFooter(R.string.InuAiProvidersOpenRouterInfo, "https://openrouter.ai/keys")
        else -> LocaleController.getString(R.string.InuAiProvidersCustomInfo)
    }

    private fun linkFooter(infoRes: Int, url: String): CharSequence {
        val builder = SpannableStringBuilder(LocaleController.getString(infoRes))
        builder.append("\n").append(url)
        builder.setSpan(object : URLSpanNoUnderline(null) {
            override fun onClick(view: View) {
                context?.let { Browser.openUrl(it, url) }
            }
        }, builder.length - url.length, builder.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
        return builder
    }

    private data class ProviderMeta(val id: Int)

    companion object {
        private const val PROVIDER_BASE = 26000
        private const val ACTIVE_CHAT_BASE = 26100
        private val BUTTON_FETCH_MODELS = InuUtils.generateId()

        private val ALL_PROVIDERS = listOf(
            ProviderMeta(InuConfig.AI_PROVIDER_GEMINI),
            ProviderMeta(InuConfig.AI_PROVIDER_OPENAI),
            ProviderMeta(InuConfig.AI_PROVIDER_GROQ),
            ProviderMeta(InuConfig.AI_PROVIDER_CUSTOM),
            ProviderMeta(InuConfig.AI_PROVIDER_OPENROUTER),
        )
    }
}
