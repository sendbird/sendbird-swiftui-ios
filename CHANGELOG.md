## Improvements

- Message templates now come from `MessageTemplateRenderer` in sendbird-ios-distribution instead of the `SendbirdUIMessageTemplate` product of sendbird-uikit-ios-spm. Update SendbirdUIKit and SendbirdAIAgentCore to the versions released on the same day
- Fixed a crash in the channel settings view when the number of setting items decreased, for example when an operator role was removed
- Fixed crashes from zero-size images, replying to a message without a sender, an invite list that kept returning only joined users, and keyboard notifications without a begin frame
- Fixed a crash when converting the round corner of a very large message template frame
- Fixed crashes and wrong lists in apps that set a non-main Chat SDK callback queue: channel settings, channel entry, read receipts, open channel input, mention suggestions, channel lists, user lists, message search, and moderation views now update on the main thread
- Fixed an issue where stale collection results and late pages were applied after a reload or delete
- Cleared voice input, pending message, and typing state left from a previous user
- Large picked files are now memory-mapped on any volume, so they no longer load whole into memory

## Changes

- Updated dependency SDK version to the latest stable release
    - SendbirdChatSDK: 4.39.16
    - MessageTemplateRenderer: 1.0.0 (sendbird-ios-distribution 1.0.5)
