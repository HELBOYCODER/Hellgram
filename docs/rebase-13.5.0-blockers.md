# Telegram 13.5.0 (commit `6121048`) rebase — blocker analysis

Branch: `feat/telegram-13.5.0-rebase` · base: `fix/v1.2-audit-fixes` (`3d0e17f`)

## What was done on this branch

- `upstream-commit` bumped from `c8480176…` (12.10.4 / 7099) to `6121048f…` (13.5.0 / 7494).
- Custom STT removed completely: `patches/entiny/free-transcription.patch` (deleted, removed from `series`, now 451 entries), `src/kotlin/helpers/stt/` (`SokhanSttEngine.kt`, `FlacEncoder.kt`, `AudioDecoder.kt`, `PersianHalfspace.kt`), `src/kotlin/helpers/chat/TranscribeHelper.kt`, the voice-to-text scope of `AiProvidersSettingsActivity.kt` / `AiComposeHelper.kt`, the transcription toggle in `AiSettingsActivity.kt`, the `AI_TRANSCRIBE_*` / `AI_SAME_MODEL_*` keys in `InuConfig.kt`, and the 44 transcription-only strings (plus 10 voice-scope provider keys) in all 7 `strings_inu.xml` locales. Hellgram now relies on Telegram 13.5.0 native `tinyasr` voice transcription and `tinytranslate`.
- `FEATURES.md` / `README.md` updated accordingly.

## Why the full patch rebase is blocked (needs a port, not a conflict fix)

Telegram 13.5.0 is not a small bump. Upstream rewrote the TL layer (commit includes "generated TL scheme classes", `org.telegram.tlgen`): hand-written `TLRPC.TL_*` method/constructor classes were deleted and replaced by generated `TLMethod_*` / `TLGen_*` classes (e.g. `TLRPC.User` → `TLGen_User`, `TLRPC.TL_messages_translateText` → `TLMethod_messages_translateText`, `TLRPC.TL_webPage` → `TLGen_WebPage_webPage`). The Android build also moved to AGP 9.5.2 / Kotlin 2.2.10 / a `TMessagesProj_Modules/media` included build / `org.telegram.tlgen` Gradle plugin.

Measured against upstream `6121048` (shallow tarball, 451 patches):

- `176/452` patches apply cleanly in series order (171/451 individually); **`92` commits conflict** in a real 3-way `git rebase` of the full stack (91 after dropping `free-transcription.patch`).
- Fork source (`src/kotlin`, 343 `.kt` files) uses removed TL classes in 120 distinct class names (647 `TLRPC.*` references); 31 map 1:1 to `TLMethod_*`, the rest need type/field rewrite like the 170-file TL migration entinyGram did for its own 13.5.0 rebase.
- entinyGram (`entinyGram/android@3101edf`) already sits on `6121048` — its `[rebase] telegram 13.5.0` commit touches 942 files (+9874/−10490) and a follow-up `[rebase] fix the 13.5.0 build` touches another 178 — but it migrated to a different taxonomy (`patches.toml`, 819 patches, `src/fork`, Rust `tools/entiny`), so its patches are not drop-in replacements (only 5 of the 91 conflicts have identical payload; 43 are near, 29 differ, 14 have no counterpart).

## Exact list of conflicting patches (from 3-way rebase probe)

