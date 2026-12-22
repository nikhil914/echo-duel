# App content answers

Answers for Play Console > Policy > App content, with the basis for each in the code. Check them again if the game ever adds ads, analytics, purchases, accounts or online features.

## Privacy policy

https://nikhil914.github.io/echo-duel/privacy/

Basis: Play needs a policy even when nothing is collected, plus a link or text inside the app. The game has the text under Settings > Privacy (`PRIVACY_TEXT` in `kit/strings.gd`). The page lives in a separate public repo, so it stays online if this repo is made private.

## Ads

No, my app does not contain ads.

Basis: no ad SDK or plugin, and no internet permission.

## App access

All functionality is available without special access.

Basis: no login or paid content. Later chapters, powers and challenges open by playing.

## Content rating (IARC questionnaire)

- Email for the rating certificate: your contact email
- Category: Game
- Violence: **Yes, mild fantasy violence.** Stylised duelists hold swords and staffs, cards take health off a bar, and a knocked-out duelist's portrait breaks apart into rings (`view/duel_view.gd`). There is no blood, gore or realistic injury.
- Fear or horror: No
- Sexuality or nudity: No
- Language: No
- Controlled substances: No
- Gambling or simulated gambling: No. There is no betting and nothing to buy. Card rewards are shown before you pick, and Shards are only earned by playing.
- Users can interact or exchange content: No
- Shares user location: No
- Digital purchases: No
- Web browser or search engine: No

The rating is set by the questionnaire. A low one such as Everyone or PEGI 7 is likely, but that is an estimate.

## Target audience and content

- Target age groups: **13-15, 16-17, 18 and over.**
- Could the store listing unintentionally appeal to children? **No.**

Basis: the game is about reading numbers, planning rounds ahead and building a deck. The art is dark, with armed, masked and hooded duelists. There are no child characters, animals or toy-like figures in the listing graphics.

Risk to know about: the portraits are simple and cartoon-like, and Google can reject a listing if it thinks the graphics are aimed at children (its examples are youthful animation and young characters). If that happens, change the graphics it names. Do not add an under-13 group as a quick fix, because that brings in the Families policy.

## Data safety

- Does your app collect or share any of the required user data types? **No**
- Encrypted in transit: not applicable, nothing is sent.
- Way to request deletion: not applicable, nothing leaves the device.

Basis: the released bundle asks only for `android.permission.VIBRATE`. There is no network code or data SDK. Progress and settings are saved in `user://save.json` on the device (`kit/save.gd`), and Android backup is off (`allowBackup=false`). The daily duel uses the device date on the device only.

Result on the listing: no data collected, no data shared.

### From the first version after 1.8.1

The Play bundle then includes Google's in-app updates library (`addons/play_update/`). The game still has no internet permission: it asks the Play Store app on the phone, and that app contacts Google. Google says the library collects device metadata, the app version and the installed modules, to find out whether there is an update and how big it is. The data is encrypted, not passed to third parties and deleted after a fixed period ([data safety](https://developer.android.com/guide/playcore/in-app-updates)).

Google leaves the form's answer to the developer. Read that table before you keep **No** above, and update the public privacy page before the version goes out.

## Advertising ID

No, my app does not use an advertising ID.

Basis: the bundle does not have the `com.google.android.gms.permission.AD_ID` permission or any ads SDK.

## Government apps

No. The game is not made for or by a government.

## Financial features

My app doesn't provide any financial features. [Every app must send this form.](https://support.google.com/googleplay/android-developer/answer/13849271?hl=en)

Basis: Shards are a score earned in play. They cannot be bought, sold or cashed out.

## Health

My app doesn't provide any health features. [Every app must send this form.](https://support.google.com/googleplay/android-developer/answer/14738291)

Basis: "health" in the game is a duelist's hit points. Nothing reads sensors or Health Connect.

## News

No, this is not a news app.
