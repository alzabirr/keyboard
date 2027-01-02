# Wave Text: the full document

Written 31 December 2026, last updated 2 January 2027.

Everything about the app in one file: what it does, how it works, what has been tested and what is left. Details for writing code are in the other documents, starting with [START-HERE.md](START-HERE.md).

## 1. What the app is

Wave Text lets you write on an Android phone by speaking instead of typing. It is made to work wherever there is a text field.

- The words appear while you speak.
- It needs no internet. Speech becomes text inside the phone.
- The app never sends a message by itself.
- There are two languages for now: Bengali and English.

## 2. Two ways to use it

A user can take one of them or both.

| | Floating bubble | Voice keyboard |
|---|---|---|
| For whom | Someone who wants to keep their own keyboard | Someone who wants to write only by voice |
| What it looks like | A small square with the logo that appears in a text field | A microphone, and keys for new line, delete, language and the other keyboard |
| Letter keys | Those of the user's own keyboard | None |
| Permissions | Display over other apps, Accessibility and microphone | Turning the keyboard on, and microphone |
| Changing the language | In the app | On the keyboard itself |

While the voice keyboard is selected the bubble stays hidden, so there are never two microphones at once.

## 3. How to use it

**The first time**
1. Open the app and tap **Get started**.
2. See in a short demo how it works, then select your language.
3. Give the bubble its two permissions: display over other apps, and Accessibility. Then allow the microphone.
4. Choose **Floating bubble** or **Voice keyboard**. The keyboard takes two more steps: turning it on and selecting it.
5. Tap **Finish** on the last page. There is no way back to a page that is done.

**Writing**
1. Tap a text field in any app.
2. Tap the bubble or the microphone and speak.
3. Tap **✓** when you are done. The words stay.
4. Tap **✕** to discard. Only the new words are removed, earlier text stays.

The bubble can be dragged. When let go it moves to the nearer side and remembers its place.

Setup appears only the first time. To see it again, tap **See the introduction again** in Settings. The bubble and the keyboard can be turned on and off later with two switches.

## 4. The rules

- The microphone starts only when the user taps it.
- It listens for 60 seconds at most. The keyboard warns at 55 seconds.
- It does not work in fields for passwords, phone numbers, numbers and dates.
- Listening stops when the user changes the field, moves the cursor, taps Send or locks the phone. Words that are already there stay.
- After Send the words do not come back.
- Listening does not start while text is selected, so that text is not deleted.
- A phone call gets the microphone at once.

## 5. Design

The pages of the app are black and white, with a dark mode that is fully black. Setup also uses lilac.

| Item | Value |
|---|---|
| Black | #111111 |
| White | #FFFFFF |
| Lilac in setup | #DAD0F8 |
| Background of the keyboard | #F4F4F4 |
| Cards | #F7F7F7 |
| Quiet text | #5F5F5F |
| Bubble | A rounded square of 48 dp with the logo, opening into a bar with ✕, a voice wave and ✓ |
| Height of the keyboard | 320 dp, 208 dp in landscape |

**Screens:** Welcome, demo, language, permissions, choice of the way, last page, Home, How it works, Language, Settings, Try it, Privacy, Licenses.

**Icon:** black on white, drawn in one line. A voice wave that turns into the line of writing.

## 6. Privacy

- Speech and text are not stored and not sent anywhere. They leave the memory as soon as the work is done.
- The release app does not even have the internet permission.
- No ads, no history, no tracking.
- The phone stores only the language models and the settings, such as the chosen language, whether the bubble is on, and its place.
- The bubble knows whether you are in a text field, what kind of field it is and where the cursor is. It reads a few characters before the cursor. It does not see the rest of the screen.

**Good to know:** the words are in the field before you tap ✓. So the app you write in can see the draft, and in a chat the other person may see "typing".

## 7. How it works inside

```
Microphone → short pieces of sound → TinyASR (on the phone) → text → the open text field
```

