# CHANGELOG rose_gold_app_messenger

## 🚀 0.14.0 - 29/12/2026

### Added

- Added self-hosted Ollama (`llama-guard3:1b`) services (`ollama` and `ollama-init`) to `compose.dev.yml` and `docker-compose.yml` for zero-cost, privacy-preserving AI content moderation.
- Added `moderate-message` Supabase Edge Function featuring pure TypeScript X25519 (RFC 7748), HKDF-SHA256, and ChaCha20-Poly1305 (RFC 8439) in-RAM decryption, a custom family-chat safety taxonomy (`S15`), and a targeted French/English full-word insult guardrail.
- Added asynchronous post-delivery room security bot (`security_bot_enabled`, `security_bot_clean_count`, and `security_bot_auto_disabled` on `public.rooms`, `public.room_bot_keys` with automatic key purge trigger, `set_room_security_bot` RPC, `trg_notify_moderate_room_message` `pg_net` webhook, and `'bot_delete'` real-time mutations).
- Added automatic bot deactivation after consecutive clean messages, paired with automatic E2EE room key rotation (`ChatRepositoryImpl`) to restore strict Zero-Knowledge forward secrecy once disabled.
- Added security bot UI integration: active bot indicator icon in `ChatAppBar`, owner toggle card (`RoomSecurityBotSwitchCard`) in `EditRoomOwnerForm`, instant active key sharing on activation (`ShareRoomKeyWithSecurityBotUseCase`), and bot moderation placeholders in `ChatMessageBubble`.
- Added 5-level User Trust Score system (`Lvl 5 = Confiant` down to `Lvl 1 = Pas du tout confiant`) backed by `public.user_trust_scores`, `penalize_user_trust` and `record_clean_message_for_trust` RPCs, and automated `public.reports` validation via Ollama (`trg_notify_evaluate_user_report`).
- Added automatic 24-hour suspension of message and invitation sending at Level 1, enforced both in PostgreSQL (`trg_enforce_message_trust_restriction`, `trg_enforce_invitation_trust_restriction`) and in Flutter (`ChatInputField`, `RoomInviteMemberSection`).
- Added Level 2 pre-block warning alert dialog (`TrustLevelTwoWarningDialog`) and warning banner in `ChatInputField`.
- Added real-time user trust score views (`UserTrustScoreCard`, `TrustScoreBottomSheet`) in `AccountSettingsSection` and `EditProfileSettingScreen`.
- Added owner-only member trust level management zone (`get_room_members_trust_scores` and `owner_set_member_trust_level` RPCs, `RoomMembersTrustManagementCard`, and `RoomMemberTrustTile`) inside `EditRoomOwnerForm`.

### Changed

- Renamed the `moderation` feature module (`lib/features/moderation/`) to `security` (`lib/features/security/`), updating `SecurityRemoteDataSource`, `SecurityRepository`, `SecuritySignals`, `initSecurityDI`, and all cross-feature imports.
- Updated GDPR user data export (`GdprDataSourceImpl`) to rename the `moderation` section to `security` and include `trust_score`.
- Excluded deleted and bot-moderated messages from local full-text search in `ChatLocalDataSourceImpl.searchMessages`.

### Fixed

- Fixed room security bot premature auto-deactivation when a member had a trust level below 5, ensured lowering a member's trust level automatically re-activates the room security bot, and fixed `room_bot_keys` resynchronization after bot reactivation so trust scores recover reliably.

---

## 🚀 0.13.0 - 26/12/2026

### Added