| # | series entry | conflicts in | entiny 13.5 counterpart? |
|---|---|---|---|
| 1 | `misc/build-support.patch` | `build.gradle`, `build.gradle`, `build.gradle`, `build.gradle`, `gradle.properties`, `settings.gradle` | NO (Hellgram-only) |
| 2 | `bugfix/photo-viewer-crop.patch` | `PhotoViewer.java` | yes |
| 3 | `misc/branding.patch` | `DialogsActivity.java`, `DialogStoriesCell.java`, `ThemeActivity.java` | yes |
| 4 | `misc/remove-play.patch` | `CaptchaController.java`, `MessagesController.java`, `ConnectionsManager.java`, `LoginActivity.java` | yes |
| 5 | `misc/settings-ui.patch` | `SettingsActivity.java` | yes |
| 6 | `misc/defaults.patch` | `SharedConfig.java` | yes |
| 7 | `debloat/hide-trending-stickers.patch` | `MediaDataController.java` | yes |
| 8 | `feature/bottom-tabs.patch` | `CallLogActivity.java`, `ContactsActivity.java`, `MainTabsActivity.java`, `ProfileActivity.java` | yes |
| 9 | `debloat/hide-ai-features.patch` | `ChatMessageCell.java`, `ChatActivityEnterView.java` | yes |
| 10 | `feature/multi-account.patch` | `Defines.h` | yes |
| 11 | `feature/call-confirmation.patch` | `VoIPHelper.java` | yes |
| 12 | `hooks/chat-activity.patch` | `ChatActivity.java` | yes |
| 13 | `debloat/hide-fade-views.patch` | `ChatAttachAlert.java` | yes |
| 14 | `bugfix/shared-media-player.patch` | `SharedMediaLayout.java` | yes |
| 15 | `feature/folders-display-mode.patch` | `MessagesStorage.java`, `FilterTabsView.java` | yes |
| 16 | `hooks/internal-web-app.patch` | `BottomSheetTabs.java`, `BotWebViewAttachedSheet.java`, `BotWebViewSheet.java` | NO (Hellgram-only) |
| 17 | `debloat/disable-chat-themes.patch` | `ChatThemeController.java` | yes |
| 18 | `bugfix/attach-panel-perf.patch` | `AlbumButton.java` | yes |
| 19 | `hooks/launch-activity.patch` | `LaunchActivity.java` | yes |
| 20 | `feature/monet-theme.patch` | `CodeHighlighting.java`, `Theme.java`, `AvatarDrawable.java` | yes |
| 21 | `feature/non-island-ui.patch` | `ActionBar.java`, `DialogsActivityTopPanelLayout.java`, `FragmentContextView.java`, `MediaActivity.java`, `ScrollSlidingTextTabStrip.java`, `BlurredBackgroundDrawable.java`, `BlurredBackgroundProviderImpl.java`, `ChatInputViewsContainer.java`, `ChatActivityChannelButtonsLayout.java`, `GlassTabView.java`, `ChatAttachAlertBotWebViewLayout.java` | yes |
| 22 | `bugfix/reaction-counter-jump.patch` | `ReactionsLayoutInBubble.java` | NO (Hellgram-only) |
| 23 | `bugfix/message-send-ime-jump.patch` | `TextMessageEnterTransition.java` | yes |
| 24 | `feature/custom-formatting-ui.patch` | `EditTextCaption.java` | yes |
| 25 | `debloat/motion-photos.patch` | `MediaController.java`, `MessageObject.java` | yes |
| 26 | `feature/voice-recorder.patch` | `InstantCameraView.java` | yes |
| 27 | `bugfix/missing-replace-emoji.patch` | `ChatActionCell.java`, `GroupCallInvitedCell.java`, `GroupCallUserCell.java`, `MentionCell.java`, `ItemOptions.java`, `SenderSelectPopup.java`, `LocationActivity.java` | yes |
| 28 | `feature/chat-editor.patch` | `ChatUsersActivity.java` | yes |
| 29 | `debloat/disable-scrim-blur.patch` | `MessageSendPreview.java` | yes |
| 30 | `feature/reorder-accounts.patch` | `AlertsCreator.java` | yes |
| 31 | `feature/create-as-supergroup.patch` | `GroupCreateFinalActivity.java` | yes |
| 32 | `feature/login-options.patch` | `PasskeysController.java` | yes |
| 33 | `feature/global-from-user-search.patch` | `MentionsAdapter.java` | yes |
| 34 | `feature/forwarded-time.patch` | `SendMessagesHelper.java` | yes |
| 35 | `debloat/profile-photo-blur.patch` | `ProfileActionsView.java`, `ProfileMusicView.java` | yes |
| 36 | `feature/custom-font.patch` | `AnimatedTextView.java` | yes |
| 37 | `bugfix/faster-gallery.patch` | `PhotoAttachPhotoCell.java`, `ChatAttachAlertPhotoLayout.java` | yes |
| 38 | `feature/strip-tracking.patch` | `Browser.java` | yes |
| 39 | `feature/md3-components.patch` | `FragmentFloatingButton.java` | yes |
| 40 | `bugfix/universal-fragment-theme-change.patch` | `UniversalFragment.java` | NO (Hellgram-only) |
| 41 | `bugfix/camera2-av-sync.patch` | `Camera2Session.java` | NO (Hellgram-only) |
| 42 | `feature/passcode.patch` | `PasscodeView.java` | yes |
| 43 | `feature/paranoia.patch` | `ContactsController.java`, `NotificationsController.java`, `SessionCell.java`, `GroupCreateActivity.java`, `PrivacyControlActivity.java`, `StoriesController.java` | yes |
| 44 | `feature/md3-sections.patch` | `ThemeDescription.java`, `TextCell.java`, `ChatRightsEditActivity.java`, `RecyclerListView.java`, `PeerColorActivity.java`, `ProxyListActivity.java` | yes |
| 45 | `feature/linked-channel-in-profile.patch` | `ProfileChannelCell.java` | yes |
| 46 | `bugfix/theme-tint.patch` | `LimitPreviewView.java` | yes |
| 47 | `feature/hide-blocked-messages.patch` | `DialogCell.java` | yes |
| 48 | `bugfix/image-loader-leak.patch` | `ImageLoader.java` | yes |
| 49 | `bugfix/video-ads-leak.patch` | `VideoAds.java` | NO (Hellgram-only) |
| 50 | `feature/original-video-quality.patch` | `MediaCodecVideoConvertor.java` | yes |
| 51 | `bugfix/spoiler-tile-blink.patch` | `SpoilerEffectBitmapFactory.java` | NO (Hellgram-only) |
| 52 | `bugfix/chat-background-leak.patch` | `ChatBackgroundDrawable.java` | NO (Hellgram-only) |
| 53 | `bugfix/notification-center-leaks.patch` | `Bulletin.java` | yes |
| 54 | `bugfix/lingering-media-session.patch` | `MusicPlayerService.java` | yes |
| 55 | `bugfix/popup-drag-select-high-ids.patch` | `ActionBarMenuItem.java` | yes |
| 56 | `bugfix/chat-activity-scroll.patch` | `WindowInsetsStateHolder.java` | yes |
| 57 | `bugfix/ime-insets-animation-desync.patch` | `WindowAnimatedInsetsProvider.java` | yes |
| 58 | `entiny/save-stories.patch` | `PeerStoriesView.java` | yes |
| 59 | `feature/faster-file-load.patch` | `FileLoadOperation.java`, `FileUploadOperation.java` | yes |
| 60 | `feature/translator.patch` | `ArticleViewer.java` | yes |
| 61 | `entiny/mutual-contact-icon.patch` | `UserCell.java` | yes |
| 62 | `entiny/webrtc-audio-fix.patch` | `WebRtcAudioTrack.java` | NO (Hellgram-only) |
| 63 | `entiny/translator.patch` | `TranslateController.java`, `TranslateButton.java` | yes |
| 64 | `entiny/enable-premium-purchase.patch` | `PremiumPreviewFragment.java` | yes |
| 65 | `entiny/simple-text-view-right-slot.patch` | `SimpleTextView.java` | yes |
| 66 | `entiny/name-emoji-picker.patch` | `UserInfoActivity.java` | NO (Hellgram-only) |
| 67 | `entiny/unlimited-folder-chats.patch` | `UsersSelectActivity.java` | yes |
| 68 | `entiny/avatar-corners.patch` | `ProfileActivity2.java` | yes |
| 69 | `entiny/auto-marquee.patch` | `ChatAvatarContainer.java` | yes |
| 70 | `entiny/local-premium.patch` | `UserConfig.java` | yes |
| 71 | `feature/override-forum-mode.patch` | `ChatObject.java` | yes |
| 72 | `bugfix/profile-music-sheet-layout.patch` | `AudioPlayerAlert.java` | yes |
| 73 | `bugfix/edge-to-edge-iv.patch` | `ActionBarLayout.java` | yes |
| 74 | `feature/hd-bluetooth-call-audio.patch` | `VoIPService.java` | yes |
| 75 | `bugfix/message-drawable-oom-cache.patch` | `MessageDrawable.java` | yes |
| 76 | `bugfix/story-viewer-leaks.patch` | `StoriesViewPager.java` | yes |
| 77 | `entiny/show-spoilers-directly.patch` | `SpoilersTextView.java` | yes |
| 78 | `bugfix/sections-scroll-view-alpha.patch` | `SectionsScrollView.java` | yes |
| 79 | `bugfix/channel-reactions-toggle.patch` | `ChatCustomReactionsEditActivity.java` | yes |
| 80 | `entiny/ghost-mode.patch` | `LocaleController.java` | yes |
| 81 | `entiny/build-configuration.patch` | `proguard-rules.pro` | yes |
| 82 | `entiny/optimize-build.patch` | `HomeScreen.java`, `MusicSongsScreen.java` | NO (Hellgram-only) |
| 83 | `entiny/contact-emoji-picker.patch` | `ContactAddActivity.java` | NO (Hellgram-only) |
| 84 | `entiny/parallel-account-init.patch` | `ApplicationLoader.java` | yes |
| 85 | `entiny/translate-target-language-override.patch` | `RestrictedLanguagesSelectActivity.java` | NO (Hellgram-only) |
| 86 | `entiny/forward-pro.patch` | `ShareAlert.java` | NO (Hellgram-only) |
| 87 | `entiny/proxy-management.patch` | `ProxySettingsActivity.java` | NO (Hellgram-only) |
| 88 | `entiny/input-translate.patch` | `TranslateAlert3.java` | yes |
| 89 | `entiny/local-folders.patch` | `FiltersSetupActivity.java` | yes |
| 90 | `entiny/ios-input-bar.patch` | `ChatActivityEnterViewAnimatedIconView.java`, `RichEditorToolbar.java` | yes |
| 91 | `entiny/liquid-glass-controls.patch` | `LiquidGlassEffect.java`, `liquid_glass_shader.agsl` | yes |