| Part | Made with | Where |
|---|---|---|
| Screens of the app | Flutter | `lib/` |
| Voice keyboard | Kotlin, Android keyboard service | `android/…/ime/` |
| Floating bubble | Kotlin, Accessibility service | `android/…/bubble/` |
| Speech to text | TinyASR, Silero VAD | `android/…/speech/`, `cpp/` |

- The bubble and the keyboard use the same voice engine.
- The first time, the app unpacks the language models, checks them and keeps them on the phone. If a file is damaged later, the app repairs it by itself.
- After one minute without use the model leaves the memory.
- Before every change the bubble checks that exactly its own text is before the cursor. If not, it changes nothing.

**Needed:** Android 13 or newer, a 64-bit ARM phone.

**Size:** the release app is about 89 MB. With both languages it takes about 77 MB more on the phone.

## 8. Test results

**Automatic tests, last full run on 31 December 2026: 71, all passed**

| Test | Number |
|---|---:|
| Screens of the app | 13 |
| Inner logic | 20 |
| Bubble, on real Android | 20 |
| Keyboard, on real Android | 16 |
| Bubble in Contacts and Settings, in airplane mode | 2 |

On 2 January 2027 there were 23 tests for the screens, and all passed. The others have not been repeated since the new setup.

The last 38 ran on an emulator with a computer voice. They cover: words appearing, ✓ and ✕, half-typed words, a moved cursor, selected text, a changed field, Send, passwords, screen lock, turning the phone, the 60 second limit, a damaged model, and 8 recordings in a row. Google Messages and a phone call were checked by hand.

**On a real phone (A142, Android 17), with an earlier version**
- The app opens, and Home, Languages, Settings and Try it look right.
- English sentences played from a Mac's speaker were typed without a mistake.
- ✓ keeps the words, ✕ removes only the new ones.
- Bengali sentences were typed, but not perfectly: "tintay" (at three) became "tinta aj" (three today).

**Problems these tests found, now fixed**
1. The bubble kept listening during a phone call.
2. The keyboard's microphone sometimes stayed on after the screen was locked.
3. The app could not repair a damaged language model by itself.
4. In landscape the bubble covered letters of the keyboard.
5. Bengali sentences could end with an extra full stop.
6. Turning a switch off in Settings led back to setup.
7. A faint square was visible behind the bubble.

**Not tested yet**
- The voices of real people, and how accurate the text is
- WhatsApp, Gmail and Chrome
- TalkBack, the screen reader for blind people
- Battery use and speed
- The new setup on a real phone, including the way back to the app after the permission to display over other apps

## 9. Before release on the Play Store

1. **Application ID:** it is still `com.example.keyboard`. It needs a real one, which cannot be changed after the release.
2. **Trademark:** look up the name Wave Text in the official registers.
3. **Own signing key:** the app is still signed with the test key.
4. **Privacy policy** and Google's Data safety form.
5. **Approval for Accessibility:** Google reviews the bubble separately, asks for a video and may refuse. In that case the app can be released with the keyboard alone.
6. **Licenses:** TinyASR (Apache 2.0) and Silero VAD (MIT) are on the Licenses page of the app.

## 10. Progress

| Milestone | State |
|---|---|
| M0: proof that speech becomes text | Done |
| M1: the whole app, keyboard and bubble | Built |
| M2: tests with real voices on a phone | Started |
| M3: tests of all other difficult cases | Mostly done, the rest is in the list above |
| M4: release on the store | Not started |

**To decide later:** TinyASR knows 75 languages, but all models together are about 1.36 GB. They would have to come with the app or be downloaded. Downloads need the internet permission, and then the app could no longer say that it has none.

## 11. Commands to build the app

Once, to fetch the engine and the models:

```bash
tools/fetch_engine.sh
```

Then, to build the app:

```bash
flutter build apk --debug --target-platform android-arm64
```