- Added `DeletePublicAvatarUseCase` to remove profile and room avatar files directly from Supabase Storage when deleted by the user.
- Added in-chat real-time invitation notification bottom sheet (`InvitationNotificationSheet`) styled after `showErrorSheet` with Accept, Decline, and View Invitation actions, plus sequential queuing in `ChatScreen`.
- Added notification preference persistence and synchronization (`InvitationNotificationsDataSource`, `InvitationNotificationsRepository`, `SetInvitationNotificationsUseCase`, `InvitationNotificationsSignals`, and `NotificationStatus` enum `NOTIFICATIONS_ON` / `NOTIFICATIONS_OFF`).
- Added standalone Clean Architecture `notifications` feature (`lib/features/notifications/`) powered by `firebase_core` and `firebase_messaging` (`FcmDataSource`, `PushTokenRemoteDataSource`, `PushNotificationsRepository`, use cases, `PushNotificationsSignals`, and DI).
- Added cross-platform FlutterFire setup (`firebase_options.dart` for Android, iOS, and macOS), Android high-importance notification channels (`general_notifications` and `room_invitations`) in `MainActivity.kt`, and iOS `UIBackgroundModes` (`fetch`, `remote-notification`).
- Added `PUSH_NOTIFICATION.md` documentation guide and unit/widget tests covering deterministic avatar cleanup, in-chat invitation notifications, and FCM push token lifecycle.

### Changed

- Updated `MediaStorageDataSourceImpl.uploadPublicAvatar` to overwrite user and room avatars in-place (`avatar.<ext>` / `room_<id>.<ext>` with `upsert: true`), purge stale avatar files, and append `?v=<timestamp>` cache-busting parameters.
- Updated `RoomInvitationsSignals.receiveInvitation` with single-subscription idempotency, initial snapshot filtering, and `incomingInvitations` broadcast stream for newly received invitations.
- Unified the notification controls in `GeneralSettingsSection` into a single reactive `Notifications` switch synced with `public.user_push_tokens` and updated GDPR data export with `notification_status`.
- Updated Supabase backend (`schema.sql`, `send-invitation-push` Edge Function, and `main` worker router) with `public.notification_status` enum, `public.user_push_tokens` table + RLS, `trg_claim_device_push_token`, `trg_notify_room_invitation_push` (`pg_net`), and FCM HTTP v1 delivery.

### Fixed

- Fixed orphaned avatar images accumulating in Supabase Storage whenever a user updated or removed their profile or room avatar.
- Fixed push notification preference sync after hot reload by resolving `currentAuthenticatedUserId` directly from `SupabaseClient` and upserting into `public.user_push_tokens`.
- Fixed Apple platform FCM token retrieval by verifying `getAPNSToken()` readiness on iOS and macOS before requesting the FCM token.

---

## 🚀 0.12.0 - 28/11/2026

### Added

- Added message reply feature with stacked reply preview bubble (`ChatReplyPreviewBubble`), reply banner (`ChatReplyBanner`), and self-reply display handling.
- Added on-demand media deletion for message owners (`DeleteMessageMediaUseCase`, `ChatDeleteMediaDialog`, `ChatMediaDeletedPlaceholder`) with Supabase Storage purge, Realtime `media_deleted` broadcast, and personalized placeholders ("Vous avez supprimé votre média" / "Média supprimé par son propriétaire").
- Added saving images and videos to the device personal photo library via `gal` (`MediaGalleryDataSource`, `SaveImageToGalleryUseCase`, `SaveVideoToGalleryUseCase`, `ChatSaveImageButton`) with native iOS, macOS, and Android permissions/entitlements.
- Added room media gallery screen (`ChatRoomMediaGalleryScreen`) with "Tous les médias" and "Mes médias" tabs, multi-selection mode, batch download, and owner-only batch deletion.
- Added dynamic localized date separator headers in chat (`ChatDateSeparator` using `AppLocalizations`, `timeago`, and `intl`: Today, Yesterday, 2–7 days ago, full localized date beyond 7 days).
- Added owner-only room pinned message feature (`PinnedMessageEntity`, nullable `pinned_message JSONB` on `public.rooms`, `set_room_pinned_message` RPC, `ChatPinnedMessageBanner`, detail & confirmation dialogs, Realtime sync).
- Added local-only clear chat feature (`ClearRoomHistoryUseCase`, `ChatClearRoomDialog`, per-room `chat_cleared_timestamps` cutoff preventing re-ingestion of cleared messages).
- Added encrypted local disk media cache (`ChatMediaCacheDataSource` with `path_provider`) and ephemeral media tracking (`public.ephemeral_media` + `acknowledge_media_download` RPC) to automatically purge Storage files once all active room members have downloaded them.
- Added E2EE message editing and deletion for message owners (`EditMessageUseCase`, `DeleteMessageUseCase`, `ChatEditMessageDialog`, `ChatDeleteMessageDialog`, `public.message_mutations` ephemeral queue, "· modifié" indicator, and personalized deletion placeholders with strict local-existence guard to prevent ghost bubbles).
- Added unit and widget tests for gallery saving, room media gallery action bar, date grouping, pinned messages, local encrypted media cache, local room clearing, and local message mutations.

