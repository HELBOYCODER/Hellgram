package desu.inugram.helpers.maps

import desu.inugram.InuConfig
import org.telegram.messenger.IMapsProvider
import org.telegram.messenger.MessagesController

object MapsHelper {
    // entiny: probe osmdroid presence at runtime so trimming it degrades to Google Maps without crashing
    @JvmField
    val hasOsmdroid: Boolean = try {
        Class.forName("org.osmdroid.views.MapView")
        true
    } catch (e: ClassNotFoundException) {
        false
    }

    @JvmStatic
    fun newOsmdroidProvider(): IMapsProvider =
        Class.forName("desu.inugram.helpers.maps.osm.OsmdroidMapsProvider")
            .getDeclaredConstructor()
            .newInstance() as IMapsProvider

    @JvmStatic
    fun isHybridAvailable(): Boolean = InuConfig.MAP_PROVIDER.value != InuConfig.MapProviderItem.OSM_LITE

    @JvmStatic
    fun overrideMapProvider(stock: Int): Int = when (InuConfig.MAP_PREVIEW_PROVIDER.value) {
        InuConfig.MapPreviewProviderItem.DEFAULT -> stock
        InuConfig.MapPreviewProviderItem.TELEGRAM -> 2
        // entiny: 101 disambiguates manual Google override from server-pushed Google in syncMapProvider
        InuConfig.MapPreviewProviderItem.GOOGLE -> 101
        InuConfig.MapPreviewProviderItem.YANDEX -> 1
        InuConfig.MapPreviewProviderItem.DISABLED -> -1
        else -> stock
    }

    @JvmStatic
    fun syncMapProvider(messagesController: MessagesController) {
        val requested = overrideMapProvider(messagesController.mainSettings.getInt("mapProvider", 0))
        if (requested == 101) {
            // security: the Google Maps key is no longer hardcoded in source (the old key is in
            // public git history and must be rotated in Google Cloud Console). Use the user's own
            // key from Settings → Behavior → Map preview provider → Google; without one fall back
            // to the default provider instead of shipping a shared key.
            val key = InuConfig.MAPS_API_KEY.value.trim()
            if (key.isEmpty()) {
                messagesController.mapProvider = 0
                desu.inugram.helpers.diagnostics.ErrorLog.record(
                    "maps",
                    "Google map preview selected but no Maps API key is configured — using the default map provider"
                )
                return
            }
            messagesController.mapProvider = 101
            messagesController.mapKey = key
            return
        }
        messagesController.mapProvider = requested
    }
}