## Recommended next steps for the user

1. **Option A (in-place full port, ~days):** rebase the 91 conflicting patches one by one (each needs semantic re-implementation against 13.5.0 code, e.g. `PhotoViewer` crop-rotate patch), then migrate `src/kotlin` off removed `TLRPC.*` classes to `TLGen_*`/`TLMethod_*` and fix compile errors in CI (`Compile Check` takes ~5 min).
2. **Option B (rebase from entinyGram 13.5.0):** make `entinyGram/android@3101edf` (already on 13.5.0) the new base and port Hellgram-only features (Hellboy TV, Hell Tunnel/v2ray, proxy refresher, Persian strings, audit fixes). Requires adopting its `patches.toml`/tooling layout but gives a compiling 13.5.0 base immediately.
3. **Option C (stay on 12.10.4):** ship the STT-removal + other fixes on 12.10.4 in the meantime.

> Auto-generated conflict probe ran in `/workspace/rebase-repo` (old base `c848017` + all series patches as commits, rebased onto `6121048`). `Compile Check` on this branch is expected to fail at patch-application (first conflict: `misc/build-support.patch`).

## Patches that apply cleanly in `git apply --allow-empty` series order on 13.5.0 (176/451)

- `feature/show-seconds.patch`
- `debloat/disable-rounding.patch`
- `feature/all-recent-stickers.patch`
- `debloat/disable-swipe-to-unarchive.patch`
- `bugfix/keyboard-image-paste.patch`
- `feature/default-delete-for-both.patch`
- `debloat/hide-paid-reaction-upsell.patch`
- `misc/database.patch`
- `debloat/hide-voice-hint.patch`
- `bugfix/recyclerlist-double-tap.patch`
- `feature/hide-keyboard-on-scroll.patch`
- `debloat/hide-bot-elements.patch`
- `feature/double-tap-delay.patch`
- `debloat/always-show-go-to-down.patch`
- `bugfix/web-preview-refetch.patch`
- `debloat/hide-stories.patch`
- `debloat/hide-reactions-entry.patch`
- `feature/hide-spoiler-pending.patch`
- `bugfix/paid-reaction-animation.patch`
- `hooks/profile-menu.patch`
- `feature/max-chat-input-lines.patch`
- `feature/old-mention-indicator.patch`
- `feature/customize-text-classifier.patch`
- `hooks/popup-swipeback.patch`
- `bugfix/formatting-regular.patch`
- `bugfix/lazy-photoviewer-init.patch`
- `debloat/recyclerview-instant-tap.patch`
- `feature/long-press-reply-in-replies.patch`
- `debloat/disable-bg-parallax.patch`
- `bugfix/admin-logs-scroll.patch`
- `bugfix/media-loading-perf.patch`
- `bugfix/shared-media-spoiler.patch`
- `debloat/notification-bubbles.patch`
- `hooks/app-loader.patch`
- `feature/static-pinned-reactions.patch`
- `feature/jump-to-beginning.patch`
- `feature/open-archive-on-pull.patch`
- `hooks/messagescontroller.patch`
- `feature/custom-emoji-after-regular.patch`
- `bugfix/top-peers-unread-counter.patch`
- `feature/forward-options.patch`
- `debloat/hashtag-suggestions.patch`
- `bugfix/sticker-over-side-controls.patch`
- `feature/cycle-forward-mode.patch`
- `feature/long-tap-mention-name.patch`
- `bugfix/motion-photo-with-caption.patch`
- `feature/two-finger-select.patch`
- `debloat/reduce-menu-motion.patch`
- `debloat/volume-keys-videos.patch`
- `bugfix/chat-preview-reactions-read.patch`
- `bugfix/cross-peer-reply-stale-quote.patch`
- `bugfix/phantom-photo-seekbar.patch`
- `bugfix/expand-emoji-tabs.patch`
- `feature/seekable-gifs.patch`
- `feature/disable-browser-collapse.patch`
- `bugfix/pause-on-media-transient.patch`
- `debloat/quick-share.patch`
- `bugfix/apply-style-overlapping-spans.patch`
- `bugfix/painter-pan-bounds.patch`
- `bugfix/statistics-shared-message-text.patch`
- `feature/keep-search-peer-select.patch`
- `bugfix/sheet-bg-bottom-gap.patch`
- `bugfix/audio-alert-search.patch`
- `bugfix/photo-viewer-apply-caption.patch`
- `bugfix/reply-name-end-padding.patch`
- `bugfix/chat-avatar-leak.patch`
- `bugfix/chat-attach-alert-adapter-leak.patch`
- `debloat/sponsored-data-saver.patch`
- `bugfix/zoom-reset-on-edit.patch`
- `bugfix/search-list-background-blur.patch`
- `bugfix/photo-viewer-keyboard-dismiss.patch`
- `bugfix/owner-admin-check-npe.patch`
- `bugfix/deeplink-album-member-anchor.patch`
- `bugfix/photo-viewer-leaks.patch`
- `bugfix/reply-longpress-cancel.patch`
- `bugfix/open-in-preview.patch`
- `bugfix/expandable-switch-badge-overlap.patch`
- `bugfix/image-filter-downsample.patch`
- `feature/hq-sticker-previews.patch`
- `bugfix/edit-cover-null-frame.patch`
- `bugfix/webm-sticker-precache-centering.patch`
- `bugfix/profile-photo-location-dc-id.patch`
- `bugfix/universal-adapter-reorder-npe.patch`
- `bugfix/sticker-maker-recycled-bitmap.patch`
- `feature/join-request-member-count.patch`
- `feature/select-all-dialogs.patch`
- `bugfix/forward-bar-stale-count.patch`
- `bugfix/reorder-sync-dispatch.patch`
- `debloat/disable-swipe-to-hide-general-topic.patch`
- `bugfix/list-row-dead-zones.patch`
- `bugfix/storage-usage-nested-scroll.patch`
- `bugfix/preserve-download-filename.patch`
- `feature/send-mp4-as-video.patch`
- `bugfix/admin-sort-overflow.patch`
- `bugfix/reaction-animation-alignment.patch`
- `bugfix/dialog-preview-code-color.patch`
- `bugfix/recyclerview-null-holder.patch`
- `bugfix/attach-preview-caption-reorder.patch`
- `bugfix/message-cache-fallback.patch`
- `bugfix/sections-adapter-first-diff.patch`
- `feature/refresh-sticker-set.patch`
- `bugfix/profile-menu-duplicate-actions.patch`
- `bugfix/album-caption-link-ripple.patch`
- `bugfix/recyclerview-prelayout-space-change.patch`
- `bugfix/album-caption-spoiler-reset.patch`
- `bugfix/story-privacy-hint-npe.patch`
- `bugfix/preview-rotation-black-screen.patch`
- `bugfix/dead-animated-drawable.patch`
- `bugfix/community-admin-list-spam.patch`
- `feature/unified-video-rewind.patch`
- `feature/user-deeplink.patch`
- `entiny/force-relay-calls.patch`
- `entiny/suppress-screenshot-notification.patch`
- `entiny/allow-screenshots-stories-fix.patch`
- `entiny/open-by-user-id.patch`
- `bugfix/reply-icon-span-width.patch`
- `entiny/keep-downloads-in-background.patch`
- `bugfix/community-picker-avatar-npe.patch`
- `feature/remember-poll-settings.patch`
- `bugfix/reply-bar-revealed-spoiler.patch`
- `debloat/profile-music-autoplay.patch`
- `bugfix/webm-sticker-speed.patch`
- `bugfix/reply-preview-shared-emoji-spans.patch`
- `bugfix/video-stream-cancel-restart.patch`
- `bugfix/video-bubble-progress.patch`
- `feature/long-tap-chip-profile.patch`
- `bugfix/custom-emoji-reaction-litemode.patch`
- `bugfix/qr-scanner-corner-points.patch`
- `bugfix/music-session-album.patch`
- `bugfix/recycler-stale-longpress-position.patch`
- `feature/switch-account-shortcut.patch`
- `bugfix/stale-unread-reaction.patch`
- `bugfix/native-byte-buffer-pool.patch`
- `bugfix/chat-reply-line-leak.patch`
- `bugfix/bot-location-context.patch`
- `bugfix/video-speed-artifacts.patch`
- `feature/hashtag-default-tab.patch`
- `bugfix/forward-hide-caption-strips-text.patch`
- `bugfix/action-bar-overlay-animation.patch`
- `entiny/gif-restriction-bypass.patch`
- `entiny/ios-chats-tab-first-folder.patch`
- `entiny/fix-beta-app-detection.patch`
- `entiny/log-categories.patch`
- `feature/sort-albums-by-size.patch`
- `bugfix/share-alert-search-dead-zone.patch`
- `bugfix/group-call-record-timer.patch`
- `feature/download-stickers.patch`
- `bugfix/chat-preview-scroll-persist.patch`
- `bugfix/nomedia-media-cache.patch`
- `bugfix/reaction-tag-text-baseline.patch`
- `bugfix/image-cache-large-heap.patch`
- `bugfix/shared-media-photo-transition-offset.patch`
- `bugfix/stale-cross-chat-reply-quote.patch`
- `bugfix/link-scrim-offset.patch`
- `entiny/disable-call-rating.patch`
- `bugfix/launch-activity-leaks.patch`
- `bugfix/sticker-maker-segmentation-crash.patch`
- `feature/osmdroid-provider-wiring.patch`
- `entiny/hide-channel-share-button.patch`
- `entiny/settings-search-uppercase.patch`
- `bugfix/positional-format-args.patch`
- `entiny/small-gifs.patch`
- `bugfix/expired-media-refresh.patch`
- `entiny/instant-mark-reactions-read.patch`
- `entiny/dialog-avatar-tap-profile.patch`
- `entiny/hijri-calendar.patch`
- `entiny/no-forward-selection-cap.patch`
- `entiny/anticensorship.patch`
- `entiny/hide-pinned-forever.patch`
- `entiny/new-contact-default-account.patch`
- `entiny/disable-profile-avatar-blur.patch`
- `entiny/presence-color-dots.patch`
- `entiny/disable-audiotrack-playback-params.patch`
- `entiny/light-splash-logo.patch`
- `entiny/helboy-main-settings.patch`
- `entiny/helboy-intro-tunnel-toggle-pip.patch`

> The remaining 275 fail in cumulative order (cascading after the first conflict, `misc/build-support.patch`); the 3-way rebase probe above is the authoritative list of 91 independent conflict commits.

## CI evidence

- `Compile Check` run on this branch: https://github.com/HELBOYCODER/Hellgram/actions/runs/52949037091 — fails at **Set up worktree** (`git apply` of `misc/build-support.patch` against 13.5.0: `TMessagesProj_AppTests/build.gradle`, `build.gradle`, `gradle.properties`, `settings.gradle` do not apply).
- Previous green Compile Check on 12.10.4 (`fix/v1.2-audit-fixes`): https://github.com/HELBOYCODER/Hellgram/actions/runs/52913773396