### Changed

- Grouped `ChatAppBar` actions into a single `PopupMenuButton` containing Search, Room Media Gallery, E2EE Security, and Clear Chat.
- Updated `ChatMessageBubble` to display full `dd/MM/yyyy HH:mm` timestamp next to the sender username and removed the duplicate bottom time label.
- Upgraded Drift database schema to version 4 (`replyToJson`) and version 5 (`isEdited`, `isDeleted`).
- Updated `schema.sql` with `pinned_message`, `ephemeral_media`, `message_mutations`, `acknowledge_media_download`, `update_in_transit_message`, `acknowledge_room_message_mutations`, `set_room_pinned_message`, and `cleanup_ephemeral_chat_data` TTL cleanup.

### Fixed

- Fixed `BorderRadius` assertion error in `ChatReplyPreviewBubble` when using non-uniform border colors.
- Fixed self-reply username showing "Moi" on all peers' screens by resolving display labels dynamically in UI.
- Fixed raw JSON payload appearing on macOS when reading or replying to cached messages by sanitizing payloads in `ChatLocalDataSource`, `MessageViewModel`, `MessageReplyEntity`, and `ChatReplyPreviewBubble`.

---

## 🚀 0.11.0 - 04/11/2026

### Added

- Added multi-epoch E2EE room key rotation (`room_keys` with `key_fingerprint`) and tracked member departure with `leave_at` on `room_members`.
- Added enriched `ChatMessageBubble` displaying sender username, monogram avatar, and formatted timestamp.
- Added instant message send upon pressing Enter in `ChatInputField`.
- Added Realtime read receipts (`read_by` array, `mark_room_messages_as_read` RPC, and status checkmarks).
- Added Realtime typing indicators ("X est en train d'écrire...") with Presence channel and 1-minute auto-expiry timer.
- Added unread message counters on room cards and room header view.
- Added room reporting bottom sheet with optional immediate room leave and owner block options.
- Added message contextual actions menu (reply, pin, report) with dimmed backdrop.
- Added message reporting flow (`ReportMessageBottomSheet`) with blocked author handling.
- Added blocked message banner with reveal/hide toggle inside chat.
- Added message emoji reactions bar and bottom sheet picker with Realtime updates (`message_reactions`).
- Added emoji picker in message input field and Discord-style autocomplete (`:emoji` and emoticons like `:)`, `<3`).
- Added dynamic Jumboji sizing for emoji-only messages and highlighted inline emoji text sizing.

### Changed

- Updated `schema.sql` with `message_reactions` table, `message_id` on reports, and `SECURITY DEFINER` on invitation validation.
- Moved `EmojiData` catalog from `domain/entities` to presentation utils (`emoji_catalog.dart`).
- Updated GDPR user data export to include message reactions.

### Fixed

- Fixed `validate_room_invitation` RLS visibility bypass using `SECURITY DEFINER`.
- Fixed `SignalEffectException` on room entry by deferring signal mutations.
- Fixed code style, linters, and constructor shorthands.

---

## 🚀 0.10.0 - 30/10/2026

### Added

- Added export data in json format or file.
- Added clear cache datas.

### Changed

- Update settings page and added the two latest features.

### Fixed

- Fix lint as usual.

---


## 🚀 0.9.0 - 29/10/2026

### Added

