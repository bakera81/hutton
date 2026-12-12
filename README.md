# Hutton

Brickyard for your phone.

Tap an NFC tag and every app except Phone locks, with Do Not Disturb on. Tap the same tag again to undo it.

## What you need

- A Mac with Xcode 16 or later
- A paid Apple Developer Program membership. Free accounts can't use NFC or Screen Time access.
- An iPhone on iOS 17 or later. The simulator has no NFC.
- An NFC sticker or keyfob, such as an NTAG213. It can be blank, because Hutton only reads its built-in ID.

## Install on your iPhone

1. Open `Hutton.xcodeproj`.
2. Select the Hutton target, then Signing & Capabilities, and choose your team. If the bundle ID is taken, change it.
3. Plug in your iPhone, select it and press Run.
4. Follow the setup in the app.

## Share with family

**A few phones, no Apple approval.** Plug each iPhone into your Mac and press Run. Each phone needs Developer Mode on. You need to reinstall about once a year, when the provisioning profile expires.

**TestFlight.** Family members install from a link, but Apple first has to approve the [Family Controls distribution entitlement](https://developer.apple.com/contact/request/family-controls-distribution). Approval can take from days to weeks. TestFlight builds expire after 90 days.

Each person sets up Hutton on their own phone. Several phones can share one tag.

## Emergency unlock

Nothing in the app mentions this, so decide who to tell.

1. While locked, press and hold the padlock for 8 seconds.
2. Keep the screen open for 15 minutes. Leaving Hutton or turning the screen off starts the wait again.
3. Type the passage shown.

Each use within 30 days doubles the next wait, up to 60 minutes. The tag stays paired. If you lost it, choose a new one in Settings once unlocked.

**If Hutton itself won't open**, turn off its access in Settings > Screen Time. That lifts the lock.

## Limits set by iOS

- **Do Not Disturb needs a Shortcuts automation.** Apps can't change it directly. Setup walks through it once per phone. It updates when you leave Hutton after a tap, and it also turns off Do Not Disturb you set yourself if you leave Hutton while unlocked.
- **Do Not Disturb silences calls.** The Phone app still works, but callers only ring through if your Do Not Disturb settings allow them.
- **You open Hutton before tapping.** iOS won't let an app react to an arbitrary tag in the background.
- **Apps under Always Allowed may stay open.** Remove them in Settings > Screen Time > Always Allowed. Settings can't be locked.
- **Turning off Screen Time access is a way around the lock.** Hutton can't prevent it, though it does block deleting apps while locked.

## Code

| Where | What |
| --- | --- |
| `Hutton/Core` | Lock rules and emergency wait, covered by `HuttonTests` |
| `Hutton/Services` | Screen Time, NFC, storage and the Shortcuts action |
| `Hutton/Views` | Setup, home and emergency screens |

Allowed apps will go in `AppBlocker.block()`, using `.all(except:)`.

## Status and handover notes

*Written by Claude on 11 December 2026, when the first version was finished.*

The first version of Hutton is written, but it hasn't been built in Xcode or run on an iPhone yet, because this Mac doesn't have Xcode. The app code type-checks against Apple's Mac versions of the frameworks, and the 9 lock and emergency-unlock tests pass.

### How it works

- **Setup:** you allow Screen Time access, scan your tag (a blank sticker works), then follow a short guide to two phone settings.
- **Locking:** open Hutton, press the button and tap your tag. Every app iOS lets Hutton block is locked, along with websites, and apps can't be deleted. Only the same tag unlocks it.
- **Back door:** while locked, hold the padlock for 8 seconds, keep the screen open for 15 minutes, then type out a passage. Leaving the app restarts the wait, and each use within 30 days doubles it, up to an hour. Only the README mentions it.

### Where iOS gets in the way

- **Do Not Disturb:** apps can't turn it on directly. Each phone needs a one-time Shortcuts automation, which setup walks through. It updates when you leave Hutton after a tap.
- **Calls:** Do Not Disturb also silences incoming calls, except from people you've allowed.
- **Bypass:** someone can still turn off Hutton's Screen Time access in Settings. That's also your rescue if the app ever breaks.

### To get it running

1. Install Xcode and join the paid Apple Developer Program ($99/year). Free accounts can't use NFC or Screen Time access.
2. Open `Hutton.xcodeproj`, choose your team and run it on your iPhone.
3. To share it, plug in each family member's phone and install from Xcode. TestFlight is easier for them, but Apple must first approve [Family Controls distribution](https://developer.apple.com/contact/request/family-controls-distribution). [Developers report](https://developer.apple.com/forums/thread/809190) waits from days to weeks, so apply early.

### Check on your own phone first

- [ ] Hutton still opens while locked.
- [ ] The Shortcuts automation still runs while locked.
- [ ] Messages and Maps actually lock. [Developers report](https://developer.apple.com/forums/thread/727230) that apps on the Always Allowed list stay open, so setup tells you to remove them.
