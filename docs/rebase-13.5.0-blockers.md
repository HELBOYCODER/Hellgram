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