- Added dedicated Clean Architecture `profile` feature (data source, repository, use cases, view model, signals, DI).
- Added `ProfileAvatarPicker` supporting image selection, deletion, and preview.
- Added room avatar image picking and uploading in `RoomAvatarResult` and `EditRoomOwnerForm`.
- Added real-time profile synchronization via Supabase `onPostgresChanges` on `public.profiles`.
- Added `copyWith` methods to `UserProfileEntity`, `UserProfileViewModel`, `RoomMemberEntity`, and `RoomMemberViewModel`.
- Added unit tests for profile feature, avatar picker, and top user identifier.

### Changed

- Replaced avatar URL input with `ProfileAvatarPicker` in `EditProfileSettingScreen`.
- Unified avatar rendering across all screens using `MonogramUser` with `imageBytes` and `avatarUrl` support.
- Updated `RoomCardTile` to display the room avatar using `MonogramUser`.
- Updated `schema.sql` with idempotent `pg_publication_tables` checks for `supabase_realtime`.

### Fixed

- Fixed storage upload failure by mapping `image/jpg` MIME type to `image/jpeg`.
- Fixed `user_tag` NOT NULL violation on profile update by using targeted `.update().eq()` instead of naive `.upsert()`.
- Fixed non-instantaneous profile and avatar updates on other clients' screens via real-time change events.

---

## 🚀 0.8.0 - 29/10/2026

### Added

- Added End-to-End Encryption (E2EE) messaging architecture using Curve25519 (X25519) key exchange, ChaCha20-Poly1305 AEAD, and HKDF-SHA256 session key derivation.
- Added 12-word secret recovery passphrase system with PBKDF2-HMAC-SHA256 deterministic key derivation and user salt.
- Added user public key management (`public.user_public_keys`) with Supabase RLS and Realtime CDC synchronization.
- Added candidate keys multi-derivation mechanism supporting forward and backward secrecy for room members joining or leaving.
- Added Drift (SQLite) local storage for encrypted messaging cache with full-text search and offline capability (`AppDatabase`, `LocalMessagesTable`).
- Added hybrid media encryption for photos and videos: local symmetric encryption with ephemeral 256-bit key and upload to private bucket `chat-attachments-encrypted`.
- Added Zero-Knowledge attachment transmission: decryption key and nonce packaged inside the E2EE envelope.
- Added standalone `media` feature module (`lib/features/media/`) with `PickedMedia` entity, `MediaPickerDataSource`, and `MediaStorageDataSource`.
- Added public `avatars` Supabase Storage bucket with RLS policies for user profile and room avatars.
- Added use cases: `PickImageUseCase`, `PickVideoUseCase`, `UploadPublicAvatarUseCase`, and `DownloadAndDecryptMediaUseCase`.
- Added generic `AppMediaPickerBottomSheet` supporting avatar photo selection and chat photo/video attachments.
- Added UI chat components: `ChatScreen`, `ChatAppBar`, `ChatMessageBubble`, `ChatInputField`, `ChatMessagesList`, `ChatEmptyView`, `E2eeSecurityBanner`, `ChatSearchDelegate`, and `E2eePassphraseBottomSheet`.
- Added media display widgets: `ChatMediaAttachmentBubble` and `ChatFullScreenImageViewer` with interactive pinch-to-zoom.
- Added comprehensive unit test suites for local database caching, media crypto, and media picker.

### Changed

- Updated `ChatInputField` to use the shared `AppMediaPickerBottomSheet` from the new `media` feature.
- Upgraded Drift database schema to version 2 with migration for `attachmentJson` column.
- Scoped all sensitive keys in `FlutterSecureStorage` by user ID.

### Fixed

- Fixed `RealtimeSubscribeException` on Supabase Realtime client by registering `messages` in publication `supabase_realtime`.
- Fixed candidate decryption keys to allow senders to always read their pre-join and post-leave history without key loss.
- Fixed ListTile ink splash and background warning by replacing outer Container with a Material wrapper in the media picker bottom sheet.

---

## 🚀 0.7.0 - 27/10/2026

### Added

