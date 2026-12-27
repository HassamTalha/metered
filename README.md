<p align="center">
  <img src="https://raw.githubusercontent.com/HassamTalha/metered/main/doc/banner.webp" alt="metered. Know when the internet connection costs money.">
</p>

<p align="center">
  <a href="https://pub.dev/packages/metered"><img src="https://img.shields.io/pub/v/metered?color=0b6b4f" alt="Version on pub.dev"></a>
  <a href="https://pub.dev/packages/metered/score"><img src="https://img.shields.io/pub/points/metered?color=0b6b4f" alt="Points on pub.dev"></a>
  <a href="https://github.com/HassamTalha/metered/actions"><img src="https://github.com/HassamTalha/metered/actions/workflows/check.yml/badge.svg" alt="Tests"></a>
  <a href="https://github.com/HassamTalha/metered/blob/main/LICENSE"><img src="https://img.shields.io/badge/license-MIT-0b6b4f" alt="MIT licence"></a>
</p>

"Is it Wi-Fi?" is the wrong question. A phone's hotspot is Wi-Fi too, and a big download on it empties somebody's
data plan.

**metered asks the right one: does this connection cost money?** It also tells you when people switched on Data Saver
or Low Data Mode, and it lets you know when any of that changes.

<p align="center">
  <img src="https://raw.githubusercontent.com/HassamTalha/metered/main/doc/demo.gif" width="300" alt="Podcast downloads run on Wi-Fi, wait when the phone moves to mobile data, and go on when Wi-Fi is back.">
</p>

- 💸 **Mobile data and hotspots**, not only "Wi-Fi or not"
- 🌱 **Data Saver and Low Data Mode**, so you can respect them
- 🔔 **Live**: hear about it when somebody leaves the house
- 🖥️ **Six platforms**, one small answer
- 🔒 **No permission to ask for**, and no test traffic: it only reads what the device already knows

## 🚀 Quick start

**1. Add it**

```bash
flutter pub add metered
```

**2. Import it**

```dart
import 'package:metered/metered.dart';
```

**3. Ask**

```dart
final use = await Metered.check();

if (use.shouldSave) {
  // Hold back: no big downloads, no video that starts by itself.
}
```

There is nothing to set up on any platform.

## 📖 Recipes

### Wait with a big download until it is free

```dart
await Metered.changes.firstWhere((use) => !use.shouldSave);
await downloadEpisode();
```

### Only autoplay video when it is free

```dart
MeteredBuilder(
  builder: (context, use, child) =>
      use.shouldSave ? const PlayButton() : const AutoplayVideo(),
)
```

### Load smaller pictures

```dart
MeteredBuilder(
  builder: (context, use, child) =>
      Image.network(use.shouldSave ? photo.small : photo.large),
)
```

### Ask before a large upload

```dart
final use = await Metered.check();
if (use.metered == true && !await askToUseMobileData(context)) return;
await upload(video);
```

### Pause and resume

```dart
final watch = Metered.changes.listen((use) {
  use.shouldSave ? queue.pause() : queue.resume();
});

// Later
watch.cancel();
```

### Test your own app

Put any answer you like in place of the device.

```dart
class OnMobileData extends MeteredPlatform {
  @override
  Stream<DataUse> get changes => Stream.value(const DataUse(metered: true));
}

setUp(() => MeteredPlatform.instance = OnMobileData());
```

If you do nothing, your widget tests still run: the answer is then "unknown".

## 🧭 What you get

| `DataUse` | `true` | `false` | `null` |
|---|---|---|---|
| `metered` | Has a price or a limit | Free to use | Offline, or nobody knows |
| `saver` | People asked for less data | They did not | This platform has no such setting |
| `shouldSave` | One of the two is true | Go ahead | Never |

When nothing is known, `shouldSave` is false, so your app works as usual.

## 🖥️ What each platform knows

| | `metered` | `saver` | Where it comes from |
|---|---|---|---|
| **Android** 7+ | ✅ | ✅ Data Saver | `ConnectivityManager` |
| **iOS** 13+ | ✅ | ✅ Low Data Mode | `NWPathMonitor` |
| **macOS** 10.15+ | ✅ | ✅ Low Data Mode | `NWPathMonitor` |
| **Windows** 10 (2004)+ | ✅ | ➖ | Network connectivity hints |
| **Linux** | ✅ with NetworkManager | ➖ | NetworkManager |
| **Web**, Chromium | Only mobile data, and only where the browser tells | ✅ | Network Information API |
| **Web**, Safari and Firefox | ➖ | ➖ | They do not say |

➖ means that the answer is `null`.

## ❓ Questions

**Can it be wrong?** It repeats what the device believes. An Android phone recognises most hotspots, but not every
one, and people can mark a Wi-Fi network as metered themselves. Leave a "Get it now" button for people who know better.

**How is this different from `connectivity_plus`?** That tells you the *kind* of connection, such as Wi-Fi. This tells
you what it *costs*. They work well together.

**Does it tell me whether the internet works?** No. `metered` is `null` when the device is offline, but it can also be
`null` for other reasons. Do not use it as an offline check.

**Does it use battery?** The device tells the plugin about changes, so it does not keep asking. It only watches while
something in your app listens.

## 🤝 Help out

Found a device that gives a wrong answer? [Tell me](https://github.com/HassamTalha/metered/issues) which one, and what
kind of connection it was on. The [example](https://github.com/HassamTalha/metered/tree/main/example) shows the answer
in big letters.

Made by [Hassam Talha](https://hassam-talha.web.app).
