# Changelog

Every release needs a `## vX.Y.Z` section here; the release workflow copies that section into the
release notes on GitHub and Wago and stops if it is missing.

## v1.0.2

- Item links on Retail are read correctly again: the conversation list, search, export and quotes
  showed link code instead of the item's name, and a long message could lose part of a link.
- Long messages with links no longer lose the space after a link when they are split.
- Delivery state: a long message to somebody offline no longer shows a part twice or as delivered,
  and "typing..." or "Seen" to somebody who just logged off no longer marks your last message as not
  delivered.
- Messages that never get an answer no longer stay on "Sending", in group chats and after a reload.
- The history limit sliders no longer delete messages while they are being dragged or scrolled over.
  The limits apply at logout, and to a conversation when its next message arrives.
- Messages in a conversation that was open while the history was being cleaned up are saved again.
- Very long conversations no longer show the wrong messages after old ones were removed.
- "Typing..." is only sent when you actually type, not when you open a conversation with a draft.
- Your name counts as a mention only as a word of its own.
- Friends and guildmates keep their online dot instead of losing it three minutes after a message.
- Sending a failed message again keeps the message it was an answer to.
- Exported group chats name who said what.
- The reply key binding opens the newest conversation, not the first pinned one.
- Dates are right around the change to and from daylight saving time.

## v1.0.1

- French, Spanish, Italian, Portuguese, Russian, Korean and Chinese: 161 texts that were still shown
  in English are now translated (settings, group chats and channels, message requests, blocking,
  notes, reactions, picture picker and more).

## v1.0.0

- WhatTheWhisper is now distributed only on **Wago Addons** and on the **GitHub releases page**.