- Added change password screen into the settings screen.
- Added language selector to the settings screen.
- Added moderation feature to invitation card only for the moment.
- Added a page to manage blocked users.
- Added button to report user from invitation.
- Added custom feedback form
- Update feedback service and use a bucket to store images.
- Set up the feedback to main file.
- Added http package to send issues to Github issues.
- Fix feedback size form.
- Added screens.
- Added pages to Supabase and read by using edge functions.

### Changed

- Update material by added new package material_ui and cupertino_ui (Google Recommandation).
- Ran a command to update all files in once.

### Fixed

- Fix linters.
- Fix localization with the new material recommandation.
- Fix the saving for language selection and theme mode selection.

---

## 🚀 0.6.0 - 22/10/2026

### Added

- Added package for feedback. 
- Added Rooms data sources, models, and repositories.
- Added Rooms domain entities, repository contracts, and use cases.
- Added Rooms presentation layer: controllers, view models, and reactive signals.
- Added Rooms dependency injection containers.
- Added RoomsThemeExtension.
- Added logo.
- Build two pages: one for the main page and one specific page with more infos and for update the room info.

### Changed

- Deleted `HomeTest()`, `HomeTest1()`.
- Moved error ModalBottomSheet to `/core` folder.
- Rename method name.
- Added new errors messages and failure classes for rooms.
- Added user tag to make easy the search and invite users.

### Fixed

- Fix typo (not important).

---


## 🚀 0.5.0 - 13/10/2026

### Added

- Added User Presence data sources, models, and repositories.
- Added User Presence domain entities, repository contracts, and use cases.
- Added User Presence presentation layer: controllers, view models, and reactive signals.
- Added User presence dependency injection containers.

### Changed

- N/A

### Fixed

- Fix entitlement for macOS about flutter secure storage. It's specific macos.
- Fix auth redirection.
- Fix signals logs.

---


## 🚀 0.4.1 - 12/10/2026

### Added

- N/A

### Changed

- N/A

### Fixed

- Fix entitlement for macos about flutter secure storage. It's specific macos.
- Fix auth redirection.
- Fix signals logs.

---


## 🚀 0.4.0 - 08/10/2026 [SUPABASE AUTHENTICATION]

Because it was my first time with **Supabase**, the commits are massive. But I think we have all here.

### Added

- Added deep link configuration for Android, iOS, and macOS.
- Added dependencies for data modeling, functional error handling, and utilities (`freezed`, `json_annotation`, `equatable`, `dart_either`, `timeago`).
- Added generic UI widgets, splash screen components, and widget exports.
- Added core error handling and failure classes.
- Added secure local storage helper.
- Added Supabase authentication data sources, models, and repositories.
- Added Supabase authentication domain entities, repository contracts, and use cases.
- Added Supabase authentication presentation layer: controllers, view models, and reactive signals.
- Added Supabase authentication UI widgets and screens (authentication, change password, reset password).
- Added core and authentication dependency injection containers.
- Added `MainApp` root widget.
- Added `HomeTest` screen for development testing.

### Changed

- Updated linter configuration in `analysis_options.yaml`.
- Updated `README.md` documentation.
- Updated `main.dart` with environment variables, dependency injection, and Supabase initialization.

### Fixed

- Added default fallback class for localization in context extension.

---


## 🚀 0.3.0 - 27/09/2026

### Added

- Added `flutter_localizations` package.
- Added l10n.yaml file to generate localizations files.
- Added arb files for "EN" and "FR".
- Added arb context and string extensions.
- Added devtools file.

### Changed

- Initiate localization to the main file.
- Organize code generation packages.

### Fixed

- N/A

---


## 🚀 0.2.0 - 26/09/2026

### Added

- Added themes files.

### Changed

- N/A

### Fixed

- Added back flutter sdk. I removed it without knowing.

---


## 🚀 0.1.0 - 26/09/2026

### Added

- Added linter configuration for the project.
- Added packages that I think it's good for the start.
- Added some files to gitignore.

### Changed

- N/A

### Fixed

- N/A