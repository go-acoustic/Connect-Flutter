## 2.41.25-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes:

- iOS: on a clean build the app's ConnectConfig.json (app key, post URL and the other keys) now reaches the configuration the SDK loads; before, the first build shipped an empty `{}` and the app did not post where configured. The build writes the config into the built `AcousticConnectConfig.bundle` and no longer rewrites the plugin's own `ios/AcousticConnectConfig.json`, so it also works from the read-only pub cache. The unused loose copy of `AcousticConnectConfig.json` in the plugin framework is removed. Without a ConnectConfig.json the plugin defaults apply, as before.
- iOS: the SDK now starts and posts. The plugin enabled it through the Obj-C `ConnectApplicationHelper enableFramework`, which fails on every Connect iOS SDK the podspec allows (`EOCore failed to enable`, nothing posted), because the pods ship no `EOCoreSettings.bundle`. It now takes the steps of the Swift `ConnectSDK.shared.enable(appKey:postURL:push:)` with push off, unless the SDK is already enabled: the SDK's defaults first, then `KillSwitchEnabled`, `KillSwitchMaxNumberOfTries`, `KillSwitchTimeInterval` and `KillSwitchTimeout` from ConnectConfig.json, then enable with its `AppKey` and `PostMessageUrl`. The kill-switch keys apply to the start-up check because they are set between the two steps. The other keys and the plugin's capture settings are set after enable, as the React Native wrapper does, because the defaults overwrite anything set before them. Keys the SDK reads only while it enables therefore have no effect on iOS: `KillSwitchUrl`, `DynamicConfigurationEnabled`, `DoPostOnIntervals` and `PostMessageTimeIntervals`; `ManualPostEnabled` does not change interval posting; `PostMessageLevelWiFi` and `PostMessageLevelCellular` apply from the next network change. Unless `KillSwitchEnabled` is `false`, the kill switch is checked at start-up, at the URL built from `PostMessageUrl` (`collectorPost` removed, `switch/<app key>` appended), so the collector must answer there, as the Connect collectors and the E2E interceptor do; without an answer the SDK stops capturing. The pod floor stays `>= 2.1.51`.
- iOS: at start-up the plugin logs one warning that names the keys in ConnectConfig.json that have no effect on iOS (`KillSwitchUrl`, `DynamicConfigurationEnabled`, `DoPostOnIntervals`, `PostMessageTimeIntervals`), so an ignored setting is visible.
- Android: `PluginConnect.connectVersion` and `PluginConnect.connectSessionId` now return the Connect SDK version and the current session id. Before, they always failed with a `MissingPluginException`, because their method names did not match the handler. On phones set to Turkish or Azerbaijani, calls whose method name has a capital I, such as `connectSessionId` and the config-item getters and setters, no longer fail, because the handler now lower-cases method names the same way in every language.
- Screens the AutoLayout config does not rename now keep their route name. Before, an empty `DisplayName` (as in the plugin's default `GlobalScreenSettings`) replaced the route name, so the navigator observer sent screen views with an empty name. On Android the SDK then applied the activity's own settings (`MainActivity` had `ScreenChange: false` in the plugin's default config) and paused capture, dropping taps, gestures and screen views, and the plugin skipped every layout because the empty name never differed from the last page name it logged. On iOS, with an empty global `DisplayName`, those screen views and layouts went out with an empty name. A screen's own entry in the config, such as its masking settings, now applies to it when its `DisplayName` is empty.
- Navigation screen views name the screen shown before as their referrer, and going back logs the layout and LOAD of the screen returned to. Before, `LoggingNavigatorObserver` logged only an UNLOAD when a route was popped, and Android posted the last screen the plugin had logged as the referrer, which after a direct `onScreenview` call was the name sent, not the screen before. A screen's layout and LOAD are no longer held back until the next touch: the plugin waited for a frame that a screen at rest never draws, so a LOAD could be posted with the UNLOAD that ended the visit. Closing a dialog, popup menu, dropdown or bottom sheet also logs the layout and LOAD of the page underneath again. When several routes are popped at once (`popUntil`), only the route left on top is logged, with the screen left as referrer. iOS gets the LOAD on going back and the earlier layout.
- Android: an exception reported with `PluginConnect.tlApplicationCaughtException` is now posted as handled (`unhandled: false`). Before, Android read `handled` by whether the argument was present, not by its value, so every exception the Dart side reported, handled or not, was posted as unhandled. iOS already read the value.
- Gestures now reach the SDK under their own names. Before, the `Connect` widget sent every gesture it saw as a `tap`, so long presses, double taps, swipes and pinches were posted as taps. It now tells them apart from the pointer events and sends `tapHold`, `doubleTap`, `swipe` (with its direction: `left`, `right`, `up` or `down`) and `pinch` (`open` or `close`), with the positions and velocity the SDK reads for swipes and pinches. Android: a gesture that follows another closely, such as the second tap of a double tap, is no longer dropped; the plugin cleared the last pointer event after each gesture, so the next gesture found none and was not posted. Android gesture messages now name the screen they were made on (`touchedOnLogicalPageName`), as the SDK's own gestures do; the plugin left it out. A tap, long press or double tap is now posted at the position of the pointer-up event that ended it, which the Dart side sends with the gesture; before, Android took the last pointer event it had received, which could belong to a later gesture.
- iOS: a screen view logged with `PluginConnect.onScreenview` no longer throws `NSInvalidArgumentException` (`attempt to insert nil object from objects[2]`) and ends the app. That call sends no layout parameters, and the layout the plugin logs after the LOAD got a nil `controls`, whatever the screen name; it now carries an empty `controls` list.
- `PluginConnect.tlApplicationCustomEvent` now takes `Map<String, Object?>` for `customData`, so a value can be a string, finite number, boolean or null; any other value (NaN, infinity, a list or a map) throws a `ConnectException` and nothing is logged. iOS posts numbers and booleans with their JSON types; before, the `Map<String, String?>` parameter made apps send every value as text. Android's custom event takes strings, so Android posts their text, as before. Existing `Map<String, String?>` callers need no change.
- Android: `PluginConnect.logSignal` now posts the maps and lists inside a signal, with their contents. Before, the plugin handed the method channel's maps and lists to the SDK unchanged, and the SDK posts only strings, booleans, numbers and JSON objects or arrays, so every nested value was dropped: a signal of nested values only was posted as `{}`, and an identity logged through `logSignal` lost its `audience`.
- iOS: a tap on a widget under a `Semantics` widget with an `identifier` now names that identifier: the tap's control `id` is the identifier, with `idType` -1, and `accessibility.id` carries it too. Before, every tap posted the path of the `Connect` widget (`/RW/V/RV/MQ/Connect`) with `idType` -4, so all taps looked alike. The innermost identifier under the finger wins. A tap on a widget without one posts as before.
- iOS: navigation screen views now post the referrer the Dart side sends, and every LOAD is posted with its layout. Before, iOS posted `none` as the referrer of every LOAD, and a pushed screen (Showcase, its detail screens, Screen Views) posted no LOAD and no layout: the screenshot of the tap that opened it already showed the new screen, and the plugin skipped a screen view whose screenshot had not changed since the last one. A direct `PluginConnect.onScreenview` call without a referrer still posts `none` as its referrer. iOS now posts a layout with every LOAD, also when the same page is logged again; Android posts the LOAD but no new layout then.
- iOS: the messages the plugin builds (screen views and layouts, gestures, exceptions, connections, custom events, focus and performance) now post as `offset` the milliseconds since the SDK session started, as the SDK's own messages do, instead of a fixed 47. A screen view and its layout take the offset of the call that logged them, not of the screenshot taken 0.5 s later, and a gesture the offset of its call, not of the screenshot taken for it. The E2E tests place a gesture on the screen of the latest LOAD at or before its offset, so an iOS gesture is now placed on the screen it was made on, not on the session's first screen.
- Android: `onScreenview` with an empty or null screen name logs a LOAD named after the activity (`MainActivity`), as the Connect Android SDK does in a native app. Before, the plugin's default ConnectLayoutConfig.json renamed the empty name `Home` and turned screen views off for `MainActivity`, so nothing was posted and capture paused until the next screen view, dropping the taps in between; a null name threw inside the plugin and was posted as an exception. The `MainActivity` entry is removed from that config and from the copy `connect_cli` puts in an app; an app set up with an earlier `connect_cli` keeps its copy in `android/app/src/main/assets/ConnectLayoutConfig.json` and needs that entry removed to get this behaviour. Behaviour change: Android now also posts a LOAD and a layout with a screenshot named after the activity each time the activity starts, at a cold start (referrer `none`, as iOS already posts one named `FlutterViewController`) and on returning to the app after leaving it with back; going to the background and back posts none.
- iOS: `onScreenview` with an empty or null screen name logs nothing, as the Connect iOS SDK refuses it. Before, the plugin posted a LOAD and a layout named `''` or `null`.
- iOS: a tap, tap hold or double tap is posted at the position of its own pointer-up, and every gesture is posted. Before, iOS took the position of the last pointer-up it had seen, which could belong to a later touch, and dropped a gesture whose screenshot had not changed since the last one, such as the second tap of a double tap.
- iOS: every exception the plugin logs now posts `exception.unhandled` as a JSON boolean (`true` or `false`), as the native iOS and Android SDKs do. Before, it posted the number `1` or `0`.

Improvements:

- Raised the minimum versions so the plugin builds on current Flutter: Flutter 3.44, Dart 3.12, Android minSdk 26 (compileSdk 36), iOS 15.1. Added the sample app `example/connect_sample`.
- Android: the Connect Android SDK is now a version range instead of the fixed 10.4.48: `[11.2.7, 12.0.0)` from Maven Central when `useRelease` is true, `[11.2.10-beta, 12.0.0)` with betas from go-acoustic/Android_Maven when it is false. `Connect.AndroidVersion` in ConnectConfig.json replaces the range; clear an old value such as '10.4.48' to get the range. The Sonatype staging repository is removed, and `connect_cli` no longer rewrites the plugin's build.gradle. Connect Android 11.x ships Java 21 bytecode, so the Android build needs JDK 21 or newer (the plugin still targets Java 17).
- iOS: the plugin podspec now requires the Connect iOS SDK `>= 2.1.51` (AcousticConnect or AcousticConnectDebug by `useRelease`). `Connect.iOSVersion` in ConnectConfig.json adds a second constraint instead of breaking `pod install`; an override below 2.1.51 is rejected (the lowest release `AcousticConnect` that matches is 2.2.2). Removed the stale `HEADER_SEARCH_PATHS` entry and the debug output from the podspec.
- Removed the legacy sample apps `example/gallery`, `example/gallery_app_clean` and `example/navigation_and_routing` with their Firebase files; `example/connect_sample` is the only sample app and is not part of the package published on pub.dev.
- `connect_cli` now writes `minSdkVersion` 26 (was 21) into the app's `android/app/build.gradle` or `build.gradle.kts`, matching the plugin's Android minimum. Apps that an earlier `connect_cli` set to 21 are raised to 26 too; a value of 26 or higher is kept.
- Moved the plugin to `flutter_lints` 6 and removed the analyzer suppressions; `flutter analyze --fatal-infos` is clean.
- Android: `Connect.PushEnabled: true` in ConnectConfig.json selects `io.github.go-acoustic:connect-push-fcm` instead of `connect`, with the same version range, repositories and `AndroidVersion` pin; it brings `connect` and firebase-messaging with it. False or absent keeps `connect` only (after `connect_cli` has synced `true`, set it to false rather than deleting it). With push on, the app manifest gains the FCM service and the POST_NOTIFICATIONS and WAKE_LOCK permissions, and the app needs its own Firebase setup (google-services.json); enable it only together with that setup. iOS is unchanged.
- `example/connect_sample` follows the mobile E2E contract: Identity and Behaviour tabs, the Behaviour hub with Showcase and Verification, the identity-defaults card, contract ids through `Semantics(identifier:)`, the `connectProfile` launch argument (Android intent extra, iOS `-connectProfile`) and a ConnectConfig.json that posts to the E2E collector interceptor.
- `example/connect_sample` Showcase screen: tap counter, note and secret fields, custom event, nested and flat signals, handled exception, dialog, the Showcase detail chain to depth 5, the opaque replay modal, the Gestures button and the capture-control card; Verification gains the custom event and signal cards and the opaque and transparent replay modals. Each control carries its E2E contract id and shows its outcome on its result line.
- `example/connect_sample` adds the E2E Verification checks: Screen Views (the eleven screen-name cases, by navigation and by the direct screenview call, send all, quick visit, re-log, push next, back), Gestures from Showcase (long press, double tap, swipe, pinch, last-gesture line), the focus-events probe, the masked field, the accessibility-masking and masking-rules cards, and capture control. The plugin has no disable/enable; the capture card says so. The sample's ConnectConfig.json gains the value and id masking rules of the other samples; the id rule does not apply in Flutter, whose MaskIdList matches widget paths, and the masking-rules card says so.
- Android: `PluginConnect.logIdentity(identifierName:, identifierValue:, signalType:, additionalParameters:, url:)` logs an identity through the Connect SDK's identity API and returns whether the SDK accepted it, like `logIdentity` in the React Native plugin. `signalType` defaults to `loggedIn`. Without `additionalParameters`, it sends `loginMethod: email` for `loggedIn` and `registrationMethod: email` for other types, because Connect discards an identity signal without its method attribute. Without `url`, a `url` entry of `additionalParameters` is the url, as in the React Native plugin; without either, the SDK's default url applies. A blank `identifierName`, `identifierValue` or `signalType` throws a `ConnectException` and sends nothing. iOS does not support it yet: there it throws a `ConnectException`.
- Android: added JVM unit tests (Robolectric and Mockito) for the plugin's method-channel handler, run by Gradle's `testDebugUnitTest` through `example/connect_sample`.
- iOS: XCTest unit tests for the plugin's method channel in `example/connect_sample/ios/RunnerTests`: what every method the iOS plugin handles answers, an unknown method, and malformed arguments, and for the logging methods except `gesture` what they hand to the Connect SDK. The Jenkins stage `Test - iOS` runs them on a simulator and publishes the JUnit report.
- A tap on a widget with a `Semantics` `identifier` now also posts a click (type 4) on both platforms: the click's target `id` and `accessibility.id` are the identifier, with event `tlEvent` and `type` set to `click`. On Android the tap's control `id` is now the identifier too, with `idType` -1, as on iOS (and so is that of any other gesture except swipe and pinch that an app sends with `data.accessibility.id` through `onTlGestureEvent`); before, it was the path of the `Connect` widget with `idType` -4. The click comes from each platform's native SDK shape: on iOS its `idType` is -1; on Android the SDK's `logEvent` posts it with `idType` -3 on the Flutter view. Only a `tap` posts a click. A tap on a widget without an identifier posts as before.
- `PluginConnect.onScreenview` takes an optional fourth argument, `referrer`: the name of the screen the logged one was reached from, as the screen view calls of the React Native and Cordova plugins take one. Without it, the referrer is the one each platform posted before. Its screen name may now be null.

Our environment for this release:

- Flutter SDK 3.50.2 (Android and iOS), 3.44.8 (Android)
- Visual Studio Code Version: 1.99.3 (Universal)
- Xcode 27.2
- MacOS 27.2.1
- iOS 15.1 to 26.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 26-36


Known Issues
- Setting iOS version results in `pod install` failure
- Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Text change event not supported yet.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.


## 2.41.24-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes:

- iOS: on a clean build the app's ConnectConfig.json (app key, post URL and the other keys) now reaches the configuration the SDK loads; before, the first build shipped an empty `{}` and the app did not post where configured. The build writes the config into the built `AcousticConnectConfig.bundle` and no longer rewrites the plugin's own `ios/AcousticConnectConfig.json`, so it also works from the read-only pub cache. The unused loose copy of `AcousticConnectConfig.json` in the plugin framework is removed. Without a ConnectConfig.json the plugin defaults apply, as before.
- iOS: the SDK now starts and posts. The plugin enabled it through the Obj-C `ConnectApplicationHelper enableFramework`, which fails on every Connect iOS SDK the podspec allows (`EOCore failed to enable`, nothing posted), because the pods ship no `EOCoreSettings.bundle`. It now takes the steps of the Swift `ConnectSDK.shared.enable(appKey:postURL:push:)` with push off, unless the SDK is already enabled: the SDK's defaults first, then `KillSwitchEnabled`, `KillSwitchMaxNumberOfTries`, `KillSwitchTimeInterval` and `KillSwitchTimeout` from ConnectConfig.json, then enable with its `AppKey` and `PostMessageUrl`. The kill-switch keys apply to the start-up check because they are set between the two steps. The other keys and the plugin's capture settings are set after enable, as the React Native wrapper does, because the defaults overwrite anything set before them. Keys the SDK reads only while it enables therefore have no effect on iOS: `KillSwitchUrl`, `DynamicConfigurationEnabled`, `DoPostOnIntervals` and `PostMessageTimeIntervals`; `ManualPostEnabled` does not change interval posting; `PostMessageLevelWiFi` and `PostMessageLevelCellular` apply from the next network change. Unless `KillSwitchEnabled` is `false`, the kill switch is checked at start-up, at the URL built from `PostMessageUrl` (`collectorPost` removed, `switch/<app key>` appended), so the collector must answer there, as the Connect collectors and the E2E interceptor do; without an answer the SDK stops capturing. The pod floor stays `>= 2.1.51`.
- iOS: at start-up the plugin logs one warning that names the keys in ConnectConfig.json that have no effect on iOS (`KillSwitchUrl`, `DynamicConfigurationEnabled`, `DoPostOnIntervals`, `PostMessageTimeIntervals`), so an ignored setting is visible.
- Android: `PluginConnect.connectVersion` and `PluginConnect.connectSessionId` now return the Connect SDK version and the current session id. Before, they always failed with a `MissingPluginException`, because their method names did not match the handler. On phones set to Turkish or Azerbaijani, calls whose method name has a capital I, such as `connectSessionId` and the config-item getters and setters, no longer fail, because the handler now lower-cases method names the same way in every language.
- Screens the AutoLayout config does not rename now keep their route name. Before, an empty `DisplayName` (as in the plugin's default `GlobalScreenSettings`) replaced the route name, so the navigator observer sent screen views with an empty name. On Android the SDK then applied the activity's own settings (`MainActivity` had `ScreenChange: false` in the plugin's default config) and paused capture, dropping taps, gestures and screen views, and the plugin skipped every layout because the empty name never differed from the last page name it logged. On iOS, with an empty global `DisplayName`, those screen views and layouts went out with an empty name. A screen's own entry in the config, such as its masking settings, now applies to it when its `DisplayName` is empty.
- Navigation screen views name the screen shown before as their referrer, and going back logs the layout and LOAD of the screen returned to. Before, `LoggingNavigatorObserver` logged only an UNLOAD when a route was popped, and Android posted the last screen the plugin had logged as the referrer, which after a direct `onScreenview` call was the name sent, not the screen before. A screen's layout and LOAD are no longer held back until the next touch: the plugin waited for a frame that a screen at rest never draws, so a LOAD could be posted with the UNLOAD that ended the visit. Closing a dialog, popup menu, dropdown or bottom sheet also logs the layout and LOAD of the page underneath again. When several routes are popped at once (`popUntil`), only the route left on top is logged, with the screen left as referrer. iOS gets the LOAD on going back and the earlier layout.
- Android: an exception reported with `PluginConnect.tlApplicationCaughtException` is now posted as handled (`unhandled: false`). Before, Android read `handled` by whether the argument was present, not by its value, so every exception the Dart side reported, handled or not, was posted as unhandled. iOS already read the value.
- Gestures now reach the SDK under their own names. Before, the `Connect` widget sent every gesture it saw as a `tap`, so long presses, double taps, swipes and pinches were posted as taps. It now tells them apart from the pointer events and sends `tapHold`, `doubleTap`, `swipe` (with its direction: `left`, `right`, `up` or `down`) and `pinch` (`open` or `close`), with the positions and velocity the SDK reads for swipes and pinches. Android: a gesture that follows another closely, such as the second tap of a double tap, is no longer dropped; the plugin cleared the last pointer event after each gesture, so the next gesture found none and was not posted. Android gesture messages now name the screen they were made on (`touchedOnLogicalPageName`), as the SDK's own gestures do; the plugin left it out. A tap, long press or double tap is now posted at the position of the pointer-up event that ended it, which the Dart side sends with the gesture; before, Android took the last pointer event it had received, which could belong to a later gesture.
- iOS: a screen view logged with `PluginConnect.onScreenview` no longer throws `NSInvalidArgumentException` (`attempt to insert nil object from objects[2]`) and ends the app. That call sends no layout parameters, and the layout the plugin logs after the LOAD got a nil `controls`, whatever the screen name; it now carries an empty `controls` list.
- `PluginConnect.tlApplicationCustomEvent` now takes `Map<String, Object?>` for `customData`, so a value can be a string, finite number, boolean or null; any other value (NaN, infinity, a list or a map) throws a `ConnectException` and nothing is logged. iOS posts numbers and booleans with their JSON types; before, the `Map<String, String?>` parameter made apps send every value as text. Android's custom event takes strings, so Android posts their text, as before. Existing `Map<String, String?>` callers need no change.
- Android: `PluginConnect.logSignal` now posts the maps and lists inside a signal, with their contents. Before, the plugin handed the method channel's maps and lists to the SDK unchanged, and the SDK posts only strings, booleans, numbers and JSON objects or arrays, so every nested value was dropped: a signal of nested values only was posted as `{}`, and an identity logged through `logSignal` lost its `audience`.
- iOS: a tap on a widget under a `Semantics` widget with an `identifier` now names that identifier: the tap's control `id` is the identifier, with `idType` -1, and `accessibility.id` carries it too. Before, every tap posted the path of the `Connect` widget (`/RW/V/RV/MQ/Connect`) with `idType` -4, so all taps looked alike. The innermost identifier under the finger wins. A tap on a widget without one posts as before.
- iOS: navigation screen views now post the referrer the Dart side sends, and every LOAD is posted with its layout. Before, iOS posted `none` as the referrer of every LOAD, and a pushed screen (Showcase, its detail screens, Screen Views) posted no LOAD and no layout: the screenshot of the tap that opened it already showed the new screen, and the plugin skipped a screen view whose screenshot had not changed since the last one. A direct `PluginConnect.onScreenview` call without a referrer still posts `none` as its referrer. iOS now posts a layout with every LOAD, also when the same page is logged again; Android posts the LOAD but no new layout then.
- iOS: the messages the plugin builds (screen views and layouts, gestures, exceptions, connections, custom events, focus and performance) now post as `offset` the milliseconds since the SDK session started, as the SDK's own messages do, instead of a fixed 47. A screen view and its layout take the offset of the call that logged them, not of the screenshot taken 0.5 s later, and a gesture the offset of its call, not of the screenshot taken for it. The E2E tests place a gesture on the screen of the latest LOAD at or before its offset, so an iOS gesture is now placed on the screen it was made on, not on the session's first screen.
- Android: `onScreenview` with an empty or null screen name logs a LOAD named after the activity (`MainActivity`), as the Connect Android SDK does in a native app. Before, the plugin's default ConnectLayoutConfig.json renamed the empty name `Home` and turned screen views off for `MainActivity`, so nothing was posted and capture paused until the next screen view, dropping the taps in between; a null name threw inside the plugin and was posted as an exception. The `MainActivity` entry is removed from that config and from the copy `connect_cli` puts in an app; an app set up with an earlier `connect_cli` keeps its copy in `android/app/src/main/assets/ConnectLayoutConfig.json` and needs that entry removed to get this behaviour. Behaviour change: Android now also posts a LOAD and a layout with a screenshot named after the activity each time the activity starts, at a cold start (referrer `none`, as iOS already posts one named `FlutterViewController`) and on returning to the app after leaving it with back; going to the background and back posts none.
- iOS: `onScreenview` with an empty or null screen name logs nothing, as the Connect iOS SDK refuses it. Before, the plugin posted a LOAD and a layout named `''` or `null`.
- iOS: a tap, tap hold or double tap is posted at the position of its own pointer-up, and every gesture is posted. Before, iOS took the position of the last pointer-up it had seen, which could belong to a later touch, and dropped a gesture whose screenshot had not changed since the last one, such as the second tap of a double tap.

Improvements:

- Raised the minimum versions so the plugin builds on current Flutter: Flutter 3.44, Dart 3.12, Android minSdk 26 (compileSdk 36), iOS 15.1. Added the sample app `example/connect_sample`.
- Android: the Connect Android SDK is now a version range instead of the fixed 10.4.48: `[11.2.7, 12.0.0)` from Maven Central when `useRelease` is true, `[11.2.10-beta, 12.0.0)` with betas from go-acoustic/Android_Maven when it is false. `Connect.AndroidVersion` in ConnectConfig.json replaces the range; clear an old value such as '10.4.48' to get the range. The Sonatype staging repository is removed, and `connect_cli` no longer rewrites the plugin's build.gradle. Connect Android 11.x ships Java 21 bytecode, so the Android build needs JDK 21 or newer (the plugin still targets Java 17).
- iOS: the plugin podspec now requires the Connect iOS SDK `>= 2.1.51` (AcousticConnect or AcousticConnectDebug by `useRelease`). `Connect.iOSVersion` in ConnectConfig.json adds a second constraint instead of breaking `pod install`; an override below 2.1.51 is rejected (the lowest release `AcousticConnect` that matches is 2.2.2). Removed the stale `HEADER_SEARCH_PATHS` entry and the debug output from the podspec.
- Removed the legacy sample apps `example/gallery`, `example/gallery_app_clean` and `example/navigation_and_routing` with their Firebase files; `example/connect_sample` is the only sample app and is not part of the package published on pub.dev.
- `connect_cli` now writes `minSdkVersion` 26 (was 21) into the app's `android/app/build.gradle` or `build.gradle.kts`, matching the plugin's Android minimum. Apps that an earlier `connect_cli` set to 21 are raised to 26 too; a value of 26 or higher is kept.
- Moved the plugin to `flutter_lints` 6 and removed the analyzer suppressions; `flutter analyze --fatal-infos` is clean.
- Android: `Connect.PushEnabled: true` in ConnectConfig.json selects `io.github.go-acoustic:connect-push-fcm` instead of `connect`, with the same version range, repositories and `AndroidVersion` pin; it brings `connect` and firebase-messaging with it. False or absent keeps `connect` only (after `connect_cli` has synced `true`, set it to false rather than deleting it). With push on, the app manifest gains the FCM service and the POST_NOTIFICATIONS and WAKE_LOCK permissions, and the app needs its own Firebase setup (google-services.json); enable it only together with that setup. iOS is unchanged.
- `example/connect_sample` follows the mobile E2E contract: Identity and Behaviour tabs, the Behaviour hub with Showcase and Verification, the identity-defaults card, contract ids through `Semantics(identifier:)`, the `connectProfile` launch argument (Android intent extra, iOS `-connectProfile`) and a ConnectConfig.json that posts to the E2E collector interceptor.
- `example/connect_sample` Showcase screen: tap counter, note and secret fields, custom event, nested and flat signals, handled exception, dialog, the Showcase detail chain to depth 5, the opaque replay modal, the Gestures button and the capture-control card; Verification gains the custom event and signal cards and the opaque and transparent replay modals. Each control carries its E2E contract id and shows its outcome on its result line.
- `example/connect_sample` adds the E2E Verification checks: Screen Views (the eleven screen-name cases, by navigation and by the direct screenview call, send all, quick visit, re-log, push next, back), Gestures from Showcase (long press, double tap, swipe, pinch, last-gesture line), the focus-events probe, the masked field, the accessibility-masking and masking-rules cards, and capture control. The plugin has no disable/enable; the capture card says so. The sample's ConnectConfig.json gains the value and id masking rules of the other samples; the id rule does not apply in Flutter, whose MaskIdList matches widget paths, and the masking-rules card says so.
- Android: `PluginConnect.logIdentity(identifierName:, identifierValue:, signalType:, additionalParameters:, url:)` logs an identity through the Connect SDK's identity API and returns whether the SDK accepted it, like `logIdentity` in the React Native plugin. `signalType` defaults to `loggedIn`. Without `additionalParameters`, it sends `loginMethod: email` for `loggedIn` and `registrationMethod: email` for other types, because Connect discards an identity signal without its method attribute. Without `url`, a `url` entry of `additionalParameters` is the url, as in the React Native plugin; without either, the SDK's default url applies. A blank `identifierName`, `identifierValue` or `signalType` throws a `ConnectException` and sends nothing. iOS does not support it yet: there it throws a `ConnectException`.
- Android: added JVM unit tests (Robolectric and Mockito) for the plugin's method-channel handler, run by Gradle's `testDebugUnitTest` through `example/connect_sample`.
- iOS: XCTest unit tests for the plugin's method channel in `example/connect_sample/ios/RunnerTests`: what every method the iOS plugin handles answers, an unknown method, and malformed arguments, and for the logging methods except `gesture` what they hand to the Connect SDK. The Jenkins stage `Test - iOS` runs them on a simulator and publishes the JUnit report.
- A tap on a widget with a `Semantics` `identifier` now also posts a click (type 4) on both platforms: the click's target `id` and `accessibility.id` are the identifier, with event `tlEvent` and `type` set to `click`. On Android the tap's control `id` is now the identifier too, with `idType` -1, as on iOS (and so is that of any other gesture except swipe and pinch that an app sends with `data.accessibility.id` through `onTlGestureEvent`); before, it was the path of the `Connect` widget with `idType` -4. The click comes from each platform's native SDK shape: on iOS its `idType` is -1; on Android the SDK's `logEvent` posts it with `idType` -3 on the Flutter view. Only a `tap` posts a click. A tap on a widget without an identifier posts as before.
- `PluginConnect.onScreenview` takes an optional fourth argument, `referrer`: the name of the screen the logged one was reached from, as the screen view calls of the React Native and Cordova plugins take one. Without it, the referrer is the one each platform posted before. Its screen name may now be null.

Our environment for this release:

- Flutter SDK 3.50.2 (Android and iOS), 3.44.8 (Android)
- Visual Studio Code Version: 1.99.3 (Universal)
- Xcode 27.2
- MacOS 27.2.1
- iOS 15.1 to 26.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 26-36


Known Issues
- Setting iOS version results in `pod install` failure
- Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Text change event not supported yet.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.


## 2.41.23-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes:

- iOS: on a clean build the app's ConnectConfig.json (app key, post URL and the other keys) now reaches the configuration the SDK loads; before, the first build shipped an empty `{}` and the app did not post where configured. The build writes the config into the built `AcousticConnectConfig.bundle` and no longer rewrites the plugin's own `ios/AcousticConnectConfig.json`, so it also works from the read-only pub cache. The unused loose copy of `AcousticConnectConfig.json` in the plugin framework is removed. Without a ConnectConfig.json the plugin defaults apply, as before.
- iOS: the SDK now starts and posts. The plugin enabled it through the Obj-C `ConnectApplicationHelper enableFramework`, which fails on every Connect iOS SDK the podspec allows (`EOCore failed to enable`, nothing posted), because the pods ship no `EOCoreSettings.bundle`. It now takes the steps of the Swift `ConnectSDK.shared.enable(appKey:postURL:push:)` with push off, unless the SDK is already enabled: the SDK's defaults first, then `KillSwitchEnabled`, `KillSwitchMaxNumberOfTries`, `KillSwitchTimeInterval` and `KillSwitchTimeout` from ConnectConfig.json, then enable with its `AppKey` and `PostMessageUrl`. The kill-switch keys apply to the start-up check because they are set between the two steps. The other keys and the plugin's capture settings are set after enable, as the React Native wrapper does, because the defaults overwrite anything set before them. Keys the SDK reads only while it enables therefore have no effect on iOS: `KillSwitchUrl`, `DynamicConfigurationEnabled`, `DoPostOnIntervals` and `PostMessageTimeIntervals`; `ManualPostEnabled` does not change interval posting; `PostMessageLevelWiFi` and `PostMessageLevelCellular` apply from the next network change. Unless `KillSwitchEnabled` is `false`, the kill switch is checked at start-up, at the URL built from `PostMessageUrl` (`collectorPost` removed, `switch/<app key>` appended), so the collector must answer there, as the Connect collectors and the E2E interceptor do; without an answer the SDK stops capturing. The pod floor stays `>= 2.1.51`.
- iOS: at start-up the plugin logs one warning that names the keys in ConnectConfig.json that have no effect on iOS (`KillSwitchUrl`, `DynamicConfigurationEnabled`, `DoPostOnIntervals`, `PostMessageTimeIntervals`), so an ignored setting is visible.
- Android: `PluginConnect.connectVersion` and `PluginConnect.connectSessionId` now return the Connect SDK version and the current session id. Before, they always failed with a `MissingPluginException`, because their method names did not match the handler. On phones set to Turkish or Azerbaijani, calls whose method name has a capital I, such as `connectSessionId` and the config-item getters and setters, no longer fail, because the handler now lower-cases method names the same way in every language.
- Screens the AutoLayout config does not rename now keep their route name. Before, an empty `DisplayName` (as in the plugin's default `GlobalScreenSettings`) replaced the route name, so the navigator observer sent screen views with an empty name. On Android the SDK then applied the activity's own settings (`MainActivity` has `ScreenChange: false` in the plugin's default config) and paused capture, dropping taps, gestures and screen views, and the plugin skipped every layout because the empty name never differed from the last page name it logged. On iOS, with an empty global `DisplayName`, those screen views and layouts went out with an empty name. A screen's own entry in the config, such as its masking settings, now applies to it when its `DisplayName` is empty.
- Navigation screen views name the screen shown before as their referrer, and going back logs the layout and LOAD of the screen returned to. Before, `LoggingNavigatorObserver` logged only an UNLOAD when a route was popped, and Android posted the last screen the plugin had logged as the referrer, which after a direct `onScreenview` call was the name sent, not the screen before. A screen's layout and LOAD are no longer held back until the next touch: the plugin waited for a frame that a screen at rest never draws, so a LOAD could be posted with the UNLOAD that ended the visit. Closing a dialog, popup menu, dropdown or bottom sheet also logs the layout and LOAD of the page underneath again. When several routes are popped at once (`popUntil`), only the route left on top is logged, with the screen left as referrer. iOS gets the LOAD on going back and the earlier layout.
- Android: an exception reported with `PluginConnect.tlApplicationCaughtException` is now posted as handled (`unhandled: false`). Before, Android read `handled` by whether the argument was present, not by its value, so every exception the Dart side reported, handled or not, was posted as unhandled. iOS already read the value.
- Gestures now reach the SDK under their own names. Before, the `Connect` widget sent every gesture it saw as a `tap`, so long presses, double taps, swipes and pinches were posted as taps. It now tells them apart from the pointer events and sends `tapHold`, `doubleTap`, `swipe` (with its direction: `left`, `right`, `up` or `down`) and `pinch` (`open` or `close`), with the positions and velocity the SDK reads for swipes and pinches. Android: a gesture that follows another closely, such as the second tap of a double tap, is no longer dropped; the plugin cleared the last pointer event after each gesture, so the next gesture found none and was not posted. Android gesture messages now name the screen they were made on (`touchedOnLogicalPageName`), as the SDK's own gestures do; the plugin left it out. A tap, long press or double tap is now posted at the position of the pointer-up event that ended it, which the Dart side sends with the gesture; before, Android took the last pointer event it had received, which could belong to a later gesture.
- iOS: a screen view logged with `PluginConnect.onScreenview` no longer throws `NSInvalidArgumentException` (`attempt to insert nil object from objects[2]`) and ends the app. That call sends no layout parameters, and the layout the plugin logs after the LOAD got a nil `controls`, whatever the screen name; it now carries an empty `controls` list.
- `PluginConnect.tlApplicationCustomEvent` now takes `Map<String, Object?>` for `customData`, so a value can be a string, finite number, boolean or null; any other value (NaN, infinity, a list or a map) throws a `ConnectException` and nothing is logged. iOS posts numbers and booleans with their JSON types; before, the `Map<String, String?>` parameter made apps send every value as text. Android's custom event takes strings, so Android posts their text, as before. Existing `Map<String, String?>` callers need no change.
- Android: `PluginConnect.logSignal` now posts the maps and lists inside a signal, with their contents. Before, the plugin handed the method channel's maps and lists to the SDK unchanged, and the SDK posts only strings, booleans, numbers and JSON objects or arrays, so every nested value was dropped: a signal of nested values only was posted as `{}`, and an identity logged through `logSignal` lost its `audience`.
- iOS: a tap on a widget under a `Semantics` widget with an `identifier` now names that identifier: the tap's control `id` is the identifier, with `idType` -1, and `accessibility.id` carries it too. Before, every tap posted the path of the `Connect` widget (`/RW/V/RV/MQ/Connect`) with `idType` -4, so all taps looked alike. The innermost identifier under the finger wins. A tap on a widget without one posts as before.
- iOS: navigation screen views now post the referrer the Dart side sends, and every LOAD is posted with its layout. Before, iOS posted `none` as the referrer of every LOAD, and a pushed screen (Showcase, its detail screens, Screen Views) posted no LOAD and no layout: the screenshot of the tap that opened it already showed the new screen, and the plugin skipped a screen view whose screenshot had not changed since the last one. A direct `PluginConnect.onScreenview` call still posts `none` as its referrer. iOS now posts a layout with every LOAD, also when the same page is logged again; Android posts the LOAD but no new layout then.

Improvements:

- Raised the minimum versions so the plugin builds on current Flutter: Flutter 3.44, Dart 3.12, Android minSdk 26 (compileSdk 36), iOS 15.1. Added the sample app `example/connect_sample`.
- Android: the Connect Android SDK is now a version range instead of the fixed 10.4.48: `[11.2.7, 12.0.0)` from Maven Central when `useRelease` is true, `[11.2.10-beta, 12.0.0)` with betas from go-acoustic/Android_Maven when it is false. `Connect.AndroidVersion` in ConnectConfig.json replaces the range; clear an old value such as '10.4.48' to get the range. The Sonatype staging repository is removed, and `connect_cli` no longer rewrites the plugin's build.gradle. Connect Android 11.x ships Java 21 bytecode, so the Android build needs JDK 21 or newer (the plugin still targets Java 17).
- iOS: the plugin podspec now requires the Connect iOS SDK `>= 2.1.51` (AcousticConnect or AcousticConnectDebug by `useRelease`). `Connect.iOSVersion` in ConnectConfig.json adds a second constraint instead of breaking `pod install`; an override below 2.1.51 is rejected (the lowest release `AcousticConnect` that matches is 2.2.2). Removed the stale `HEADER_SEARCH_PATHS` entry and the debug output from the podspec.
- Removed the legacy sample apps `example/gallery`, `example/gallery_app_clean` and `example/navigation_and_routing` with their Firebase files; `example/connect_sample` is the only sample app and is not part of the package published on pub.dev.
- `connect_cli` now writes `minSdkVersion` 26 (was 21) into the app's `android/app/build.gradle` or `build.gradle.kts`, matching the plugin's Android minimum. Apps that an earlier `connect_cli` set to 21 are raised to 26 too; a value of 26 or higher is kept.
- Moved the plugin to `flutter_lints` 6 and removed the analyzer suppressions; `flutter analyze --fatal-infos` is clean.
- Android: `Connect.PushEnabled: true` in ConnectConfig.json selects `io.github.go-acoustic:connect-push-fcm` instead of `connect`, with the same version range, repositories and `AndroidVersion` pin; it brings `connect` and firebase-messaging with it. False or absent keeps `connect` only (after `connect_cli` has synced `true`, set it to false rather than deleting it). With push on, the app manifest gains the FCM service and the POST_NOTIFICATIONS and WAKE_LOCK permissions, and the app needs its own Firebase setup (google-services.json); enable it only together with that setup. iOS is unchanged.
- `example/connect_sample` follows the mobile E2E contract: Identity and Behaviour tabs, the Behaviour hub with Showcase and Verification, the identity-defaults card, contract ids through `Semantics(identifier:)`, the `connectProfile` launch argument (Android intent extra, iOS `-connectProfile`) and a ConnectConfig.json that posts to the E2E collector interceptor.
- `example/connect_sample` Showcase screen: tap counter, note and secret fields, custom event, nested and flat signals, handled exception, dialog, the Showcase detail chain to depth 5, the opaque replay modal, the Gestures button and the capture-control card; Verification gains the custom event and signal cards and the opaque and transparent replay modals. Each control carries its E2E contract id and shows its outcome on its result line.
- `example/connect_sample` adds the E2E Verification checks: Screen Views (the eleven screen-name cases, by navigation and by the direct screenview call, send all, quick visit, re-log, push next, back), Gestures from Showcase (long press, double tap, swipe, pinch, last-gesture line), the focus-events probe, the masked field, the accessibility-masking and masking-rules cards, and capture control. The plugin has no disable/enable, no screenview with a referrer and no null screen name; the capture card and the Screen Views screens say so. The sample's ConnectConfig.json gains the value and id masking rules of the other samples; the id rule does not apply in Flutter, whose MaskIdList matches widget paths, and the masking-rules card says so.
- Android: `PluginConnect.logIdentity(identifierName:, identifierValue:, signalType:, additionalParameters:, url:)` logs an identity through the Connect SDK's identity API and returns whether the SDK accepted it, like `logIdentity` in the React Native plugin. `signalType` defaults to `loggedIn`. Without `additionalParameters`, it sends `loginMethod: email` for `loggedIn` and `registrationMethod: email` for other types, because Connect discards an identity signal without its method attribute. Without `url`, a `url` entry of `additionalParameters` is the url, as in the React Native plugin; without either, the SDK's default url applies. A blank `identifierName`, `identifierValue` or `signalType` throws a `ConnectException` and sends nothing. iOS does not support it yet: there it throws a `ConnectException`.
- Android: added JVM unit tests (Robolectric and Mockito) for the plugin's method-channel handler, run by Gradle's `testDebugUnitTest` through `example/connect_sample`.
- iOS: XCTest unit tests for the plugin's method channel in `example/connect_sample/ios/RunnerTests`: what every method the iOS plugin handles answers, an unknown method, and malformed arguments, and for the logging methods except `gesture` what they hand to the Connect SDK. The Jenkins stage `Test - iOS` runs them on a simulator and publishes the JUnit report.
- A tap on a widget with a `Semantics` `identifier` now also posts a click (type 4) on both platforms: the click's target `id` and `accessibility.id` are the identifier, with event `tlEvent` and `type` set to `click`. On Android the tap's control `id` is now the identifier too, with `idType` -1, as on iOS (and so is that of any other gesture except swipe and pinch that an app sends with `data.accessibility.id` through `onTlGestureEvent`); before, it was the path of the `Connect` widget with `idType` -4. The click comes from each platform's native SDK shape: on iOS its `idType` is -1; on Android the SDK's `logEvent` posts it with `idType` -3 on the Flutter view. Only a `tap` posts a click. A tap on a widget without an identifier posts as before.

Our environment for this release:

- Flutter SDK 3.50.2 (Android and iOS), 3.44.8 (Android)
- Visual Studio Code Version: 1.99.3 (Universal)
- Xcode 27.2
- MacOS 27.2.1
- iOS 15.1 to 26.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 26-36


Known Issues
- Setting iOS version results in `pod install` failure
- Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Text change event not supported yet.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.


## 2.41.22-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes:

- iOS: on a clean build the app's ConnectConfig.json (app key, post URL and the other keys) now reaches the configuration the SDK loads; before, the first build shipped an empty `{}` and the app did not post where configured. The build writes the config into the built `AcousticConnectConfig.bundle` and no longer rewrites the plugin's own `ios/AcousticConnectConfig.json`, so it also works from the read-only pub cache. The unused loose copy of `AcousticConnectConfig.json` in the plugin framework is removed. Without a ConnectConfig.json the plugin defaults apply, as before.
- iOS: the SDK now starts and posts. The plugin enabled it through the Obj-C `ConnectApplicationHelper enableFramework`, which fails on every Connect iOS SDK the podspec allows (`EOCore failed to enable`, nothing posted), because the pods ship no `EOCoreSettings.bundle`. It now takes the steps of the Swift `ConnectSDK.shared.enable(appKey:postURL:push:)` with push off, unless the SDK is already enabled: the SDK's defaults first, then `KillSwitchEnabled`, `KillSwitchMaxNumberOfTries`, `KillSwitchTimeInterval` and `KillSwitchTimeout` from ConnectConfig.json, then enable with its `AppKey` and `PostMessageUrl`. The kill-switch keys apply to the start-up check because they are set between the two steps. The other keys and the plugin's capture settings are set after enable, as the React Native wrapper does, because the defaults overwrite anything set before them. Keys the SDK reads only while it enables therefore have no effect on iOS: `KillSwitchUrl`, `DynamicConfigurationEnabled`, `DoPostOnIntervals` and `PostMessageTimeIntervals`; `ManualPostEnabled` does not change interval posting; `PostMessageLevelWiFi` and `PostMessageLevelCellular` apply from the next network change. Unless `KillSwitchEnabled` is `false`, the kill switch is checked at start-up, at the URL built from `PostMessageUrl` (`collectorPost` removed, `switch/<app key>` appended), so the collector must answer there, as the Connect collectors and the E2E interceptor do; without an answer the SDK stops capturing. The pod floor stays `>= 2.1.51`.
- iOS: at start-up the plugin logs one warning that names the keys in ConnectConfig.json that have no effect on iOS (`KillSwitchUrl`, `DynamicConfigurationEnabled`, `DoPostOnIntervals`, `PostMessageTimeIntervals`), so an ignored setting is visible.
- Android: `PluginConnect.connectVersion` and `PluginConnect.connectSessionId` now return the Connect SDK version and the current session id. Before, they always failed with a `MissingPluginException`, because their method names did not match the handler. On phones set to Turkish or Azerbaijani, calls whose method name has a capital I, such as `connectSessionId` and the config-item getters and setters, no longer fail, because the handler now lower-cases method names the same way in every language.
- Screens the AutoLayout config does not rename now keep their route name. Before, an empty `DisplayName` (as in the plugin's default `GlobalScreenSettings`) replaced the route name, so the navigator observer sent screen views with an empty name. On Android the SDK then applied the activity's own settings (`MainActivity` has `ScreenChange: false` in the plugin's default config) and paused capture, dropping taps, gestures and screen views, and the plugin skipped every layout because the empty name never differed from the last page name it logged. On iOS, with an empty global `DisplayName`, those screen views and layouts went out with an empty name. A screen's own entry in the config, such as its masking settings, now applies to it when its `DisplayName` is empty.
- Navigation screen views name the screen shown before as their referrer, and going back logs the layout and LOAD of the screen returned to. Before, `LoggingNavigatorObserver` logged only an UNLOAD when a route was popped, and Android posted the last screen the plugin had logged as the referrer, which after a direct `onScreenview` call was the name sent, not the screen before. A screen's layout and LOAD are no longer held back until the next touch: the plugin waited for a frame that a screen at rest never draws, so a LOAD could be posted with the UNLOAD that ended the visit. Closing a dialog, popup menu, dropdown or bottom sheet also logs the layout and LOAD of the page underneath again. When several routes are popped at once (`popUntil`), only the route left on top is logged, with the screen left as referrer. iOS gets the LOAD on going back and the earlier layout; it does not post the referrer yet.
- Android: an exception reported with `PluginConnect.tlApplicationCaughtException` is now posted as handled (`unhandled: false`). Before, Android read `handled` by whether the argument was present, not by its value, so every exception the Dart side reported, handled or not, was posted as unhandled. iOS already read the value.
- Gestures now reach the SDK under their own names. Before, the `Connect` widget sent every gesture it saw as a `tap`, so long presses, double taps, swipes and pinches were posted as taps. It now tells them apart from the pointer events and sends `tapHold`, `doubleTap`, `swipe` (with its direction: `left`, `right`, `up` or `down`) and `pinch` (`open` or `close`), with the positions and velocity the SDK reads for swipes and pinches. Android: a gesture that follows another closely, such as the second tap of a double tap, is no longer dropped; the plugin cleared the last pointer event after each gesture, so the next gesture found none and was not posted. Android gesture messages now name the screen they were made on (`touchedOnLogicalPageName`), as the SDK's own gestures do; the plugin left it out. A tap, long press or double tap is now posted at the position of the pointer-up event that ended it, which the Dart side sends with the gesture; before, Android took the last pointer event it had received, which could belong to a later gesture.
- iOS: a screen view logged with `PluginConnect.onScreenview` no longer throws `NSInvalidArgumentException` (`attempt to insert nil object from objects[2]`) and ends the app. That call sends no layout parameters, and the layout the plugin logs after the LOAD got a nil `controls`, whatever the screen name; it now carries an empty `controls` list.
- `PluginConnect.tlApplicationCustomEvent` now takes `Map<String, Object?>` for `customData`, so a value can be a string, finite number, boolean or null; any other value (NaN, infinity, a list or a map) throws a `ConnectException` and nothing is logged. iOS posts numbers and booleans with their JSON types; before, the `Map<String, String?>` parameter made apps send every value as text. Android's custom event takes strings, so Android posts their text, as before. Existing `Map<String, String?>` callers need no change.
- Android: `PluginConnect.logSignal` now posts the maps and lists inside a signal, with their contents. Before, the plugin handed the method channel's maps and lists to the SDK unchanged, and the SDK posts only strings, booleans, numbers and JSON objects or arrays, so every nested value was dropped: a signal of nested values only was posted as `{}`, and an identity logged through `logSignal` lost its `audience`.
- iOS: a tap on a widget under a `Semantics` widget with an `identifier` now names that identifier: the tap's control `id` is the identifier, with `idType` -1, and `accessibility.id` carries it too. Before, every tap posted the path of the `Connect` widget (`/RW/V/RV/MQ/Connect`) with `idType` -4, so all taps looked alike. The innermost identifier under the finger wins. A tap on a widget without one posts as before.

Improvements:

- Raised the minimum versions so the plugin builds on current Flutter: Flutter 3.44, Dart 3.12, Android minSdk 26 (compileSdk 36), iOS 15.1. Added the sample app `example/connect_sample`.
- Android: the Connect Android SDK is now a version range instead of the fixed 10.4.48: `[11.2.7, 12.0.0)` from Maven Central when `useRelease` is true, `[11.2.10-beta, 12.0.0)` with betas from go-acoustic/Android_Maven when it is false. `Connect.AndroidVersion` in ConnectConfig.json replaces the range; clear an old value such as '10.4.48' to get the range. The Sonatype staging repository is removed, and `connect_cli` no longer rewrites the plugin's build.gradle. Connect Android 11.x ships Java 21 bytecode, so the Android build needs JDK 21 or newer (the plugin still targets Java 17).
- iOS: the plugin podspec now requires the Connect iOS SDK `>= 2.1.51` (AcousticConnect or AcousticConnectDebug by `useRelease`). `Connect.iOSVersion` in ConnectConfig.json adds a second constraint instead of breaking `pod install`; an override below 2.1.51 is rejected (the lowest release `AcousticConnect` that matches is 2.2.2). Removed the stale `HEADER_SEARCH_PATHS` entry and the debug output from the podspec.
- Removed the legacy sample apps `example/gallery`, `example/gallery_app_clean` and `example/navigation_and_routing` with their Firebase files; `example/connect_sample` is the only sample app and is not part of the package published on pub.dev.
- `connect_cli` now writes `minSdkVersion` 26 (was 21) into the app's `android/app/build.gradle` or `build.gradle.kts`, matching the plugin's Android minimum. Apps that an earlier `connect_cli` set to 21 are raised to 26 too; a value of 26 or higher is kept.
- Moved the plugin to `flutter_lints` 6 and removed the analyzer suppressions; `flutter analyze --fatal-infos` is clean.
- Android: `Connect.PushEnabled: true` in ConnectConfig.json selects `io.github.go-acoustic:connect-push-fcm` instead of `connect`, with the same version range, repositories and `AndroidVersion` pin; it brings `connect` and firebase-messaging with it. False or absent keeps `connect` only (after `connect_cli` has synced `true`, set it to false rather than deleting it). With push on, the app manifest gains the FCM service and the POST_NOTIFICATIONS and WAKE_LOCK permissions, and the app needs its own Firebase setup (google-services.json); enable it only together with that setup. iOS is unchanged.
- `example/connect_sample` follows the mobile E2E contract: Identity and Behaviour tabs, the Behaviour hub with Showcase and Verification, the identity-defaults card, contract ids through `Semantics(identifier:)`, the `connectProfile` launch argument (Android intent extra, iOS `-connectProfile`) and a ConnectConfig.json that posts to the E2E collector interceptor.
- `example/connect_sample` Showcase screen: tap counter, note and secret fields, custom event, nested and flat signals, handled exception, dialog, the Showcase detail chain to depth 5, the opaque replay modal, the Gestures button and the capture-control card; Verification gains the custom event and signal cards and the opaque and transparent replay modals. Each control carries its E2E contract id and shows its outcome on its result line.
- `example/connect_sample` adds the E2E Verification checks: Screen Views (the eleven screen-name cases, by navigation and by the direct screenview call, send all, quick visit, re-log, push next, back), Gestures from Showcase (long press, double tap, swipe, pinch, last-gesture line), the focus-events probe, the masked field, the accessibility-masking and masking-rules cards, and capture control. The plugin has no disable/enable, no screenview with a referrer and no null screen name; the capture card and the Screen Views screens say so. The sample's ConnectConfig.json gains the value and id masking rules of the other samples; the id rule does not apply in Flutter, whose MaskIdList matches widget paths, and the masking-rules card says so.
- Android: `PluginConnect.logIdentity(identifierName:, identifierValue:, signalType:, additionalParameters:, url:)` logs an identity through the Connect SDK's identity API and returns whether the SDK accepted it, like `logIdentity` in the React Native plugin. `signalType` defaults to `loggedIn`. Without `additionalParameters`, it sends `loginMethod: email` for `loggedIn` and `registrationMethod: email` for other types, because Connect discards an identity signal without its method attribute. Without `url`, a `url` entry of `additionalParameters` is the url, as in the React Native plugin; without either, the SDK's default url applies. A blank `identifierName`, `identifierValue` or `signalType` throws a `ConnectException` and sends nothing. iOS does not support it yet: there it throws a `ConnectException`.
- Android: added JVM unit tests (Robolectric and Mockito) for the plugin's method-channel handler, run by Gradle's `testDebugUnitTest` through `example/connect_sample`.
- iOS: XCTest unit tests for the plugin's method channel in `example/connect_sample/ios/RunnerTests`: what every method the iOS plugin handles answers, an unknown method, and malformed arguments, and for the logging methods except `gesture` and `screenview` what they hand to the Connect SDK. The Jenkins stage `Test - iOS` runs them on a simulator and publishes the JUnit report.
- A tap on a widget with a `Semantics` `identifier` now also posts a click (type 4) on both platforms: the click's target `id` and `accessibility.id` are the identifier, with event `tlEvent` and `type` set to `click`. On Android the tap's control `id` is now the identifier too, with `idType` -1, as on iOS (and so is that of any other gesture except swipe and pinch that an app sends with `data.accessibility.id` through `onTlGestureEvent`); before, it was the path of the `Connect` widget with `idType` -4. The click comes from each platform's native SDK shape: on iOS its `idType` is -1; on Android the SDK's `logEvent` posts it with `idType` -3 on the Flutter view. Only a `tap` posts a click. A tap on a widget without an identifier posts as before.

Our environment for this release:

- Flutter SDK 3.50.2 (Android and iOS), 3.44.8 (Android)
- Visual Studio Code Version: 1.99.3 (Universal)
- Xcode 27.2
- MacOS 27.2.1
- iOS 15.1 to 26.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 26-36


Known Issues
- Setting iOS version results in `pod install` failure
- Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Text change event not supported yet.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.


## 2.41.21-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes:

- iOS: on a clean build the app's ConnectConfig.json (app key, post URL and the other keys) now reaches the configuration the SDK loads; before, the first build shipped an empty `{}` and the app did not post where configured. The build writes the config into the built `AcousticConnectConfig.bundle` and no longer rewrites the plugin's own `ios/AcousticConnectConfig.json`, so it also works from the read-only pub cache. The unused loose copy of `AcousticConnectConfig.json` in the plugin framework is removed. Without a ConnectConfig.json the plugin defaults apply, as before.
- iOS: the SDK now starts and posts. The plugin enabled it through the Obj-C `ConnectApplicationHelper enableFramework`, which fails on every Connect iOS SDK the podspec allows (`EOCore failed to enable`, nothing posted), because the pods ship no `EOCoreSettings.bundle`. It now takes the steps of the Swift `ConnectSDK.shared.enable(appKey:postURL:push:)` with push off, unless the SDK is already enabled: the SDK's defaults first, then `KillSwitchEnabled`, `KillSwitchMaxNumberOfTries`, `KillSwitchTimeInterval` and `KillSwitchTimeout` from ConnectConfig.json, then enable with its `AppKey` and `PostMessageUrl`. The kill-switch keys apply to the start-up check because they are set between the two steps. The other keys and the plugin's capture settings are set after enable, as the React Native wrapper does, because the defaults overwrite anything set before them. Keys the SDK reads only while it enables therefore have no effect on iOS: `KillSwitchUrl`, `DynamicConfigurationEnabled`, `DoPostOnIntervals` and `PostMessageTimeIntervals`; `ManualPostEnabled` does not change interval posting; `PostMessageLevelWiFi` and `PostMessageLevelCellular` apply from the next network change. Unless `KillSwitchEnabled` is `false`, the kill switch is checked at start-up, at the URL built from `PostMessageUrl` (`collectorPost` removed, `switch/<app key>` appended), so the collector must answer there, as the Connect collectors and the E2E interceptor do; without an answer the SDK stops capturing. The pod floor stays `>= 2.1.51`.
- iOS: at start-up the plugin logs one warning that names the keys in ConnectConfig.json that have no effect on iOS (`KillSwitchUrl`, `DynamicConfigurationEnabled`, `DoPostOnIntervals`, `PostMessageTimeIntervals`), so an ignored setting is visible.
- Android: `PluginConnect.connectVersion` and `PluginConnect.connectSessionId` now return the Connect SDK version and the current session id. Before, they always failed with a `MissingPluginException`, because their method names did not match the handler. On phones set to Turkish or Azerbaijani, calls whose method name has a capital I, such as `connectSessionId` and the config-item getters and setters, no longer fail, because the handler now lower-cases method names the same way in every language.
- Screens the AutoLayout config does not rename now keep their route name. Before, an empty `DisplayName` (as in the plugin's default `GlobalScreenSettings`) replaced the route name, so the navigator observer sent screen views with an empty name. On Android the SDK then applied the activity's own settings (`MainActivity` has `ScreenChange: false` in the plugin's default config) and paused capture, dropping taps, gestures and screen views, and the plugin skipped every layout because the empty name never differed from the last page name it logged. On iOS, with an empty global `DisplayName`, those screen views and layouts went out with an empty name. A screen's own entry in the config, such as its masking settings, now applies to it when its `DisplayName` is empty.
- Navigation screen views name the screen shown before as their referrer, and going back logs the layout and LOAD of the screen returned to. Before, `LoggingNavigatorObserver` logged only an UNLOAD when a route was popped, and Android posted the last screen the plugin had logged as the referrer, which after a direct `onScreenview` call was the name sent, not the screen before. A screen's layout and LOAD are no longer held back until the next touch: the plugin waited for a frame that a screen at rest never draws, so a LOAD could be posted with the UNLOAD that ended the visit. Closing a dialog, popup menu, dropdown or bottom sheet also logs the layout and LOAD of the page underneath again. When several routes are popped at once (`popUntil`), only the route left on top is logged, with the screen left as referrer. iOS gets the LOAD on going back and the earlier layout; it does not post the referrer yet.
- Android: an exception reported with `PluginConnect.tlApplicationCaughtException` is now posted as handled (`unhandled: false`). Before, Android read `handled` by whether the argument was present, not by its value, so every exception the Dart side reported, handled or not, was posted as unhandled. iOS already read the value.
- Gestures now reach the SDK under their own names. Before, the `Connect` widget sent every gesture it saw as a `tap`, so long presses, double taps, swipes and pinches were posted as taps. It now tells them apart from the pointer events and sends `tapHold`, `doubleTap`, `swipe` (with its direction: `left`, `right`, `up` or `down`) and `pinch` (`open` or `close`), with the positions and velocity the SDK reads for swipes and pinches. Android: a gesture that follows another closely, such as the second tap of a double tap, is no longer dropped; the plugin cleared the last pointer event after each gesture, so the next gesture found none and was not posted. Android gesture messages now name the screen they were made on (`touchedOnLogicalPageName`), as the SDK's own gestures do; the plugin left it out. A tap, long press or double tap is now posted at the position of the pointer-up event that ended it, which the Dart side sends with the gesture; before, Android took the last pointer event it had received, which could belong to a later gesture.
- iOS: a screen view logged with `PluginConnect.onScreenview` no longer throws `NSInvalidArgumentException` (`attempt to insert nil object from objects[2]`) and ends the app. That call sends no layout parameters, and the layout the plugin logs after the LOAD got a nil `controls`, whatever the screen name; it now carries an empty `controls` list.
- `PluginConnect.tlApplicationCustomEvent` now takes `Map<String, Object?>` for `customData`, so a value can be a string, finite number, boolean or null; any other value (NaN, infinity, a list or a map) throws a `ConnectException` and nothing is logged. iOS posts numbers and booleans with their JSON types; before, the `Map<String, String?>` parameter made apps send every value as text. Android's custom event takes strings, so Android posts their text, as before. Existing `Map<String, String?>` callers need no change.
- Android: `PluginConnect.logSignal` now posts the maps and lists inside a signal, with their contents. Before, the plugin handed the method channel's maps and lists to the SDK unchanged, and the SDK posts only strings, booleans, numbers and JSON objects or arrays, so every nested value was dropped: a signal of nested values only was posted as `{}`, and an identity logged through `logSignal` lost its `audience`.

Improvements:

- Raised the minimum versions so the plugin builds on current Flutter: Flutter 3.44, Dart 3.12, Android minSdk 26 (compileSdk 36), iOS 15.1. Added the sample app `example/connect_sample`.
- Android: the Connect Android SDK is now a version range instead of the fixed 10.4.48: `[11.2.7, 12.0.0)` from Maven Central when `useRelease` is true, `[11.2.10-beta, 12.0.0)` with betas from go-acoustic/Android_Maven when it is false. `Connect.AndroidVersion` in ConnectConfig.json replaces the range; clear an old value such as '10.4.48' to get the range. The Sonatype staging repository is removed, and `connect_cli` no longer rewrites the plugin's build.gradle. Connect Android 11.x ships Java 21 bytecode, so the Android build needs JDK 21 or newer (the plugin still targets Java 17).
- iOS: the plugin podspec now requires the Connect iOS SDK `>= 2.1.51` (AcousticConnect or AcousticConnectDebug by `useRelease`). `Connect.iOSVersion` in ConnectConfig.json adds a second constraint instead of breaking `pod install`; an override below 2.1.51 is rejected (the lowest release `AcousticConnect` that matches is 2.2.2). Removed the stale `HEADER_SEARCH_PATHS` entry and the debug output from the podspec.
- Removed the legacy sample apps `example/gallery`, `example/gallery_app_clean` and `example/navigation_and_routing` with their Firebase files; `example/connect_sample` is the only sample app and is not part of the package published on pub.dev.
- `connect_cli` now writes `minSdkVersion` 26 (was 21) into the app's `android/app/build.gradle` or `build.gradle.kts`, matching the plugin's Android minimum. Apps that an earlier `connect_cli` set to 21 are raised to 26 too; a value of 26 or higher is kept.
- Moved the plugin to `flutter_lints` 6 and removed the analyzer suppressions; `flutter analyze --fatal-infos` is clean.
- Android: `Connect.PushEnabled: true` in ConnectConfig.json selects `io.github.go-acoustic:connect-push-fcm` instead of `connect`, with the same version range, repositories and `AndroidVersion` pin; it brings `connect` and firebase-messaging with it. False or absent keeps `connect` only (after `connect_cli` has synced `true`, set it to false rather than deleting it). With push on, the app manifest gains the FCM service and the POST_NOTIFICATIONS and WAKE_LOCK permissions, and the app needs its own Firebase setup (google-services.json); enable it only together with that setup. iOS is unchanged.
- `example/connect_sample` follows the mobile E2E contract: Identity and Behaviour tabs, the Behaviour hub with Showcase and Verification, the identity-defaults card, contract ids through `Semantics(identifier:)`, the `connectProfile` launch argument (Android intent extra, iOS `-connectProfile`) and a ConnectConfig.json that posts to the E2E collector interceptor.
- `example/connect_sample` Showcase screen: tap counter, note and secret fields, custom event, nested and flat signals, handled exception, dialog, the Showcase detail chain to depth 5, the opaque replay modal, the Gestures button and the capture-control card; Verification gains the custom event and signal cards and the opaque and transparent replay modals. Each control carries its E2E contract id and shows its outcome on its result line.
- `example/connect_sample` adds the E2E Verification checks: Screen Views (the eleven screen-name cases, by navigation and by the direct screenview call, send all, quick visit, re-log, push next, back), Gestures from Showcase (long press, double tap, swipe, pinch, last-gesture line), the focus-events probe, the masked field, the accessibility-masking and masking-rules cards, and capture control. The plugin has no disable/enable, no screenview with a referrer and no null screen name; the capture card and the Screen Views screens say so. The sample's ConnectConfig.json gains the value and id masking rules of the other samples; the id rule does not apply in Flutter, whose MaskIdList matches widget paths, and the masking-rules card says so.
- Android: `PluginConnect.logIdentity(identifierName:, identifierValue:, signalType:, additionalParameters:, url:)` logs an identity through the Connect SDK's identity API and returns whether the SDK accepted it, like `logIdentity` in the React Native plugin. `signalType` defaults to `loggedIn`. Without `additionalParameters`, it sends `loginMethod: email` for `loggedIn` and `registrationMethod: email` for other types, because Connect discards an identity signal without its method attribute. Without `url`, a `url` entry of `additionalParameters` is the url, as in the React Native plugin; without either, the SDK's default url applies. A blank `identifierName`, `identifierValue` or `signalType` throws a `ConnectException` and sends nothing. iOS does not support it yet: there it throws a `ConnectException`.
- Android: added JVM unit tests (Robolectric and Mockito) for the plugin's method-channel handler, run by Gradle's `testDebugUnitTest` through `example/connect_sample`.
- iOS: XCTest unit tests for the plugin's method channel in `example/connect_sample/ios/RunnerTests`: what every method the iOS plugin handles answers, an unknown method, and malformed arguments, and for the logging methods except `gesture` and `screenview` what they hand to the Connect SDK. The Jenkins stage `Test - iOS` runs them on a simulator and publishes the JUnit report.

Our environment for this release:

- Flutter SDK 3.50.2 (Android and iOS), 3.44.8 (Android)
- Visual Studio Code Version: 1.99.3 (Universal)
- Xcode 27.2
- MacOS 27.2.1
- iOS 15.1 to 26.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 26-36


Known Issues
- Setting iOS version results in `pod install` failure
- Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Text change event not supported yet.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.


## 2.41.20-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes:

- iOS: on a clean build the app's ConnectConfig.json (app key, post URL and the other keys) now reaches the configuration the SDK loads; before, the first build shipped an empty `{}` and the app did not post where configured. The build writes the config into the built `AcousticConnectConfig.bundle` and no longer rewrites the plugin's own `ios/AcousticConnectConfig.json`, so it also works from the read-only pub cache. The unused loose copy of `AcousticConnectConfig.json` in the plugin framework is removed. Without a ConnectConfig.json the plugin defaults apply, as before.
- iOS: the SDK now starts and posts. The plugin enabled it through the Obj-C `ConnectApplicationHelper enableFramework`, which fails on every Connect iOS SDK the podspec allows (`EOCore failed to enable`, nothing posted), because the pods ship no `EOCoreSettings.bundle`. It now takes the steps of the Swift `ConnectSDK.shared.enable(appKey:postURL:push:)` with push off, unless the SDK is already enabled: the SDK's defaults first, then `KillSwitchEnabled`, `KillSwitchMaxNumberOfTries`, `KillSwitchTimeInterval` and `KillSwitchTimeout` from ConnectConfig.json, then enable with its `AppKey` and `PostMessageUrl`. The kill-switch keys apply to the start-up check because they are set between the two steps. The other keys and the plugin's capture settings are set after enable, as the React Native wrapper does, because the defaults overwrite anything set before them. Keys the SDK reads only while it enables therefore have no effect on iOS: `KillSwitchUrl`, `DynamicConfigurationEnabled`, `DoPostOnIntervals` and `PostMessageTimeIntervals`; `ManualPostEnabled` does not change interval posting; `PostMessageLevelWiFi` and `PostMessageLevelCellular` apply from the next network change. Unless `KillSwitchEnabled` is `false`, the kill switch is checked at start-up, at the URL built from `PostMessageUrl` (`collectorPost` removed, `switch/<app key>` appended), so the collector must answer there, as the Connect collectors and the E2E interceptor do; without an answer the SDK stops capturing. The pod floor stays `>= 2.1.51`.
- iOS: at start-up the plugin logs one warning that names the keys in ConnectConfig.json that have no effect on iOS (`KillSwitchUrl`, `DynamicConfigurationEnabled`, `DoPostOnIntervals`, `PostMessageTimeIntervals`), so an ignored setting is visible.
- Android: `PluginConnect.connectVersion` and `PluginConnect.connectSessionId` now return the Connect SDK version and the current session id. Before, they always failed with a `MissingPluginException`, because their method names did not match the handler. On phones set to Turkish or Azerbaijani, calls whose method name has a capital I, such as `connectSessionId` and the config-item getters and setters, no longer fail, because the handler now lower-cases method names the same way in every language.
- Screens the AutoLayout config does not rename now keep their route name. Before, an empty `DisplayName` (as in the plugin's default `GlobalScreenSettings`) replaced the route name, so the navigator observer sent screen views with an empty name. On Android the SDK then applied the activity's own settings (`MainActivity` has `ScreenChange: false` in the plugin's default config) and paused capture, dropping taps, gestures and screen views, and the plugin skipped every layout because the empty name never differed from the last page name it logged. On iOS, with an empty global `DisplayName`, those screen views and layouts went out with an empty name. A screen's own entry in the config, such as its masking settings, now applies to it when its `DisplayName` is empty.
- Navigation screen views name the screen shown before as their referrer, and going back logs the layout and LOAD of the screen returned to. Before, `LoggingNavigatorObserver` logged only an UNLOAD when a route was popped, and Android posted the last screen the plugin had logged as the referrer, which after a direct `onScreenview` call was the name sent, not the screen before. A screen's layout and LOAD are no longer held back until the next touch: the plugin waited for a frame that a screen at rest never draws, so a LOAD could be posted with the UNLOAD that ended the visit. Closing a dialog, popup menu, dropdown or bottom sheet also logs the layout and LOAD of the page underneath again. When several routes are popped at once (`popUntil`), only the route left on top is logged, with the screen left as referrer. iOS gets the LOAD on going back and the earlier layout; it does not post the referrer yet.
- Android: an exception reported with `PluginConnect.tlApplicationCaughtException` is now posted as handled (`unhandled: false`). Before, Android read `handled` by whether the argument was present, not by its value, so every exception the Dart side reported, handled or not, was posted as unhandled. iOS already read the value.
- Gestures now reach the SDK under their own names. Before, the `Connect` widget sent every gesture it saw as a `tap`, so long presses, double taps, swipes and pinches were posted as taps. It now tells them apart from the pointer events and sends `tapHold`, `doubleTap`, `swipe` (with its direction: `left`, `right`, `up` or `down`) and `pinch` (`open` or `close`), with the positions and velocity the SDK reads for swipes and pinches. Android: a gesture that follows another closely, such as the second tap of a double tap, is no longer dropped; the plugin cleared the last pointer event after each gesture, so the next gesture found none and was not posted. Android gesture messages now name the screen they were made on (`touchedOnLogicalPageName`), as the SDK's own gestures do; the plugin left it out. A tap, long press or double tap is now posted at the position of the pointer-up event that ended it, which the Dart side sends with the gesture; before, Android took the last pointer event it had received, which could belong to a later gesture.
- iOS: a screen view logged with `PluginConnect.onScreenview` no longer throws `NSInvalidArgumentException` (`attempt to insert nil object from objects[2]`) and ends the app. That call sends no layout parameters, and the layout the plugin logs after the LOAD got a nil `controls`, whatever the screen name; it now carries an empty `controls` list.
- `PluginConnect.tlApplicationCustomEvent` now takes `Map<String, Object?>` for `customData`, so a value can be a string, finite number, boolean or null; any other value (NaN, infinity, a list or a map) throws a `ConnectException` and nothing is logged. iOS posts numbers and booleans with their JSON types; before, the `Map<String, String?>` parameter made apps send every value as text. Android's custom event takes strings, so Android posts their text, as before. Existing `Map<String, String?>` callers need no change.

Improvements:

- Raised the minimum versions so the plugin builds on current Flutter: Flutter 3.44, Dart 3.12, Android minSdk 26 (compileSdk 36), iOS 15.1. Added the sample app `example/connect_sample`.
- Android: the Connect Android SDK is now a version range instead of the fixed 10.4.48: `[11.2.7, 12.0.0)` from Maven Central when `useRelease` is true, `[11.2.10-beta, 12.0.0)` with betas from go-acoustic/Android_Maven when it is false. `Connect.AndroidVersion` in ConnectConfig.json replaces the range; clear an old value such as '10.4.48' to get the range. The Sonatype staging repository is removed, and `connect_cli` no longer rewrites the plugin's build.gradle. Connect Android 11.x ships Java 21 bytecode, so the Android build needs JDK 21 or newer (the plugin still targets Java 17).
- iOS: the plugin podspec now requires the Connect iOS SDK `>= 2.1.51` (AcousticConnect or AcousticConnectDebug by `useRelease`). `Connect.iOSVersion` in ConnectConfig.json adds a second constraint instead of breaking `pod install`; an override below 2.1.51 is rejected (the lowest release `AcousticConnect` that matches is 2.2.2). Removed the stale `HEADER_SEARCH_PATHS` entry and the debug output from the podspec.
- Removed the legacy sample apps `example/gallery`, `example/gallery_app_clean` and `example/navigation_and_routing` with their Firebase files; `example/connect_sample` is the only sample app and is not part of the package published on pub.dev.
- `connect_cli` now writes `minSdkVersion` 26 (was 21) into the app's `android/app/build.gradle` or `build.gradle.kts`, matching the plugin's Android minimum. Apps that an earlier `connect_cli` set to 21 are raised to 26 too; a value of 26 or higher is kept.
- Moved the plugin to `flutter_lints` 6 and removed the analyzer suppressions; `flutter analyze --fatal-infos` is clean.
- Android: `Connect.PushEnabled: true` in ConnectConfig.json selects `io.github.go-acoustic:connect-push-fcm` instead of `connect`, with the same version range, repositories and `AndroidVersion` pin; it brings `connect` and firebase-messaging with it. False or absent keeps `connect` only (after `connect_cli` has synced `true`, set it to false rather than deleting it). With push on, the app manifest gains the FCM service and the POST_NOTIFICATIONS and WAKE_LOCK permissions, and the app needs its own Firebase setup (google-services.json); enable it only together with that setup. iOS is unchanged.
- `example/connect_sample` follows the mobile E2E contract: Identity and Behaviour tabs, the Behaviour hub with Showcase and Verification, the identity-defaults card, contract ids through `Semantics(identifier:)`, the `connectProfile` launch argument (Android intent extra, iOS `-connectProfile`) and a ConnectConfig.json that posts to the E2E collector interceptor.
- `example/connect_sample` Showcase screen: tap counter, note and secret fields, custom event, nested and flat signals, handled exception, dialog, the Showcase detail chain to depth 5, the opaque replay modal, the Gestures button and the capture-control card; Verification gains the custom event and signal cards and the opaque and transparent replay modals. Each control carries its E2E contract id and shows its outcome on its result line.
- `example/connect_sample` adds the E2E Verification checks: Screen Views (the eleven screen-name cases, by navigation and by the direct screenview call, send all, quick visit, re-log, push next, back), Gestures from Showcase (long press, double tap, swipe, pinch, last-gesture line), the focus-events probe, the masked field, the accessibility-masking and masking-rules cards, and capture control. The plugin has no disable/enable, no screenview with a referrer and no null screen name; the capture card and the Screen Views screens say so. The sample's ConnectConfig.json gains the value and id masking rules of the other samples; the id rule does not apply in Flutter, whose MaskIdList matches widget paths, and the masking-rules card says so.
- Android: `PluginConnect.logIdentity(identifierName:, identifierValue:, signalType:, additionalParameters:, url:)` logs an identity through the Connect SDK's identity API and returns whether the SDK accepted it, like `logIdentity` in the React Native plugin. `signalType` defaults to `loggedIn`. Without `additionalParameters`, it sends `loginMethod: email` for `loggedIn` and `registrationMethod: email` for other types, because Connect discards an identity signal without its method attribute. Without `url`, a `url` entry of `additionalParameters` is the url, as in the React Native plugin; without either, the SDK's default url applies. A blank `identifierName`, `identifierValue` or `signalType` throws a `ConnectException` and sends nothing. iOS does not support it yet: there it throws a `ConnectException`.
- Android: added JVM unit tests (Robolectric and Mockito) for the plugin's method-channel handler, run by Gradle's `testDebugUnitTest` through `example/connect_sample`.
- iOS: XCTest unit tests for the plugin's method channel in `example/connect_sample/ios/RunnerTests`: what every method the iOS plugin handles answers, an unknown method, and malformed arguments, and for the logging methods except `gesture` and `screenview` what they hand to the Connect SDK. The Jenkins stage `Test - iOS` runs them on a simulator and publishes the JUnit report.

Our environment for this release:

- Flutter SDK 3.50.2 (Android and iOS), 3.44.8 (Android)
- Visual Studio Code Version: 1.99.3 (Universal)
- Xcode 27.2
- MacOS 27.2.1
- iOS 15.1 to 26.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 26-36


Known Issues
- Setting iOS version results in `pod install` failure
- Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Text change event not supported yet.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.


## 2.41.19-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes:

- iOS: on a clean build the app's ConnectConfig.json (app key, post URL and the other keys) now reaches the configuration the SDK loads; before, the first build shipped an empty `{}` and the app did not post where configured. The build writes the config into the built `AcousticConnectConfig.bundle` and no longer rewrites the plugin's own `ios/AcousticConnectConfig.json`, so it also works from the read-only pub cache. The unused loose copy of `AcousticConnectConfig.json` in the plugin framework is removed. Without a ConnectConfig.json the plugin defaults apply, as before.
- iOS: the SDK now starts and posts. The plugin enabled it through the Obj-C `ConnectApplicationHelper enableFramework`, which fails on every Connect iOS SDK the podspec allows (`EOCore failed to enable`, nothing posted), because the pods ship no `EOCoreSettings.bundle`. It now takes the steps of the Swift `ConnectSDK.shared.enable(appKey:postURL:push:)` with push off, unless the SDK is already enabled: the SDK's defaults first, then `KillSwitchEnabled`, `KillSwitchMaxNumberOfTries`, `KillSwitchTimeInterval` and `KillSwitchTimeout` from ConnectConfig.json, then enable with its `AppKey` and `PostMessageUrl`. The kill-switch keys apply to the start-up check because they are set between the two steps. The other keys and the plugin's capture settings are set after enable, as the React Native wrapper does, because the defaults overwrite anything set before them. Keys the SDK reads only while it enables therefore have no effect on iOS: `KillSwitchUrl`, `DynamicConfigurationEnabled`, `DoPostOnIntervals` and `PostMessageTimeIntervals`; `ManualPostEnabled` does not change interval posting; `PostMessageLevelWiFi` and `PostMessageLevelCellular` apply from the next network change. Unless `KillSwitchEnabled` is `false`, the kill switch is checked at start-up, at the URL built from `PostMessageUrl` (`collectorPost` removed, `switch/<app key>` appended), so the collector must answer there, as the Connect collectors and the E2E interceptor do; without an answer the SDK stops capturing. The pod floor stays `>= 2.1.51`.
- iOS: at start-up the plugin logs one warning that names the keys in ConnectConfig.json that have no effect on iOS (`KillSwitchUrl`, `DynamicConfigurationEnabled`, `DoPostOnIntervals`, `PostMessageTimeIntervals`), so an ignored setting is visible.
- Android: `PluginConnect.connectVersion` and `PluginConnect.connectSessionId` now return the Connect SDK version and the current session id. Before, they always failed with a `MissingPluginException`, because their method names did not match the handler. On phones set to Turkish or Azerbaijani, calls whose method name has a capital I, such as `connectSessionId` and the config-item getters and setters, no longer fail, because the handler now lower-cases method names the same way in every language.
- Screens the AutoLayout config does not rename now keep their route name. Before, an empty `DisplayName` (as in the plugin's default `GlobalScreenSettings`) replaced the route name, so the navigator observer sent screen views with an empty name. On Android the SDK then applied the activity's own settings (`MainActivity` has `ScreenChange: false` in the plugin's default config) and paused capture, dropping taps, gestures and screen views, and the plugin skipped every layout because the empty name never differed from the last page name it logged. On iOS, with an empty global `DisplayName`, those screen views and layouts went out with an empty name. A screen's own entry in the config, such as its masking settings, now applies to it when its `DisplayName` is empty.
- Navigation screen views name the screen shown before as their referrer, and going back logs the layout and LOAD of the screen returned to. Before, `LoggingNavigatorObserver` logged only an UNLOAD when a route was popped, and Android posted the last screen the plugin had logged as the referrer, which after a direct `onScreenview` call was the name sent, not the screen before. A screen's layout and LOAD are no longer held back until the next touch: the plugin waited for a frame that a screen at rest never draws, so a LOAD could be posted with the UNLOAD that ended the visit. Closing a dialog, popup menu, dropdown or bottom sheet also logs the layout and LOAD of the page underneath again. When several routes are popped at once (`popUntil`), only the route left on top is logged, with the screen left as referrer. iOS gets the LOAD on going back and the earlier layout; it does not post the referrer yet.
- Android: an exception reported with `PluginConnect.tlApplicationCaughtException` is now posted as handled (`unhandled: false`). Before, Android read `handled` by whether the argument was present, not by its value, so every exception the Dart side reported, handled or not, was posted as unhandled. iOS already read the value.
- Gestures now reach the SDK under their own names. Before, the `Connect` widget sent every gesture it saw as a `tap`, so long presses, double taps, swipes and pinches were posted as taps. It now tells them apart from the pointer events and sends `tapHold`, `doubleTap`, `swipe` (with its direction: `left`, `right`, `up` or `down`) and `pinch` (`open` or `close`), with the positions and velocity the SDK reads for swipes and pinches. Android: a gesture that follows another closely, such as the second tap of a double tap, is no longer dropped; the plugin cleared the last pointer event after each gesture, so the next gesture found none and was not posted. Android gesture messages now name the screen they were made on (`touchedOnLogicalPageName`), as the SDK's own gestures do; the plugin left it out. A tap, long press or double tap is now posted at the position of the pointer-up event that ended it, which the Dart side sends with the gesture; before, Android took the last pointer event it had received, which could belong to a later gesture.
- iOS: a screen view logged with `PluginConnect.onScreenview` no longer throws `NSInvalidArgumentException` (`attempt to insert nil object from objects[2]`) and ends the app. That call sends no layout parameters, and the layout the plugin logs after the LOAD got a nil `controls`, whatever the screen name; it now carries an empty `controls` list.

Improvements:

- Raised the minimum versions so the plugin builds on current Flutter: Flutter 3.44, Dart 3.12, Android minSdk 26 (compileSdk 36), iOS 15.1. Added the sample app `example/connect_sample`.
- Android: the Connect Android SDK is now a version range instead of the fixed 10.4.48: `[11.2.7, 12.0.0)` from Maven Central when `useRelease` is true, `[11.2.10-beta, 12.0.0)` with betas from go-acoustic/Android_Maven when it is false. `Connect.AndroidVersion` in ConnectConfig.json replaces the range; clear an old value such as '10.4.48' to get the range. The Sonatype staging repository is removed, and `connect_cli` no longer rewrites the plugin's build.gradle. Connect Android 11.x ships Java 21 bytecode, so the Android build needs JDK 21 or newer (the plugin still targets Java 17).
- iOS: the plugin podspec now requires the Connect iOS SDK `>= 2.1.51` (AcousticConnect or AcousticConnectDebug by `useRelease`). `Connect.iOSVersion` in ConnectConfig.json adds a second constraint instead of breaking `pod install`; an override below 2.1.51 is rejected (the lowest release `AcousticConnect` that matches is 2.2.2). Removed the stale `HEADER_SEARCH_PATHS` entry and the debug output from the podspec.
- Removed the legacy sample apps `example/gallery`, `example/gallery_app_clean` and `example/navigation_and_routing` with their Firebase files; `example/connect_sample` is the only sample app and is not part of the package published on pub.dev.
- `connect_cli` now writes `minSdkVersion` 26 (was 21) into the app's `android/app/build.gradle` or `build.gradle.kts`, matching the plugin's Android minimum. Apps that an earlier `connect_cli` set to 21 are raised to 26 too; a value of 26 or higher is kept.
- Moved the plugin to `flutter_lints` 6 and removed the analyzer suppressions; `flutter analyze --fatal-infos` is clean.
- Android: `Connect.PushEnabled: true` in ConnectConfig.json selects `io.github.go-acoustic:connect-push-fcm` instead of `connect`, with the same version range, repositories and `AndroidVersion` pin; it brings `connect` and firebase-messaging with it. False or absent keeps `connect` only (after `connect_cli` has synced `true`, set it to false rather than deleting it). With push on, the app manifest gains the FCM service and the POST_NOTIFICATIONS and WAKE_LOCK permissions, and the app needs its own Firebase setup (google-services.json); enable it only together with that setup. iOS is unchanged.
- `example/connect_sample` follows the mobile E2E contract: Identity and Behaviour tabs, the Behaviour hub with Showcase and Verification, the identity-defaults card, contract ids through `Semantics(identifier:)`, the `connectProfile` launch argument (Android intent extra, iOS `-connectProfile`) and a ConnectConfig.json that posts to the E2E collector interceptor.
- `example/connect_sample` Showcase screen: tap counter, note and secret fields, custom event, nested and flat signals, handled exception, dialog, the Showcase detail chain to depth 5, the opaque replay modal, the Gestures button and the capture-control card; Verification gains the custom event and signal cards and the opaque and transparent replay modals. Each control carries its E2E contract id and shows its outcome on its result line.
- `example/connect_sample` adds the E2E Verification checks: Screen Views (the eleven screen-name cases, by navigation and by the direct screenview call, send all, quick visit, re-log, push next, back), Gestures from Showcase (long press, double tap, swipe, pinch, last-gesture line), the focus-events probe, the masked field, the accessibility-masking and masking-rules cards, and capture control. The plugin has no disable/enable, no screenview with a referrer and no null screen name; the capture card and the Screen Views screens say so. The sample's ConnectConfig.json gains the value and id masking rules of the other samples; the id rule does not apply in Flutter, whose MaskIdList matches widget paths, and the masking-rules card says so.
- Android: `PluginConnect.logIdentity(identifierName:, identifierValue:, signalType:, additionalParameters:, url:)` logs an identity through the Connect SDK's identity API and returns whether the SDK accepted it, like `logIdentity` in the React Native plugin. `signalType` defaults to `loggedIn`. Without `additionalParameters`, it sends `loginMethod: email` for `loggedIn` and `registrationMethod: email` for other types, because Connect discards an identity signal without its method attribute. Without `url`, a `url` entry of `additionalParameters` is the url, as in the React Native plugin; without either, the SDK's default url applies. A blank `identifierName`, `identifierValue` or `signalType` throws a `ConnectException` and sends nothing. iOS does not support it yet: there it throws a `ConnectException`.
- Android: added JVM unit tests (Robolectric and Mockito) for the plugin's method-channel handler, run by Gradle's `testDebugUnitTest` through `example/connect_sample`.
- iOS: XCTest unit tests for the plugin's method channel in `example/connect_sample/ios/RunnerTests`: what every method the iOS plugin handles answers, an unknown method, and malformed arguments, and for the logging methods except `gesture` and `screenview` what they hand to the Connect SDK. The Jenkins stage `Test - iOS` runs them on a simulator and publishes the JUnit report.

Our environment for this release:

- Flutter SDK 3.50.2 (Android and iOS), 3.44.8 (Android)
- Visual Studio Code Version: 1.99.3 (Universal)
- Xcode 27.2
- MacOS 27.2.1
- iOS 15.1 to 26.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 26-36


Known Issues
- Setting iOS version results in `pod install` failure
- Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Text change event not supported yet.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.


## 2.41.18-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes:

- iOS: on a clean build the app's ConnectConfig.json (app key, post URL and the other keys) now reaches the configuration the SDK loads; before, the first build shipped an empty `{}` and the app did not post where configured. The build writes the config into the built `AcousticConnectConfig.bundle` and no longer rewrites the plugin's own `ios/AcousticConnectConfig.json`, so it also works from the read-only pub cache. The unused loose copy of `AcousticConnectConfig.json` in the plugin framework is removed. Without a ConnectConfig.json the plugin defaults apply, as before.
- iOS: the SDK now starts and posts. The plugin enabled it through the Obj-C `ConnectApplicationHelper enableFramework`, which fails on every Connect iOS SDK the podspec allows (`EOCore failed to enable`, nothing posted), because the pods ship no `EOCoreSettings.bundle`. It now takes the steps of the Swift `ConnectSDK.shared.enable(appKey:postURL:push:)` with push off, unless the SDK is already enabled: the SDK's defaults first, then `KillSwitchEnabled`, `KillSwitchMaxNumberOfTries`, `KillSwitchTimeInterval` and `KillSwitchTimeout` from ConnectConfig.json, then enable with its `AppKey` and `PostMessageUrl`. The kill-switch keys apply to the start-up check because they are set between the two steps. The other keys and the plugin's capture settings are set after enable, as the React Native wrapper does, because the defaults overwrite anything set before them. Keys the SDK reads only while it enables therefore have no effect on iOS: `KillSwitchUrl`, `DynamicConfigurationEnabled`, `DoPostOnIntervals` and `PostMessageTimeIntervals`; `ManualPostEnabled` does not change interval posting; `PostMessageLevelWiFi` and `PostMessageLevelCellular` apply from the next network change. Unless `KillSwitchEnabled` is `false`, the kill switch is checked at start-up, at the URL built from `PostMessageUrl` (`collectorPost` removed, `switch/<app key>` appended), so the collector must answer there, as the Connect collectors and the E2E interceptor do; without an answer the SDK stops capturing. The pod floor stays `>= 2.1.51`.
- iOS: at start-up the plugin logs one warning that names the keys in ConnectConfig.json that have no effect on iOS (`KillSwitchUrl`, `DynamicConfigurationEnabled`, `DoPostOnIntervals`, `PostMessageTimeIntervals`), so an ignored setting is visible.
- Android: `PluginConnect.connectVersion` and `PluginConnect.connectSessionId` now return the Connect SDK version and the current session id. Before, they always failed with a `MissingPluginException`, because their method names did not match the handler. On phones set to Turkish or Azerbaijani, calls whose method name has a capital I, such as `connectSessionId` and the config-item getters and setters, no longer fail, because the handler now lower-cases method names the same way in every language.
- Screens the AutoLayout config does not rename now keep their route name. Before, an empty `DisplayName` (as in the plugin's default `GlobalScreenSettings`) replaced the route name, so the navigator observer sent screen views with an empty name. On Android the SDK then applied the activity's own settings (`MainActivity` has `ScreenChange: false` in the plugin's default config) and paused capture, dropping taps, gestures and screen views, and the plugin skipped every layout because the empty name never differed from the last page name it logged. On iOS, with an empty global `DisplayName`, those screen views and layouts went out with an empty name. A screen's own entry in the config, such as its masking settings, now applies to it when its `DisplayName` is empty.
- Navigation screen views name the screen shown before as their referrer, and going back logs the layout and LOAD of the screen returned to. Before, `LoggingNavigatorObserver` logged only an UNLOAD when a route was popped, and Android posted the last screen the plugin had logged as the referrer, which after a direct `onScreenview` call was the name sent, not the screen before. A screen's layout and LOAD are no longer held back until the next touch: the plugin waited for a frame that a screen at rest never draws, so a LOAD could be posted with the UNLOAD that ended the visit. Closing a dialog, popup menu, dropdown or bottom sheet also logs the layout and LOAD of the page underneath again. When several routes are popped at once (`popUntil`), only the route left on top is logged, with the screen left as referrer. iOS gets the LOAD on going back and the earlier layout; it does not post the referrer yet.
- Android: an exception reported with `PluginConnect.tlApplicationCaughtException` is now posted as handled (`unhandled: false`). Before, Android read `handled` by whether the argument was present, not by its value, so every exception the Dart side reported, handled or not, was posted as unhandled. iOS already read the value.
- Gestures now reach the SDK under their own names. Before, the `Connect` widget sent every gesture it saw as a `tap`, so long presses, double taps, swipes and pinches were posted as taps. It now tells them apart from the pointer events and sends `tapHold`, `doubleTap`, `swipe` (with its direction: `left`, `right`, `up` or `down`) and `pinch` (`open` or `close`), with the positions and velocity the SDK reads for swipes and pinches. Android: a gesture that follows another closely, such as the second tap of a double tap, is no longer dropped; the plugin cleared the last pointer event after each gesture, so the next gesture found none and was not posted. Android gesture messages now name the screen they were made on (`touchedOnLogicalPageName`), as the SDK's own gestures do; the plugin left it out. A tap, long press or double tap is now posted at the position of the pointer-up event that ended it, which the Dart side sends with the gesture; before, Android took the last pointer event it had received, which could belong to a later gesture.

Improvements:

- Raised the minimum versions so the plugin builds on current Flutter: Flutter 3.44, Dart 3.12, Android minSdk 26 (compileSdk 36), iOS 15.1. Added the sample app `example/connect_sample`.
- Android: the Connect Android SDK is now a version range instead of the fixed 10.4.48: `[11.2.7, 12.0.0)` from Maven Central when `useRelease` is true, `[11.2.10-beta, 12.0.0)` with betas from go-acoustic/Android_Maven when it is false. `Connect.AndroidVersion` in ConnectConfig.json replaces the range; clear an old value such as '10.4.48' to get the range. The Sonatype staging repository is removed, and `connect_cli` no longer rewrites the plugin's build.gradle. Connect Android 11.x ships Java 21 bytecode, so the Android build needs JDK 21 or newer (the plugin still targets Java 17).
- iOS: the plugin podspec now requires the Connect iOS SDK `>= 2.1.51` (AcousticConnect or AcousticConnectDebug by `useRelease`). `Connect.iOSVersion` in ConnectConfig.json adds a second constraint instead of breaking `pod install`; an override below 2.1.51 is rejected (the lowest release `AcousticConnect` that matches is 2.2.2). Removed the stale `HEADER_SEARCH_PATHS` entry and the debug output from the podspec.
- Removed the legacy sample apps `example/gallery`, `example/gallery_app_clean` and `example/navigation_and_routing` with their Firebase files; `example/connect_sample` is the only sample app and is not part of the package published on pub.dev.
- `connect_cli` now writes `minSdkVersion` 26 (was 21) into the app's `android/app/build.gradle` or `build.gradle.kts`, matching the plugin's Android minimum. Apps that an earlier `connect_cli` set to 21 are raised to 26 too; a value of 26 or higher is kept.
- Moved the plugin to `flutter_lints` 6 and removed the analyzer suppressions; `flutter analyze --fatal-infos` is clean.
- Android: `Connect.PushEnabled: true` in ConnectConfig.json selects `io.github.go-acoustic:connect-push-fcm` instead of `connect`, with the same version range, repositories and `AndroidVersion` pin; it brings `connect` and firebase-messaging with it. False or absent keeps `connect` only (after `connect_cli` has synced `true`, set it to false rather than deleting it). With push on, the app manifest gains the FCM service and the POST_NOTIFICATIONS and WAKE_LOCK permissions, and the app needs its own Firebase setup (google-services.json); enable it only together with that setup. iOS is unchanged.
- `example/connect_sample` follows the mobile E2E contract: Identity and Behaviour tabs, the Behaviour hub with Showcase and Verification, the identity-defaults card, contract ids through `Semantics(identifier:)`, the `connectProfile` launch argument (Android intent extra, iOS `-connectProfile`) and a ConnectConfig.json that posts to the E2E collector interceptor.
- `example/connect_sample` Showcase screen: tap counter, note and secret fields, custom event, nested and flat signals, handled exception, dialog, the Showcase detail chain to depth 5, the opaque replay modal, the Gestures button and the capture-control card; Verification gains the custom event and signal cards and the opaque and transparent replay modals. Each control carries its E2E contract id and shows its outcome on its result line.
- `example/connect_sample` adds the E2E Verification checks: Screen Views (the eleven screen-name cases, by navigation and by the direct screenview call, send all, quick visit, re-log, push next, back), Gestures from Showcase (long press, double tap, swipe, pinch, last-gesture line), the focus-events probe, the masked field, the accessibility-masking and masking-rules cards, and capture control. The plugin has no disable/enable, no screenview with a referrer and no null screen name; the capture card and the Screen Views screens say so. The sample's ConnectConfig.json gains the value and id masking rules of the other samples; the id rule does not apply in Flutter, whose MaskIdList matches widget paths, and the masking-rules card says so.
- Android: `PluginConnect.logIdentity(identifierName:, identifierValue:, signalType:, additionalParameters:, url:)` logs an identity through the Connect SDK's identity API and returns whether the SDK accepted it, like `logIdentity` in the React Native plugin. `signalType` defaults to `loggedIn`. Without `additionalParameters`, it sends `loginMethod: email` for `loggedIn` and `registrationMethod: email` for other types, because Connect discards an identity signal without its method attribute. Without `url`, a `url` entry of `additionalParameters` is the url, as in the React Native plugin; without either, the SDK's default url applies. A blank `identifierName`, `identifierValue` or `signalType` throws a `ConnectException` and sends nothing. iOS does not support it yet: there it throws a `ConnectException`.
- Android: added JVM unit tests (Robolectric and Mockito) for the plugin's method-channel handler, run by Gradle's `testDebugUnitTest` through `example/connect_sample`.
- iOS: XCTest unit tests for the plugin's method channel in `example/connect_sample/ios/RunnerTests`: what every method the iOS plugin handles answers, an unknown method, and malformed arguments, and for the logging methods except `gesture` and `screenview` what they hand to the Connect SDK. The Jenkins stage `Test - iOS` runs them on a simulator and publishes the JUnit report.

Our environment for this release:

- Flutter SDK 3.50.2 (Android and iOS), 3.44.8 (Android)
- Visual Studio Code Version: 1.99.3 (Universal)
- Xcode 27.2
- MacOS 27.2.1
- iOS 15.1 to 26.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 26-36


Known Issues
- Setting iOS version results in `pod install` failure
- Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Text change event not supported yet.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.


## 2.41.17-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes:

- iOS: on a clean build the app's ConnectConfig.json (app key, post URL and the other keys) now reaches the configuration the SDK loads; before, the first build shipped an empty `{}` and the app did not post where configured. The build writes the config into the built `AcousticConnectConfig.bundle` and no longer rewrites the plugin's own `ios/AcousticConnectConfig.json`, so it also works from the read-only pub cache. The unused loose copy of `AcousticConnectConfig.json` in the plugin framework is removed. Without a ConnectConfig.json the plugin defaults apply, as before.
- iOS: the SDK now starts and posts. The plugin enabled it through the Obj-C `ConnectApplicationHelper enableFramework`, which fails on every Connect iOS SDK the podspec allows (`EOCore failed to enable`, nothing posted), because the pods ship no `EOCoreSettings.bundle`. It now takes the steps of the Swift `ConnectSDK.shared.enable(appKey:postURL:push:)` with push off, unless the SDK is already enabled: the SDK's defaults first, then `KillSwitchEnabled`, `KillSwitchMaxNumberOfTries`, `KillSwitchTimeInterval` and `KillSwitchTimeout` from ConnectConfig.json, then enable with its `AppKey` and `PostMessageUrl`. The kill-switch keys apply to the start-up check because they are set between the two steps. The other keys and the plugin's capture settings are set after enable, as the React Native wrapper does, because the defaults overwrite anything set before them. Keys the SDK reads only while it enables therefore have no effect on iOS: `KillSwitchUrl`, `DynamicConfigurationEnabled`, `DoPostOnIntervals` and `PostMessageTimeIntervals`; `ManualPostEnabled` does not change interval posting; `PostMessageLevelWiFi` and `PostMessageLevelCellular` apply from the next network change. Unless `KillSwitchEnabled` is `false`, the kill switch is checked at start-up, at the URL built from `PostMessageUrl` (`collectorPost` removed, `switch/<app key>` appended), so the collector must answer there, as the Connect collectors and the E2E interceptor do; without an answer the SDK stops capturing. The pod floor stays `>= 2.1.51`.
- iOS: at start-up the plugin logs one warning that names the keys in ConnectConfig.json that have no effect on iOS (`KillSwitchUrl`, `DynamicConfigurationEnabled`, `DoPostOnIntervals`, `PostMessageTimeIntervals`), so an ignored setting is visible.
- Android: `PluginConnect.connectVersion` and `PluginConnect.connectSessionId` now return the Connect SDK version and the current session id. Before, they always failed with a `MissingPluginException`, because their method names did not match the handler. On phones set to Turkish or Azerbaijani, calls whose method name has a capital I, such as `connectSessionId` and the config-item getters and setters, no longer fail, because the handler now lower-cases method names the same way in every language.
- Screens the AutoLayout config does not rename now keep their route name. Before, an empty `DisplayName` (as in the plugin's default `GlobalScreenSettings`) replaced the route name, so the navigator observer sent screen views with an empty name. On Android the SDK then applied the activity's own settings (`MainActivity` has `ScreenChange: false` in the plugin's default config) and paused capture, dropping taps, gestures and screen views, and the plugin skipped every layout because the empty name never differed from the last page name it logged. On iOS, with an empty global `DisplayName`, those screen views and layouts went out with an empty name. A screen's own entry in the config, such as its masking settings, now applies to it when its `DisplayName` is empty.
- Navigation screen views name the screen shown before as their referrer, and going back logs the layout and LOAD of the screen returned to. Before, `LoggingNavigatorObserver` logged only an UNLOAD when a route was popped, and Android posted the last screen the plugin had logged as the referrer, which after a direct `onScreenview` call was the name sent, not the screen before. A screen's layout and LOAD are no longer held back until the next touch: the plugin waited for a frame that a screen at rest never draws, so a LOAD could be posted with the UNLOAD that ended the visit. Closing a dialog, popup menu, dropdown or bottom sheet also logs the layout and LOAD of the page underneath again. When several routes are popped at once (`popUntil`), only the route left on top is logged, with the screen left as referrer. iOS gets the LOAD on going back and the earlier layout; it does not post the referrer yet.
- Android: an exception reported with `PluginConnect.tlApplicationCaughtException` is now posted as handled (`unhandled: false`). Before, Android read `handled` by whether the argument was present, not by its value, so every exception the Dart side reported, handled or not, was posted as unhandled. iOS already read the value.

Improvements:

- Raised the minimum versions so the plugin builds on current Flutter: Flutter 3.44, Dart 3.12, Android minSdk 26 (compileSdk 36), iOS 15.1. Added the sample app `example/connect_sample`.
- Android: the Connect Android SDK is now a version range instead of the fixed 10.4.48: `[11.2.7, 12.0.0)` from Maven Central when `useRelease` is true, `[11.2.10-beta, 12.0.0)` with betas from go-acoustic/Android_Maven when it is false. `Connect.AndroidVersion` in ConnectConfig.json replaces the range; clear an old value such as '10.4.48' to get the range. The Sonatype staging repository is removed, and `connect_cli` no longer rewrites the plugin's build.gradle. Connect Android 11.x ships Java 21 bytecode, so the Android build needs JDK 21 or newer (the plugin still targets Java 17).
- iOS: the plugin podspec now requires the Connect iOS SDK `>= 2.1.51` (AcousticConnect or AcousticConnectDebug by `useRelease`). `Connect.iOSVersion` in ConnectConfig.json adds a second constraint instead of breaking `pod install`; an override below 2.1.51 is rejected (the lowest release `AcousticConnect` that matches is 2.2.2). Removed the stale `HEADER_SEARCH_PATHS` entry and the debug output from the podspec.
- Removed the legacy sample apps `example/gallery`, `example/gallery_app_clean` and `example/navigation_and_routing` with their Firebase files; `example/connect_sample` is the only sample app and is not part of the package published on pub.dev.
- `connect_cli` now writes `minSdkVersion` 26 (was 21) into the app's `android/app/build.gradle` or `build.gradle.kts`, matching the plugin's Android minimum. Apps that an earlier `connect_cli` set to 21 are raised to 26 too; a value of 26 or higher is kept.
- Moved the plugin to `flutter_lints` 6 and removed the analyzer suppressions; `flutter analyze --fatal-infos` is clean.
- Android: `Connect.PushEnabled: true` in ConnectConfig.json selects `io.github.go-acoustic:connect-push-fcm` instead of `connect`, with the same version range, repositories and `AndroidVersion` pin; it brings `connect` and firebase-messaging with it. False or absent keeps `connect` only (after `connect_cli` has synced `true`, set it to false rather than deleting it). With push on, the app manifest gains the FCM service and the POST_NOTIFICATIONS and WAKE_LOCK permissions, and the app needs its own Firebase setup (google-services.json); enable it only together with that setup. iOS is unchanged.
- `example/connect_sample` follows the mobile E2E contract: Identity and Behaviour tabs, the Behaviour hub with Showcase and Verification, the identity-defaults card, contract ids through `Semantics(identifier:)`, the `connectProfile` launch argument (Android intent extra, iOS `-connectProfile`) and a ConnectConfig.json that posts to the E2E collector interceptor.
- `example/connect_sample` Showcase screen: tap counter, note and secret fields, custom event, nested and flat signals, handled exception, dialog, the Showcase detail chain to depth 5, the opaque replay modal, the Gestures button and the capture-control card; Verification gains the custom event and signal cards and the opaque and transparent replay modals. Each control carries its E2E contract id and shows its outcome on its result line.
- `example/connect_sample` adds the E2E Verification checks: Screen Views (the eleven screen-name cases, by navigation and by the direct screenview call, send all, quick visit, re-log, push next, back), Gestures from Showcase (long press, double tap, swipe, pinch, last-gesture line), the focus-events probe, the masked field, the accessibility-masking and masking-rules cards, and capture control. The plugin has no disable/enable, no screenview with a referrer and no null screen name; the capture card and the Screen Views screens say so. The sample's ConnectConfig.json gains the value and id masking rules of the other samples; the id rule does not apply in Flutter, whose MaskIdList matches widget paths, and the masking-rules card says so.
- Android: `PluginConnect.logIdentity(identifierName:, identifierValue:, signalType:, additionalParameters:, url:)` logs an identity through the Connect SDK's identity API and returns whether the SDK accepted it, like `logIdentity` in the React Native plugin. `signalType` defaults to `loggedIn`. Without `additionalParameters`, it sends `loginMethod: email` for `loggedIn` and `registrationMethod: email` for other types, because Connect discards an identity signal without its method attribute. Without `url`, a `url` entry of `additionalParameters` is the url, as in the React Native plugin; without either, the SDK's default url applies. A blank `identifierName`, `identifierValue` or `signalType` throws a `ConnectException` and sends nothing. iOS does not support it yet: there it throws a `ConnectException`.
- Android: added JVM unit tests (Robolectric and Mockito) for the plugin's method-channel handler, run by Gradle's `testDebugUnitTest` through `example/connect_sample`.
- iOS: XCTest unit tests for the plugin's method channel in `example/connect_sample/ios/RunnerTests`: what every method the iOS plugin handles answers, an unknown method, and malformed arguments, and for the logging methods except `gesture` and `screenview` what they hand to the Connect SDK. The Jenkins stage `Test - iOS` runs them on a simulator and publishes the JUnit report.

Our environment for this release:

- Flutter SDK 3.50.2 (Android and iOS), 3.44.8 (Android)
- Visual Studio Code Version: 1.99.3 (Universal)
- Xcode 27.2
- MacOS 27.2.1
- iOS 15.1 to 26.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 26-36


Known Issues
- Setting iOS version results in `pod install` failure
- Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Text change event not supported yet.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.


## 2.41.16-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes:

- iOS: on a clean build the app's ConnectConfig.json (app key, post URL and the other keys) now reaches the configuration the SDK loads; before, the first build shipped an empty `{}` and the app did not post where configured. The build writes the config into the built `AcousticConnectConfig.bundle` and no longer rewrites the plugin's own `ios/AcousticConnectConfig.json`, so it also works from the read-only pub cache. The unused loose copy of `AcousticConnectConfig.json` in the plugin framework is removed. Without a ConnectConfig.json the plugin defaults apply, as before.
- iOS: the SDK now starts and posts. The plugin enabled it through the Obj-C `ConnectApplicationHelper enableFramework`, which fails on every Connect iOS SDK the podspec allows (`EOCore failed to enable`, nothing posted), because the pods ship no `EOCoreSettings.bundle`. It now takes the steps of the Swift `ConnectSDK.shared.enable(appKey:postURL:push:)` with push off, unless the SDK is already enabled: the SDK's defaults first, then `KillSwitchEnabled`, `KillSwitchMaxNumberOfTries`, `KillSwitchTimeInterval` and `KillSwitchTimeout` from ConnectConfig.json, then enable with its `AppKey` and `PostMessageUrl`. The kill-switch keys apply to the start-up check because they are set between the two steps. The other keys and the plugin's capture settings are set after enable, as the React Native wrapper does, because the defaults overwrite anything set before them. Keys the SDK reads only while it enables therefore have no effect on iOS: `KillSwitchUrl`, `DynamicConfigurationEnabled`, `DoPostOnIntervals` and `PostMessageTimeIntervals`; `ManualPostEnabled` does not change interval posting; `PostMessageLevelWiFi` and `PostMessageLevelCellular` apply from the next network change. Unless `KillSwitchEnabled` is `false`, the kill switch is checked at start-up, at the URL built from `PostMessageUrl` (`collectorPost` removed, `switch/<app key>` appended), so the collector must answer there, as the Connect collectors and the E2E interceptor do; without an answer the SDK stops capturing. The pod floor stays `>= 2.1.51`.
- iOS: at start-up the plugin logs one warning that names the keys in ConnectConfig.json that have no effect on iOS (`KillSwitchUrl`, `DynamicConfigurationEnabled`, `DoPostOnIntervals`, `PostMessageTimeIntervals`), so an ignored setting is visible.
- Android: `PluginConnect.connectVersion` and `PluginConnect.connectSessionId` now return the Connect SDK version and the current session id. Before, they always failed with a `MissingPluginException`, because their method names did not match the handler. On phones set to Turkish or Azerbaijani, calls whose method name has a capital I, such as `connectSessionId` and the config-item getters and setters, no longer fail, because the handler now lower-cases method names the same way in every language.
- Screens the AutoLayout config does not rename now keep their route name. Before, an empty `DisplayName` (as in the plugin's default `GlobalScreenSettings`) replaced the route name, so the navigator observer sent screen views with an empty name. On Android the SDK then applied the activity's own settings (`MainActivity` has `ScreenChange: false` in the plugin's default config) and paused capture, dropping taps, gestures and screen views, and the plugin skipped every layout because the empty name never differed from the last page name it logged. On iOS, with an empty global `DisplayName`, those screen views and layouts went out with an empty name. A screen's own entry in the config, such as its masking settings, now applies to it when its `DisplayName` is empty.
- Navigation screen views name the screen shown before as their referrer, and going back logs the layout and LOAD of the screen returned to. Before, `LoggingNavigatorObserver` logged only an UNLOAD when a route was popped, and Android posted the last screen the plugin had logged as the referrer, which after a direct `onScreenview` call was the name sent, not the screen before. A screen's layout and LOAD are no longer held back until the next touch: the plugin waited for a frame that a screen at rest never draws, so a LOAD could be posted with the UNLOAD that ended the visit. Closing a dialog, popup menu, dropdown or bottom sheet also logs the layout and LOAD of the page underneath again. When several routes are popped at once (`popUntil`), only the route left on top is logged, with the screen left as referrer. iOS gets the LOAD on going back and the earlier layout; it does not post the referrer yet.

Improvements:

- Raised the minimum versions so the plugin builds on current Flutter: Flutter 3.44, Dart 3.12, Android minSdk 26 (compileSdk 36), iOS 15.1. Added the sample app `example/connect_sample`.
- Android: the Connect Android SDK is now a version range instead of the fixed 10.4.48: `[11.2.7, 12.0.0)` from Maven Central when `useRelease` is true, `[11.2.10-beta, 12.0.0)` with betas from go-acoustic/Android_Maven when it is false. `Connect.AndroidVersion` in ConnectConfig.json replaces the range; clear an old value such as '10.4.48' to get the range. The Sonatype staging repository is removed, and `connect_cli` no longer rewrites the plugin's build.gradle. Connect Android 11.x ships Java 21 bytecode, so the Android build needs JDK 21 or newer (the plugin still targets Java 17).
- iOS: the plugin podspec now requires the Connect iOS SDK `>= 2.1.51` (AcousticConnect or AcousticConnectDebug by `useRelease`). `Connect.iOSVersion` in ConnectConfig.json adds a second constraint instead of breaking `pod install`; an override below 2.1.51 is rejected (the lowest release `AcousticConnect` that matches is 2.2.2). Removed the stale `HEADER_SEARCH_PATHS` entry and the debug output from the podspec.
- Removed the legacy sample apps `example/gallery`, `example/gallery_app_clean` and `example/navigation_and_routing` with their Firebase files; `example/connect_sample` is the only sample app and is not part of the package published on pub.dev.
- `connect_cli` now writes `minSdkVersion` 26 (was 21) into the app's `android/app/build.gradle` or `build.gradle.kts`, matching the plugin's Android minimum. Apps that an earlier `connect_cli` set to 21 are raised to 26 too; a value of 26 or higher is kept.
- Moved the plugin to `flutter_lints` 6 and removed the analyzer suppressions; `flutter analyze --fatal-infos` is clean.
- Android: `Connect.PushEnabled: true` in ConnectConfig.json selects `io.github.go-acoustic:connect-push-fcm` instead of `connect`, with the same version range, repositories and `AndroidVersion` pin; it brings `connect` and firebase-messaging with it. False or absent keeps `connect` only (after `connect_cli` has synced `true`, set it to false rather than deleting it). With push on, the app manifest gains the FCM service and the POST_NOTIFICATIONS and WAKE_LOCK permissions, and the app needs its own Firebase setup (google-services.json); enable it only together with that setup. iOS is unchanged.
- `example/connect_sample` follows the mobile E2E contract: Identity and Behaviour tabs, the Behaviour hub with Showcase and Verification, the identity-defaults card, contract ids through `Semantics(identifier:)`, the `connectProfile` launch argument (Android intent extra, iOS `-connectProfile`) and a ConnectConfig.json that posts to the E2E collector interceptor.
- `example/connect_sample` Showcase screen: tap counter, note and secret fields, custom event, nested and flat signals, handled exception, dialog, the Showcase detail chain to depth 5, the opaque replay modal, the Gestures button and the capture-control card; Verification gains the custom event and signal cards and the opaque and transparent replay modals. Each control carries its E2E contract id and shows its outcome on its result line.
- `example/connect_sample` adds the E2E Verification checks: Screen Views (the eleven screen-name cases, by navigation and by the direct screenview call, send all, quick visit, re-log, push next, back), Gestures from Showcase (long press, double tap, swipe, pinch, last-gesture line), the focus-events probe, the masked field, the accessibility-masking and masking-rules cards, and capture control. The plugin has no disable/enable, no screenview with a referrer and no null screen name; the capture card and the Screen Views screens say so. The sample's ConnectConfig.json gains the value and id masking rules of the other samples; the id rule does not apply in Flutter, whose MaskIdList matches widget paths, and the masking-rules card says so.
- Android: `PluginConnect.logIdentity(identifierName:, identifierValue:, signalType:, additionalParameters:, url:)` logs an identity through the Connect SDK's identity API and returns whether the SDK accepted it, like `logIdentity` in the React Native plugin. `signalType` defaults to `loggedIn`. Without `additionalParameters`, it sends `loginMethod: email` for `loggedIn` and `registrationMethod: email` for other types, because Connect discards an identity signal without its method attribute. Without `url`, a `url` entry of `additionalParameters` is the url, as in the React Native plugin; without either, the SDK's default url applies. A blank `identifierName`, `identifierValue` or `signalType` throws a `ConnectException` and sends nothing. iOS does not support it yet: there it throws a `ConnectException`.
- Android: added JVM unit tests (Robolectric and Mockito) for the plugin's method-channel handler, run by Gradle's `testDebugUnitTest` through `example/connect_sample`.
- iOS: XCTest unit tests for the plugin's method channel in `example/connect_sample/ios/RunnerTests`: what every method the iOS plugin handles answers, an unknown method, and malformed arguments, and for the logging methods except `gesture` and `screenview` what they hand to the Connect SDK. The Jenkins stage `Test - iOS` runs them on a simulator and publishes the JUnit report.

Our environment for this release:

- Flutter SDK 3.50.2 (Android and iOS), 3.44.8 (Android)
- Visual Studio Code Version: 1.99.3 (Universal)
- Xcode 27.2
- MacOS 27.2.1
- iOS 15.1 to 26.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 26-36


Known Issues
- Setting iOS version results in `pod install` failure
- Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Text change event not supported yet.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.


## 2.41.15-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes:

- iOS: on a clean build the app's ConnectConfig.json (app key, post URL and the other keys) now reaches the configuration the SDK loads; before, the first build shipped an empty `{}` and the app did not post where configured. The build writes the config into the built `AcousticConnectConfig.bundle` and no longer rewrites the plugin's own `ios/AcousticConnectConfig.json`, so it also works from the read-only pub cache. The unused loose copy of `AcousticConnectConfig.json` in the plugin framework is removed. Without a ConnectConfig.json the plugin defaults apply, as before.
- iOS: the SDK now starts and posts. The plugin enabled it through the Obj-C `ConnectApplicationHelper enableFramework`, which fails on every Connect iOS SDK the podspec allows (`EOCore failed to enable`, nothing posted), because the pods ship no `EOCoreSettings.bundle`. It now takes the steps of the Swift `ConnectSDK.shared.enable(appKey:postURL:push:)` with push off, unless the SDK is already enabled: the SDK's defaults first, then `KillSwitchEnabled`, `KillSwitchMaxNumberOfTries`, `KillSwitchTimeInterval` and `KillSwitchTimeout` from ConnectConfig.json, then enable with its `AppKey` and `PostMessageUrl`. The kill-switch keys apply to the start-up check because they are set between the two steps. The other keys and the plugin's capture settings are set after enable, as the React Native wrapper does, because the defaults overwrite anything set before them. Keys the SDK reads only while it enables therefore have no effect on iOS: `KillSwitchUrl`, `DynamicConfigurationEnabled`, `DoPostOnIntervals` and `PostMessageTimeIntervals`; `ManualPostEnabled` does not change interval posting; `PostMessageLevelWiFi` and `PostMessageLevelCellular` apply from the next network change. Unless `KillSwitchEnabled` is `false`, the kill switch is checked at start-up, at the URL built from `PostMessageUrl` (`collectorPost` removed, `switch/<app key>` appended), so the collector must answer there, as the Connect collectors and the E2E interceptor do; without an answer the SDK stops capturing. The pod floor stays `>= 2.1.51`.
- iOS: at start-up the plugin logs one warning that names the keys in ConnectConfig.json that have no effect on iOS (`KillSwitchUrl`, `DynamicConfigurationEnabled`, `DoPostOnIntervals`, `PostMessageTimeIntervals`), so an ignored setting is visible.
- Android: `PluginConnect.connectVersion` and `PluginConnect.connectSessionId` now return the Connect SDK version and the current session id. Before, they always failed with a `MissingPluginException`, because their method names did not match the handler. On phones set to Turkish or Azerbaijani, calls whose method name has a capital I, such as `connectSessionId` and the config-item getters and setters, no longer fail, because the handler now lower-cases method names the same way in every language.
- Screens the AutoLayout config does not rename now keep their route name. Before, an empty `DisplayName` (as in the plugin's default `GlobalScreenSettings`) replaced the route name, so the navigator observer sent screen views with an empty name. On Android the SDK then applied the activity's own settings (`MainActivity` has `ScreenChange: false` in the plugin's default config) and paused capture, dropping taps, gestures and screen views, and the plugin skipped every layout because the empty name never differed from the last page name it logged. On iOS, with an empty global `DisplayName`, those screen views and layouts went out with an empty name. A screen's own entry in the config, such as its masking settings, now applies to it when its `DisplayName` is empty.

Improvements:

- Raised the minimum versions so the plugin builds on current Flutter: Flutter 3.44, Dart 3.12, Android minSdk 26 (compileSdk 36), iOS 15.1. Added the sample app `example/connect_sample`.
- Android: the Connect Android SDK is now a version range instead of the fixed 10.4.48: `[11.2.7, 12.0.0)` from Maven Central when `useRelease` is true, `[11.2.10-beta, 12.0.0)` with betas from go-acoustic/Android_Maven when it is false. `Connect.AndroidVersion` in ConnectConfig.json replaces the range; clear an old value such as '10.4.48' to get the range. The Sonatype staging repository is removed, and `connect_cli` no longer rewrites the plugin's build.gradle. Connect Android 11.x ships Java 21 bytecode, so the Android build needs JDK 21 or newer (the plugin still targets Java 17).
- iOS: the plugin podspec now requires the Connect iOS SDK `>= 2.1.51` (AcousticConnect or AcousticConnectDebug by `useRelease`). `Connect.iOSVersion` in ConnectConfig.json adds a second constraint instead of breaking `pod install`; an override below 2.1.51 is rejected (the lowest release `AcousticConnect` that matches is 2.2.2). Removed the stale `HEADER_SEARCH_PATHS` entry and the debug output from the podspec.
- Removed the legacy sample apps `example/gallery`, `example/gallery_app_clean` and `example/navigation_and_routing` with their Firebase files; `example/connect_sample` is the only sample app and is not part of the package published on pub.dev.
- `connect_cli` now writes `minSdkVersion` 26 (was 21) into the app's `android/app/build.gradle` or `build.gradle.kts`, matching the plugin's Android minimum. Apps that an earlier `connect_cli` set to 21 are raised to 26 too; a value of 26 or higher is kept.
- Moved the plugin to `flutter_lints` 6 and removed the analyzer suppressions; `flutter analyze --fatal-infos` is clean.
- Android: `Connect.PushEnabled: true` in ConnectConfig.json selects `io.github.go-acoustic:connect-push-fcm` instead of `connect`, with the same version range, repositories and `AndroidVersion` pin; it brings `connect` and firebase-messaging with it. False or absent keeps `connect` only (after `connect_cli` has synced `true`, set it to false rather than deleting it). With push on, the app manifest gains the FCM service and the POST_NOTIFICATIONS and WAKE_LOCK permissions, and the app needs its own Firebase setup (google-services.json); enable it only together with that setup. iOS is unchanged.
- `example/connect_sample` follows the mobile E2E contract: Identity and Behaviour tabs, the Behaviour hub with Showcase and Verification, the identity-defaults card, contract ids through `Semantics(identifier:)`, the `connectProfile` launch argument (Android intent extra, iOS `-connectProfile`) and a ConnectConfig.json that posts to the E2E collector interceptor.
- `example/connect_sample` Showcase screen: tap counter, note and secret fields, custom event, nested and flat signals, handled exception, dialog, the Showcase detail chain to depth 5, the opaque replay modal, the Gestures button and the capture-control card; Verification gains the custom event and signal cards and the opaque and transparent replay modals. Each control carries its E2E contract id and shows its outcome on its result line.
- `example/connect_sample` adds the E2E Verification checks: Screen Views (the eleven screen-name cases, by navigation and by the direct screenview call, send all, quick visit, re-log, push next, back), Gestures from Showcase (long press, double tap, swipe, pinch, last-gesture line), the focus-events probe, the masked field, the accessibility-masking and masking-rules cards, and capture control. The plugin has no disable/enable, no screenview with a referrer and no null screen name; the capture card and the Screen Views screens say so. The sample's ConnectConfig.json gains the value and id masking rules of the other samples; the id rule does not apply in Flutter, whose MaskIdList matches widget paths, and the masking-rules card says so.
- Android: `PluginConnect.logIdentity(identifierName:, identifierValue:, signalType:, additionalParameters:, url:)` logs an identity through the Connect SDK's identity API and returns whether the SDK accepted it, like `logIdentity` in the React Native plugin. `signalType` defaults to `loggedIn`. Without `additionalParameters`, it sends `loginMethod: email` for `loggedIn` and `registrationMethod: email` for other types, because Connect discards an identity signal without its method attribute. Without `url`, a `url` entry of `additionalParameters` is the url, as in the React Native plugin; without either, the SDK's default url applies. A blank `identifierName`, `identifierValue` or `signalType` throws a `ConnectException` and sends nothing. iOS does not support it yet: there it throws a `ConnectException`.
- Android: added JVM unit tests (Robolectric and Mockito) for the plugin's method-channel handler, run by Gradle's `testDebugUnitTest` through `example/connect_sample`.
- iOS: XCTest unit tests for the plugin's method channel in `example/connect_sample/ios/RunnerTests`: what every method the iOS plugin handles answers, an unknown method, and malformed arguments, and for the logging methods except `gesture` and `screenview` what they hand to the Connect SDK. The Jenkins stage `Test - iOS` runs them on a simulator and publishes the JUnit report.

Our environment for this release:

- Flutter SDK 3.50.2 (Android and iOS), 3.44.8 (Android)
- Visual Studio Code Version: 1.99.3 (Universal)
- Xcode 27.2
- MacOS 27.2.1
- iOS 15.1 to 26.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 26-36


Known Issues
- Setting iOS version results in `pod install` failure
- Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Text change event not supported yet.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.


## 2.41.14-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes:

- iOS: on a clean build the app's ConnectConfig.json (app key, post URL and the other keys) now reaches the configuration the SDK loads; before, the first build shipped an empty `{}` and the app did not post where configured. The build writes the config into the built `AcousticConnectConfig.bundle` and no longer rewrites the plugin's own `ios/AcousticConnectConfig.json`, so it also works from the read-only pub cache. The unused loose copy of `AcousticConnectConfig.json` in the plugin framework is removed. Without a ConnectConfig.json the plugin defaults apply, as before.
- iOS: the SDK now starts and posts. The plugin enabled it through the Obj-C `ConnectApplicationHelper enableFramework`, which fails on every Connect iOS SDK the podspec allows (`EOCore failed to enable`, nothing posted), because the pods ship no `EOCoreSettings.bundle`. It now takes the steps of the Swift `ConnectSDK.shared.enable(appKey:postURL:push:)` with push off, unless the SDK is already enabled: the SDK's defaults first, then `KillSwitchEnabled`, `KillSwitchMaxNumberOfTries`, `KillSwitchTimeInterval` and `KillSwitchTimeout` from ConnectConfig.json, then enable with its `AppKey` and `PostMessageUrl`. The kill-switch keys apply to the start-up check because they are set between the two steps. The other keys and the plugin's capture settings are set after enable, as the React Native wrapper does, because the defaults overwrite anything set before them. Keys the SDK reads only while it enables therefore have no effect on iOS: `KillSwitchUrl`, `DynamicConfigurationEnabled`, `DoPostOnIntervals` and `PostMessageTimeIntervals`; `ManualPostEnabled` does not change interval posting; `PostMessageLevelWiFi` and `PostMessageLevelCellular` apply from the next network change. Unless `KillSwitchEnabled` is `false`, the kill switch is checked at start-up, at the URL built from `PostMessageUrl` (`collectorPost` removed, `switch/<app key>` appended), so the collector must answer there, as the Connect collectors and the E2E interceptor do; without an answer the SDK stops capturing. The pod floor stays `>= 2.1.51`.
- iOS: at start-up the plugin logs one warning that names the keys in ConnectConfig.json that have no effect on iOS (`KillSwitchUrl`, `DynamicConfigurationEnabled`, `DoPostOnIntervals`, `PostMessageTimeIntervals`), so an ignored setting is visible.
- Android: `PluginConnect.connectVersion` and `PluginConnect.connectSessionId` now return the Connect SDK version and the current session id. Before, they always failed with a `MissingPluginException`, because their method names did not match the handler. On phones set to Turkish or Azerbaijani, calls whose method name has a capital I, such as `connectSessionId` and the config-item getters and setters, no longer fail, because the handler now lower-cases method names the same way in every language.

Improvements:

- Raised the minimum versions so the plugin builds on current Flutter: Flutter 3.44, Dart 3.12, Android minSdk 26 (compileSdk 36), iOS 15.1. Added the sample app `example/connect_sample`.
- Android: the Connect Android SDK is now a version range instead of the fixed 10.4.48: `[11.2.7, 12.0.0)` from Maven Central when `useRelease` is true, `[11.2.10-beta, 12.0.0)` with betas from go-acoustic/Android_Maven when it is false. `Connect.AndroidVersion` in ConnectConfig.json replaces the range; clear an old value such as '10.4.48' to get the range. The Sonatype staging repository is removed, and `connect_cli` no longer rewrites the plugin's build.gradle. Connect Android 11.x ships Java 21 bytecode, so the Android build needs JDK 21 or newer (the plugin still targets Java 17).
- iOS: the plugin podspec now requires the Connect iOS SDK `>= 2.1.51` (AcousticConnect or AcousticConnectDebug by `useRelease`). `Connect.iOSVersion` in ConnectConfig.json adds a second constraint instead of breaking `pod install`; an override below 2.1.51 is rejected (the lowest release `AcousticConnect` that matches is 2.2.2). Removed the stale `HEADER_SEARCH_PATHS` entry and the debug output from the podspec.
- Removed the legacy sample apps `example/gallery`, `example/gallery_app_clean` and `example/navigation_and_routing` with their Firebase files; `example/connect_sample` is the only sample app and is not part of the package published on pub.dev.
- `connect_cli` now writes `minSdkVersion` 26 (was 21) into the app's `android/app/build.gradle` or `build.gradle.kts`, matching the plugin's Android minimum. Apps that an earlier `connect_cli` set to 21 are raised to 26 too; a value of 26 or higher is kept.
- Moved the plugin to `flutter_lints` 6 and removed the analyzer suppressions; `flutter analyze --fatal-infos` is clean.
- Android: `Connect.PushEnabled: true` in ConnectConfig.json selects `io.github.go-acoustic:connect-push-fcm` instead of `connect`, with the same version range, repositories and `AndroidVersion` pin; it brings `connect` and firebase-messaging with it. False or absent keeps `connect` only (after `connect_cli` has synced `true`, set it to false rather than deleting it). With push on, the app manifest gains the FCM service and the POST_NOTIFICATIONS and WAKE_LOCK permissions, and the app needs its own Firebase setup (google-services.json); enable it only together with that setup. iOS is unchanged.
- `example/connect_sample` follows the mobile E2E contract: Identity and Behaviour tabs, the Behaviour hub with Showcase and Verification, the identity-defaults card, contract ids through `Semantics(identifier:)`, the `connectProfile` launch argument (Android intent extra, iOS `-connectProfile`) and a ConnectConfig.json that posts to the E2E collector interceptor.
- `example/connect_sample` Showcase screen: tap counter, note and secret fields, custom event, nested and flat signals, handled exception, dialog, the Showcase detail chain to depth 5, the opaque replay modal, the Gestures button and the capture-control card; Verification gains the custom event and signal cards and the opaque and transparent replay modals. Each control carries its E2E contract id and shows its outcome on its result line.
- `example/connect_sample` adds the E2E Verification checks: Screen Views (the eleven screen-name cases, by navigation and by the direct screenview call, send all, quick visit, re-log, push next, back), Gestures from Showcase (long press, double tap, swipe, pinch, last-gesture line), the focus-events probe, the masked field, the accessibility-masking and masking-rules cards, and capture control. The plugin has no disable/enable, no screenview with a referrer and no null screen name; the capture card and the Screen Views screens say so. The sample's ConnectConfig.json gains the value and id masking rules of the other samples; the id rule does not apply in Flutter, whose MaskIdList matches widget paths, and the masking-rules card says so.
- Android: `PluginConnect.logIdentity(identifierName:, identifierValue:, signalType:, additionalParameters:, url:)` logs an identity through the Connect SDK's identity API and returns whether the SDK accepted it, like `logIdentity` in the React Native plugin. `signalType` defaults to `loggedIn`. Without `additionalParameters`, it sends `loginMethod: email` for `loggedIn` and `registrationMethod: email` for other types, because Connect discards an identity signal without its method attribute. Without `url`, a `url` entry of `additionalParameters` is the url, as in the React Native plugin; without either, the SDK's default url applies. A blank `identifierName`, `identifierValue` or `signalType` throws a `ConnectException` and sends nothing. iOS does not support it yet: there it throws a `ConnectException`.
- Android: added JVM unit tests (Robolectric and Mockito) for the plugin's method-channel handler, run by Gradle's `testDebugUnitTest` through `example/connect_sample`.
- iOS: XCTest unit tests for the plugin's method channel in `example/connect_sample/ios/RunnerTests`: what every method the iOS plugin handles answers, an unknown method, and malformed arguments, and for the logging methods except `gesture` and `screenview` what they hand to the Connect SDK. The Jenkins stage `Test - iOS` runs them on a simulator and publishes the JUnit report.

Our environment for this release:

- Flutter SDK 3.50.2 (Android and iOS), 3.44.8 (Android)
- Visual Studio Code Version: 1.99.3 (Universal)
- Xcode 27.2
- MacOS 27.2.1
- iOS 15.1 to 26.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 26-36


Known Issues
- Setting iOS version results in `pod install` failure
- Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Text change event not supported yet.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.


## 2.41.13-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes:

- iOS: on a clean build the app's ConnectConfig.json (app key, post URL and the other keys) now reaches the configuration the SDK loads; before, the first build shipped an empty `{}` and the app did not post where configured. The build writes the config into the built `AcousticConnectConfig.bundle` and no longer rewrites the plugin's own `ios/AcousticConnectConfig.json`, so it also works from the read-only pub cache. The unused loose copy of `AcousticConnectConfig.json` in the plugin framework is removed. Without a ConnectConfig.json the plugin defaults apply, as before.
- iOS: the SDK now starts and posts. The plugin enabled it through the Obj-C `ConnectApplicationHelper enableFramework`, which fails on every Connect iOS SDK the podspec allows (`EOCore failed to enable`, nothing posted), because the pods ship no `EOCoreSettings.bundle`. It now takes the steps of the Swift `ConnectSDK.shared.enable(appKey:postURL:push:)` with push off, unless the SDK is already enabled: the SDK's defaults first, then `KillSwitchEnabled`, `KillSwitchMaxNumberOfTries`, `KillSwitchTimeInterval` and `KillSwitchTimeout` from ConnectConfig.json, then enable with its `AppKey` and `PostMessageUrl`. The kill-switch keys apply to the start-up check because they are set between the two steps. The other keys and the plugin's capture settings are set after enable, as the React Native wrapper does, because the defaults overwrite anything set before them. Keys the SDK reads only while it enables therefore have no effect on iOS: `KillSwitchUrl`, `DynamicConfigurationEnabled`, `DoPostOnIntervals` and `PostMessageTimeIntervals`; `ManualPostEnabled` does not change interval posting; `PostMessageLevelWiFi` and `PostMessageLevelCellular` apply from the next network change. Unless `KillSwitchEnabled` is `false`, the kill switch is checked at start-up, at the URL built from `PostMessageUrl` (`collectorPost` removed, `switch/<app key>` appended), so the collector must answer there, as the Connect collectors and the E2E interceptor do; without an answer the SDK stops capturing. The pod floor stays `>= 2.1.51`.
- iOS: at start-up the plugin logs one warning that names the keys in ConnectConfig.json that have no effect on iOS (`KillSwitchUrl`, `DynamicConfigurationEnabled`, `DoPostOnIntervals`, `PostMessageTimeIntervals`), so an ignored setting is visible.
- Android: `PluginConnect.connectVersion` and `PluginConnect.connectSessionId` now return the Connect SDK version and the current session id. Before, they always failed with a `MissingPluginException`, because their method names did not match the handler. On phones set to Turkish or Azerbaijani, calls whose method name has a capital I, such as `connectSessionId` and the config-item getters and setters, no longer fail, because the handler now lower-cases method names the same way in every language.

Improvements:

- Raised the minimum versions so the plugin builds on current Flutter: Flutter 3.44, Dart 3.12, Android minSdk 26 (compileSdk 36), iOS 15.1. Added the sample app `example/connect_sample`.
- Android: the Connect Android SDK is now a version range instead of the fixed 10.4.48: `[11.2.7, 12.0.0)` from Maven Central when `useRelease` is true, `[11.2.10-beta, 12.0.0)` with betas from go-acoustic/Android_Maven when it is false. `Connect.AndroidVersion` in ConnectConfig.json replaces the range; clear an old value such as '10.4.48' to get the range. The Sonatype staging repository is removed, and `connect_cli` no longer rewrites the plugin's build.gradle. Connect Android 11.x ships Java 21 bytecode, so the Android build needs JDK 21 or newer (the plugin still targets Java 17).
- iOS: the plugin podspec now requires the Connect iOS SDK `>= 2.1.51` (AcousticConnect or AcousticConnectDebug by `useRelease`). `Connect.iOSVersion` in ConnectConfig.json adds a second constraint instead of breaking `pod install`; an override below 2.1.51 is rejected (the lowest release `AcousticConnect` that matches is 2.2.2). Removed the stale `HEADER_SEARCH_PATHS` entry and the debug output from the podspec.
- Removed the legacy sample apps `example/gallery`, `example/gallery_app_clean` and `example/navigation_and_routing` with their Firebase files; `example/connect_sample` is the only sample app and is not part of the package published on pub.dev.
- `connect_cli` now writes `minSdkVersion` 26 (was 21) into the app's `android/app/build.gradle` or `build.gradle.kts`, matching the plugin's Android minimum. Apps that an earlier `connect_cli` set to 21 are raised to 26 too; a value of 26 or higher is kept.
- Moved the plugin to `flutter_lints` 6 and removed the analyzer suppressions; `flutter analyze --fatal-infos` is clean.
- Android: `Connect.PushEnabled: true` in ConnectConfig.json selects `io.github.go-acoustic:connect-push-fcm` instead of `connect`, with the same version range, repositories and `AndroidVersion` pin; it brings `connect` and firebase-messaging with it. False or absent keeps `connect` only (after `connect_cli` has synced `true`, set it to false rather than deleting it). With push on, the app manifest gains the FCM service and the POST_NOTIFICATIONS and WAKE_LOCK permissions, and the app needs its own Firebase setup (google-services.json); enable it only together with that setup. iOS is unchanged.
- `example/connect_sample` follows the mobile E2E contract: Identity and Behaviour tabs, the Behaviour hub with Showcase and Verification, the identity-defaults card, contract ids through `Semantics(identifier:)`, the `connectProfile` launch argument (Android intent extra, iOS `-connectProfile`) and a ConnectConfig.json that posts to the E2E collector interceptor.
- `example/connect_sample` Showcase screen: tap counter, note and secret fields, custom event, nested and flat signals, handled exception, dialog, the Showcase detail chain to depth 5, the opaque replay modal, the Gestures button and the capture-control card; Verification gains the custom event and signal cards and the opaque and transparent replay modals. Each control carries its E2E contract id and shows its outcome on its result line.
- `example/connect_sample` adds the E2E Verification checks: Screen Views (the eleven screen-name cases, by navigation and by the direct screenview call, send all, quick visit, re-log, push next, back), Gestures from Showcase (long press, double tap, swipe, pinch, last-gesture line), the focus-events probe, the masked field, the accessibility-masking and masking-rules cards, and capture control. The plugin has no disable/enable, no screenview with a referrer and no null screen name; the capture card and the Screen Views screens say so. The sample's ConnectConfig.json gains the value and id masking rules of the other samples; the id rule does not apply in Flutter, whose MaskIdList matches widget paths, and the masking-rules card says so.
- Android: added JVM unit tests (Robolectric and Mockito) for the plugin's method-channel handler, run by Gradle's `testDebugUnitTest` through `example/connect_sample`.
- iOS: XCTest unit tests for the plugin's method channel in `example/connect_sample/ios/RunnerTests`: what every method the iOS plugin handles answers, an unknown method, and malformed arguments, and for the logging methods except `gesture` and `screenview` what they hand to the Connect SDK. The Jenkins stage `Test - iOS` runs them on a simulator and publishes the JUnit report.

Our environment for this release:

- Flutter SDK 3.50.2 (Android and iOS), 3.44.8 (Android)
- Visual Studio Code Version: 1.99.3 (Universal)
- Xcode 27.2
- MacOS 27.2.1
- iOS 15.1 to 26.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 26-36


Known Issues
- Setting iOS version results in `pod install` failure
- Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Text change event not supported yet.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.


## 2.41.12-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes:

- iOS: on a clean build the app's ConnectConfig.json (app key, post URL and the other keys) now reaches the configuration the SDK loads; before, the first build shipped an empty `{}` and the app did not post where configured. The build writes the config into the built `AcousticConnectConfig.bundle` and no longer rewrites the plugin's own `ios/AcousticConnectConfig.json`, so it also works from the read-only pub cache. The unused loose copy of `AcousticConnectConfig.json` in the plugin framework is removed. Without a ConnectConfig.json the plugin defaults apply, as before.
- iOS: the SDK now starts and posts. The plugin enabled it through the Obj-C `ConnectApplicationHelper enableFramework`, which fails on every Connect iOS SDK the podspec allows (`EOCore failed to enable`, nothing posted), because the pods ship no `EOCoreSettings.bundle`. It now takes the steps of the Swift `ConnectSDK.shared.enable(appKey:postURL:push:)` with push off, unless the SDK is already enabled: the SDK's defaults first, then `KillSwitchEnabled`, `KillSwitchMaxNumberOfTries`, `KillSwitchTimeInterval` and `KillSwitchTimeout` from ConnectConfig.json, then enable with its `AppKey` and `PostMessageUrl`. The kill-switch keys apply to the start-up check because they are set between the two steps. The other keys and the plugin's capture settings are set after enable, as the React Native wrapper does, because the defaults overwrite anything set before them. Keys the SDK reads only while it enables therefore have no effect on iOS: `KillSwitchUrl`, `DynamicConfigurationEnabled`, `DoPostOnIntervals` and `PostMessageTimeIntervals`; `ManualPostEnabled` does not change interval posting; `PostMessageLevelWiFi` and `PostMessageLevelCellular` apply from the next network change. Unless `KillSwitchEnabled` is `false`, the kill switch is checked at start-up, at the URL built from `PostMessageUrl` (`collectorPost` removed, `switch/<app key>` appended), so the collector must answer there, as the Connect collectors and the E2E interceptor do; without an answer the SDK stops capturing. The pod floor stays `>= 2.1.51`.
- iOS: at start-up the plugin logs one warning that names the keys in ConnectConfig.json that have no effect on iOS (`KillSwitchUrl`, `DynamicConfigurationEnabled`, `DoPostOnIntervals`, `PostMessageTimeIntervals`), so an ignored setting is visible.
- Android: `PluginConnect.connectVersion` and `PluginConnect.connectSessionId` now return the Connect SDK version and the current session id. Before, they always failed with a `MissingPluginException`, because their method names did not match the handler. On phones set to Turkish or Azerbaijani, calls whose method name has a capital I, such as `connectSessionId` and the config-item getters and setters, no longer fail, because the handler now lower-cases method names the same way in every language.

Improvements:

- Raised the minimum versions so the plugin builds on current Flutter: Flutter 3.44, Dart 3.12, Android minSdk 26 (compileSdk 36), iOS 15.1. Added the sample app `example/connect_sample`.
- Android: the Connect Android SDK is now a version range instead of the fixed 10.4.48: `[11.2.7, 12.0.0)` from Maven Central when `useRelease` is true, `[11.2.10-beta, 12.0.0)` with betas from go-acoustic/Android_Maven when it is false. `Connect.AndroidVersion` in ConnectConfig.json replaces the range; clear an old value such as '10.4.48' to get the range. The Sonatype staging repository is removed, and `connect_cli` no longer rewrites the plugin's build.gradle. Connect Android 11.x ships Java 21 bytecode, so the Android build needs JDK 21 or newer (the plugin still targets Java 17).
- iOS: the plugin podspec now requires the Connect iOS SDK `>= 2.1.51` (AcousticConnect or AcousticConnectDebug by `useRelease`). `Connect.iOSVersion` in ConnectConfig.json adds a second constraint instead of breaking `pod install`; an override below 2.1.51 is rejected (the lowest release `AcousticConnect` that matches is 2.2.2). Removed the stale `HEADER_SEARCH_PATHS` entry and the debug output from the podspec.
- Removed the legacy sample apps `example/gallery`, `example/gallery_app_clean` and `example/navigation_and_routing` with their Firebase files; `example/connect_sample` is the only sample app and is not part of the package published on pub.dev.
- `connect_cli` now writes `minSdkVersion` 26 (was 21) into the app's `android/app/build.gradle` or `build.gradle.kts`, matching the plugin's Android minimum. Apps that an earlier `connect_cli` set to 21 are raised to 26 too; a value of 26 or higher is kept.
- Moved the plugin to `flutter_lints` 6 and removed the analyzer suppressions; `flutter analyze --fatal-infos` is clean.
- Android: `Connect.PushEnabled: true` in ConnectConfig.json selects `io.github.go-acoustic:connect-push-fcm` instead of `connect`, with the same version range, repositories and `AndroidVersion` pin; it brings `connect` and firebase-messaging with it. False or absent keeps `connect` only (after `connect_cli` has synced `true`, set it to false rather than deleting it). With push on, the app manifest gains the FCM service and the POST_NOTIFICATIONS and WAKE_LOCK permissions, and the app needs its own Firebase setup (google-services.json); enable it only together with that setup. iOS is unchanged.
- `example/connect_sample` follows the mobile E2E contract: Identity and Behaviour tabs, the Behaviour hub with Showcase and Verification, the identity-defaults card, contract ids through `Semantics(identifier:)`, the `connectProfile` launch argument (Android intent extra, iOS `-connectProfile`) and a ConnectConfig.json that posts to the E2E collector interceptor.
- `example/connect_sample` Showcase screen: tap counter, note and secret fields, custom event, nested and flat signals, handled exception, dialog, the Showcase detail chain to depth 5, the opaque replay modal, the Gestures button and the capture-control card; Verification gains the custom event and signal cards and the opaque and transparent replay modals. Each control carries its E2E contract id and shows its outcome on its result line.
- `example/connect_sample` adds the E2E Verification checks: Screen Views (the eleven screen-name cases, by navigation and by the direct screenview call, send all, quick visit, re-log, push next, back), Gestures from Showcase (long press, double tap, swipe, pinch, last-gesture line), the focus-events probe, the masked field, the accessibility-masking and masking-rules cards, and capture control. The plugin has no disable/enable, no screenview with a referrer and no null screen name; the capture card and the Screen Views screens say so. The sample's ConnectConfig.json gains the value and id masking rules of the other samples; the id rule does not apply in Flutter, whose MaskIdList matches widget paths, and the masking-rules card says so.
- Android: added JVM unit tests (Robolectric and Mockito) for the plugin's method-channel handler, run by Gradle's `testDebugUnitTest` through `example/connect_sample`.

Our environment for this release:

- Flutter SDK 3.50.2 (Android and iOS), 3.44.8 (Android)
- Visual Studio Code Version: 1.99.3 (Universal)
- Xcode 27.2
- MacOS 27.2.1
- iOS 15.1 to 26.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 26-36


Known Issues
- Setting iOS version results in `pod install` failure
- Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Text change event not supported yet.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.


## 2.41.11-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes:

- iOS: on a clean build the app's ConnectConfig.json (app key, post URL and the other keys) now reaches the configuration the SDK loads; before, the first build shipped an empty `{}` and the app did not post where configured. The build writes the config into the built `AcousticConnectConfig.bundle` and no longer rewrites the plugin's own `ios/AcousticConnectConfig.json`, so it also works from the read-only pub cache. The unused loose copy of `AcousticConnectConfig.json` in the plugin framework is removed. Without a ConnectConfig.json the plugin defaults apply, as before.
- iOS: the SDK now starts and posts. The plugin enabled it through the Obj-C `ConnectApplicationHelper enableFramework`, which fails on every Connect iOS SDK the podspec allows (`EOCore failed to enable`, nothing posted), because the pods ship no `EOCoreSettings.bundle`. It now takes the steps of the Swift `ConnectSDK.shared.enable(appKey:postURL:push:)` with push off, unless the SDK is already enabled: the SDK's defaults first, then `KillSwitchEnabled`, `KillSwitchMaxNumberOfTries`, `KillSwitchTimeInterval` and `KillSwitchTimeout` from ConnectConfig.json, then enable with its `AppKey` and `PostMessageUrl`. The kill-switch keys apply to the start-up check because they are set between the two steps. The other keys and the plugin's capture settings are set after enable, as the React Native wrapper does, because the defaults overwrite anything set before them. Keys the SDK reads only while it enables therefore have no effect on iOS: `KillSwitchUrl`, `DynamicConfigurationEnabled`, `DoPostOnIntervals` and `PostMessageTimeIntervals`; `ManualPostEnabled` does not change interval posting; `PostMessageLevelWiFi` and `PostMessageLevelCellular` apply from the next network change. Unless `KillSwitchEnabled` is `false`, the kill switch is checked at start-up, at the URL built from `PostMessageUrl` (`collectorPost` removed, `switch/<app key>` appended), so the collector must answer there, as the Connect collectors and the E2E interceptor do; without an answer the SDK stops capturing. The pod floor stays `>= 2.1.51`.
- iOS: at start-up the plugin logs one warning that names the keys in ConnectConfig.json that have no effect on iOS (`KillSwitchUrl`, `DynamicConfigurationEnabled`, `DoPostOnIntervals`, `PostMessageTimeIntervals`), so an ignored setting is visible.

Improvements:

- Raised the minimum versions so the plugin builds on current Flutter: Flutter 3.44, Dart 3.12, Android minSdk 26 (compileSdk 36), iOS 15.1. Added the sample app `example/connect_sample`.
- Android: the Connect Android SDK is now a version range instead of the fixed 10.4.48: `[11.2.7, 12.0.0)` from Maven Central when `useRelease` is true, `[11.2.10-beta, 12.0.0)` with betas from go-acoustic/Android_Maven when it is false. `Connect.AndroidVersion` in ConnectConfig.json replaces the range; clear an old value such as '10.4.48' to get the range. The Sonatype staging repository is removed, and `connect_cli` no longer rewrites the plugin's build.gradle. Connect Android 11.x ships Java 21 bytecode, so the Android build needs JDK 21 or newer (the plugin still targets Java 17).
- iOS: the plugin podspec now requires the Connect iOS SDK `>= 2.1.51` (AcousticConnect or AcousticConnectDebug by `useRelease`). `Connect.iOSVersion` in ConnectConfig.json adds a second constraint instead of breaking `pod install`; an override below 2.1.51 is rejected (the lowest release `AcousticConnect` that matches is 2.2.2). Removed the stale `HEADER_SEARCH_PATHS` entry and the debug output from the podspec.
- Removed the legacy sample apps `example/gallery`, `example/gallery_app_clean` and `example/navigation_and_routing` with their Firebase files; `example/connect_sample` is the only sample app and is not part of the package published on pub.dev.
- `connect_cli` now writes `minSdkVersion` 26 (was 21) into the app's `android/app/build.gradle` or `build.gradle.kts`, matching the plugin's Android minimum. Apps that an earlier `connect_cli` set to 21 are raised to 26 too; a value of 26 or higher is kept.
- Moved the plugin to `flutter_lints` 6 and removed the analyzer suppressions; `flutter analyze --fatal-infos` is clean.
- Android: `Connect.PushEnabled: true` in ConnectConfig.json selects `io.github.go-acoustic:connect-push-fcm` instead of `connect`, with the same version range, repositories and `AndroidVersion` pin; it brings `connect` and firebase-messaging with it. False or absent keeps `connect` only (after `connect_cli` has synced `true`, set it to false rather than deleting it). With push on, the app manifest gains the FCM service and the POST_NOTIFICATIONS and WAKE_LOCK permissions, and the app needs its own Firebase setup (google-services.json); enable it only together with that setup. iOS is unchanged.
- `example/connect_sample` follows the mobile E2E contract: Identity and Behaviour tabs, the Behaviour hub with Showcase and Verification, the identity-defaults card, contract ids through `Semantics(identifier:)`, the `connectProfile` launch argument (Android intent extra, iOS `-connectProfile`) and a ConnectConfig.json that posts to the E2E collector interceptor.
- `example/connect_sample` Showcase screen: tap counter, note and secret fields, custom event, nested and flat signals, handled exception, dialog, the Showcase detail chain to depth 5, the opaque replay modal, the Gestures button and the capture-control card; Verification gains the custom event and signal cards and the opaque and transparent replay modals. Each control carries its E2E contract id and shows its outcome on its result line.
- `example/connect_sample` adds the E2E Verification checks: Screen Views (the eleven screen-name cases, by navigation and by the direct screenview call, send all, quick visit, re-log, push next, back), Gestures from Showcase (long press, double tap, swipe, pinch, last-gesture line), the focus-events probe, the masked field, the accessibility-masking and masking-rules cards, and capture control. The plugin has no disable/enable, no screenview with a referrer and no null screen name; the capture card and the Screen Views screens say so. The sample's ConnectConfig.json gains the value and id masking rules of the other samples; the id rule does not apply in Flutter, whose MaskIdList matches widget paths, and the masking-rules card says so.

Our environment for this release:

- Flutter SDK 3.50.2 (Android and iOS), 3.44.8 (Android)
- Visual Studio Code Version: 1.99.3 (Universal)
- Xcode 27.2
- MacOS 27.2.1
- iOS 15.1 to 26.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 26-36


Known Issues
- Setting iOS version results in `pod install` failure
- Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Text change event not supported yet.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.


## 2.41.10-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes:

- iOS: on a clean build the app's ConnectConfig.json (app key, post URL and the other keys) now reaches the configuration the SDK loads; before, the first build shipped an empty `{}` and the app did not post where configured. The build writes the config into the built `AcousticConnectConfig.bundle` and no longer rewrites the plugin's own `ios/AcousticConnectConfig.json`, so it also works from the read-only pub cache. The unused loose copy of `AcousticConnectConfig.json` in the plugin framework is removed. Without a ConnectConfig.json the plugin defaults apply, as before.
- iOS: the SDK now starts and posts. The plugin enabled it through the Obj-C `ConnectApplicationHelper enableFramework`, which fails on every Connect iOS SDK the podspec allows (`EOCore failed to enable`, nothing posted), because the pods ship no `EOCoreSettings.bundle`. It now takes the steps of the Swift `ConnectSDK.shared.enable(appKey:postURL:push:)` with push off, unless the SDK is already enabled: the SDK's defaults first, then `KillSwitchEnabled`, `KillSwitchMaxNumberOfTries`, `KillSwitchTimeInterval` and `KillSwitchTimeout` from ConnectConfig.json, then enable with its `AppKey` and `PostMessageUrl`. The kill-switch keys apply to the start-up check because they are set between the two steps. The other keys and the plugin's capture settings are set after enable, as the React Native wrapper does, because the defaults overwrite anything set before them. Keys the SDK reads only while it enables therefore have no effect on iOS: `KillSwitchUrl`, `DynamicConfigurationEnabled`, `DoPostOnIntervals` and `PostMessageTimeIntervals`; `ManualPostEnabled` does not change interval posting; `PostMessageLevelWiFi` and `PostMessageLevelCellular` apply from the next network change. Unless `KillSwitchEnabled` is `false`, the kill switch is checked at start-up, at the URL built from `PostMessageUrl` (`collectorPost` removed, `switch/<app key>` appended), so the collector must answer there, as the Connect collectors and the E2E interceptor do; without an answer the SDK stops capturing. The pod floor stays `>= 2.1.51`.
- iOS: at start-up the plugin logs one warning that names the keys in ConnectConfig.json that have no effect on iOS (`KillSwitchUrl`, `DynamicConfigurationEnabled`, `DoPostOnIntervals`, `PostMessageTimeIntervals`), so an ignored setting is visible.

Improvements:

- Raised the minimum versions so the plugin builds on current Flutter: Flutter 3.44, Dart 3.12, Android minSdk 26 (compileSdk 36), iOS 15.1. Added the sample app `example/connect_sample`.
- Android: the Connect Android SDK is now a version range instead of the fixed 10.4.48: `[11.2.7, 12.0.0)` from Maven Central when `useRelease` is true, `[11.2.10-beta, 12.0.0)` with betas from go-acoustic/Android_Maven when it is false. `Connect.AndroidVersion` in ConnectConfig.json replaces the range; clear an old value such as '10.4.48' to get the range. The Sonatype staging repository is removed, and `connect_cli` no longer rewrites the plugin's build.gradle. Connect Android 11.x ships Java 21 bytecode, so the Android build needs JDK 21 or newer (the plugin still targets Java 17).
- iOS: the plugin podspec now requires the Connect iOS SDK `>= 2.1.51` (AcousticConnect or AcousticConnectDebug by `useRelease`). `Connect.iOSVersion` in ConnectConfig.json adds a second constraint instead of breaking `pod install`; an override below 2.1.51 is rejected (the lowest release `AcousticConnect` that matches is 2.2.2). Removed the stale `HEADER_SEARCH_PATHS` entry and the debug output from the podspec.
- Moved the plugin to `flutter_lints` 6 and removed the analyzer suppressions; `flutter analyze --fatal-infos` is clean.
- Android: `Connect.PushEnabled: true` in ConnectConfig.json selects `io.github.go-acoustic:connect-push-fcm` instead of `connect`, with the same version range, repositories and `AndroidVersion` pin; it brings `connect` and firebase-messaging with it. False or absent keeps `connect` only (after `connect_cli` has synced `true`, set it to false rather than deleting it). With push on, the app manifest gains the FCM service and the POST_NOTIFICATIONS and WAKE_LOCK permissions, and the app needs its own Firebase setup (google-services.json); enable it only together with that setup. iOS is unchanged.
- `example/connect_sample` follows the mobile E2E contract: Identity and Behaviour tabs, the Behaviour hub with Showcase and Verification, the identity-defaults card, contract ids through `Semantics(identifier:)`, the `connectProfile` launch argument (Android intent extra, iOS `-connectProfile`) and a ConnectConfig.json that posts to the E2E collector interceptor.
- `example/connect_sample` Showcase screen: tap counter, note and secret fields, custom event, nested and flat signals, handled exception, dialog, the Showcase detail chain to depth 5, the opaque replay modal, the Gestures button and the capture-control card; Verification gains the custom event and signal cards and the opaque and transparent replay modals. Each control carries its E2E contract id and shows its outcome on its result line.
- `example/connect_sample` adds the E2E Verification checks: Screen Views (the eleven screen-name cases, by navigation and by the direct screenview call, send all, quick visit, re-log, push next, back), Gestures from Showcase (long press, double tap, swipe, pinch, last-gesture line), the focus-events probe, the masked field, the accessibility-masking and masking-rules cards, and capture control. The plugin has no disable/enable, no screenview with a referrer and no null screen name; the capture card and the Screen Views screens say so. The sample's ConnectConfig.json gains the value and id masking rules of the other samples; the id rule does not apply in Flutter, whose MaskIdList matches widget paths, and the masking-rules card says so.

Our environment for this release:

- Flutter SDK 3.50.2 (Android and iOS), 3.44.8 (Android)
- Visual Studio Code Version: 1.99.3 (Universal)
- Xcode 27.2
- MacOS 27.2.1
- iOS 15.1 to 26.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 26-36


Known Issues
- Setting iOS version results in `pod install` failure
- The legacy sample apps (example/gallery, example/gallery_app_clean, example/navigation_and_routing) have build issues with current Flutter; use example/connect_sample.
- Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Text change event not supported yet.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.


## 2.41.9-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes:

- iOS: on a clean build the app's ConnectConfig.json (app key, post URL and the other keys) now reaches the configuration the SDK loads; before, the first build shipped an empty `{}` and the app did not post where configured. The build writes the config into the built `AcousticConnectConfig.bundle` and no longer rewrites the plugin's own `ios/AcousticConnectConfig.json`, so it also works from the read-only pub cache. The unused loose copy of `AcousticConnectConfig.json` in the plugin framework is removed. Without a ConnectConfig.json the plugin defaults apply, as before.
- iOS: the SDK now starts and posts. The plugin enabled it through the Obj-C `ConnectApplicationHelper enableFramework`, which fails on every Connect iOS SDK the podspec allows (`EOCore failed to enable`, nothing posted), because the pods ship no `EOCoreSettings.bundle`. It now takes the steps of the Swift `ConnectSDK.shared.enable(appKey:postURL:push:)` with push off, unless the SDK is already enabled: the SDK's defaults first, then `KillSwitchEnabled`, `KillSwitchMaxNumberOfTries`, `KillSwitchTimeInterval` and `KillSwitchTimeout` from ConnectConfig.json, then enable with its `AppKey` and `PostMessageUrl`. The kill-switch keys apply to the start-up check because they are set between the two steps. The other keys and the plugin's capture settings are set after enable, as the React Native wrapper does, because the defaults overwrite anything set before them. Keys the SDK reads only while it enables therefore have no effect on iOS: `KillSwitchUrl`, `DynamicConfigurationEnabled`, `DoPostOnIntervals` and `PostMessageTimeIntervals`; `ManualPostEnabled` does not change interval posting; `PostMessageLevelWiFi` and `PostMessageLevelCellular` apply from the next network change. Unless `KillSwitchEnabled` is `false`, the kill switch is checked at start-up, at the URL built from `PostMessageUrl` (`collectorPost` removed, `switch/<app key>` appended), so the collector must answer there, as the Connect collectors and the E2E interceptor do; without an answer the SDK stops capturing. The pod floor stays `>= 2.1.51`.
- iOS: at start-up the plugin logs one warning that names the keys in ConnectConfig.json that have no effect on iOS (`KillSwitchUrl`, `DynamicConfigurationEnabled`, `DoPostOnIntervals`, `PostMessageTimeIntervals`), so an ignored setting is visible.

Improvements:

- Raised the minimum versions so the plugin builds on current Flutter: Flutter 3.44, Dart 3.12, Android minSdk 26 (compileSdk 36), iOS 15.1. Added the sample app `example/connect_sample`.
- Android: the Connect Android SDK is now a version range instead of the fixed 10.4.48: `[11.2.7, 12.0.0)` from Maven Central when `useRelease` is true, `[11.2.10-beta, 12.0.0)` with betas from go-acoustic/Android_Maven when it is false. `Connect.AndroidVersion` in ConnectConfig.json replaces the range; clear an old value such as '10.4.48' to get the range. The Sonatype staging repository is removed, and `connect_cli` no longer rewrites the plugin's build.gradle. Connect Android 11.x ships Java 21 bytecode, so the Android build needs JDK 21 or newer (the plugin still targets Java 17).
- iOS: the plugin podspec now requires the Connect iOS SDK `>= 2.1.51` (AcousticConnect or AcousticConnectDebug by `useRelease`). `Connect.iOSVersion` in ConnectConfig.json adds a second constraint instead of breaking `pod install`; an override below 2.1.51 is rejected (the lowest release `AcousticConnect` that matches is 2.2.2). Removed the stale `HEADER_SEARCH_PATHS` entry and the debug output from the podspec.
- Moved the plugin to `flutter_lints` 6 and removed the analyzer suppressions; `flutter analyze --fatal-infos` is clean.
- Android: `Connect.PushEnabled: true` in ConnectConfig.json selects `io.github.go-acoustic:connect-push-fcm` instead of `connect`, with the same version range, repositories and `AndroidVersion` pin; it brings `connect` and firebase-messaging with it. False or absent keeps `connect` only (after `connect_cli` has synced `true`, set it to false rather than deleting it). With push on, the app manifest gains the FCM service and the POST_NOTIFICATIONS and WAKE_LOCK permissions, and the app needs its own Firebase setup (google-services.json); enable it only together with that setup. iOS is unchanged.
- `example/connect_sample` follows the mobile E2E contract: Identity and Behaviour tabs, the Behaviour hub with Showcase and Verification, the identity-defaults card, contract ids through `Semantics(identifier:)`, the `connectProfile` launch argument (Android intent extra, iOS `-connectProfile`) and a ConnectConfig.json that posts to the E2E collector interceptor.
- `example/connect_sample` Showcase screen: tap counter, note and secret fields, custom event, nested and flat signals, handled exception, dialog, the Showcase detail chain to depth 5, the opaque replay modal, the Gestures button and the capture-control card; Verification gains the custom event and signal cards and the opaque and transparent replay modals. Each control carries its E2E contract id and shows its outcome on its result line.
- `example/connect_sample` adds the E2E Verification checks: Screen Views (the eleven screen-name cases, by navigation and by the direct screenview call, send all, quick visit, re-log, push next, back), Gestures from Showcase (long press, double tap, swipe, pinch, last-gesture line), the focus-events probe, the masked field, the accessibility-masking and masking-rules cards, and capture control. The plugin has no disable/enable, no screenview with a referrer and no null screen name; the capture card and the Screen Views screens say so. The sample's ConnectConfig.json gains the value and id masking rules of the other samples; the id rule does not apply in Flutter, whose MaskIdList matches widget paths, and the masking-rules card says so.

Our environment for this release:

- Flutter SDK 3.50.2 (Android and iOS), 3.44.8 (Android)
- Visual Studio Code Version: 1.99.3 (Universal)
- Xcode 27.2
- MacOS 27.2.1
- iOS 15.1 to 26.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 26-36


Known Issues
- Setting iOS version results in `pod install` failure
- The legacy sample apps (example/gallery, example/gallery_app_clean, example/navigation_and_routing) have build issues with current Flutter; use example/connect_sample.
- Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Text change event not supported yet.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.


## 2.41.8-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes:

- iOS: on a clean build the app's ConnectConfig.json (app key, post URL and the other keys) now reaches the configuration the SDK loads; before, the first build shipped an empty `{}` and the app did not post where configured. The build writes the config into the built `AcousticConnectConfig.bundle` and no longer rewrites the plugin's own `ios/AcousticConnectConfig.json`, so it also works from the read-only pub cache. The unused loose copy of `AcousticConnectConfig.json` in the plugin framework is removed. Without a ConnectConfig.json the plugin defaults apply, as before.

Improvements:

- Raised the minimum versions so the plugin builds on current Flutter: Flutter 3.44, Dart 3.12, Android minSdk 26 (compileSdk 36), iOS 15.1. Added the sample app `example/connect_sample`.
- Android: the Connect Android SDK is now a version range instead of the fixed 10.4.48: `[11.2.7, 12.0.0)` from Maven Central when `useRelease` is true, `[11.2.10-beta, 12.0.0)` with betas from go-acoustic/Android_Maven when it is false. `Connect.AndroidVersion` in ConnectConfig.json replaces the range; clear an old value such as '10.4.48' to get the range. The Sonatype staging repository is removed, and `connect_cli` no longer rewrites the plugin's build.gradle. Connect Android 11.x ships Java 21 bytecode, so the Android build needs JDK 21 or newer (the plugin still targets Java 17).
- iOS: the plugin podspec now requires the Connect iOS SDK `>= 2.1.51` (AcousticConnect or AcousticConnectDebug by `useRelease`). `Connect.iOSVersion` in ConnectConfig.json adds a second constraint instead of breaking `pod install`; an override below 2.1.51 is rejected (the lowest release `AcousticConnect` that matches is 2.2.2). Removed the stale `HEADER_SEARCH_PATHS` entry and the debug output from the podspec.
- Moved the plugin to `flutter_lints` 6 and removed the analyzer suppressions; `flutter analyze --fatal-infos` is clean.
- Android: `Connect.PushEnabled: true` in ConnectConfig.json selects `io.github.go-acoustic:connect-push-fcm` instead of `connect`, with the same version range, repositories and `AndroidVersion` pin; it brings `connect` and firebase-messaging with it. False or absent keeps `connect` only (after `connect_cli` has synced `true`, set it to false rather than deleting it). With push on, the app manifest gains the FCM service and the POST_NOTIFICATIONS and WAKE_LOCK permissions, and the app needs its own Firebase setup (google-services.json); enable it only together with that setup. iOS is unchanged.
- `example/connect_sample` follows the mobile E2E contract: Identity and Behaviour tabs, the Behaviour hub with Showcase and Verification, the identity-defaults card, contract ids through `Semantics(identifier:)`, the `connectProfile` launch argument (Android intent extra, iOS `-connectProfile`) and a ConnectConfig.json that posts to the E2E collector interceptor.
- `example/connect_sample` Showcase screen: tap counter, note and secret fields, custom event, nested and flat signals, handled exception, dialog, the Showcase detail chain to depth 5, the opaque replay modal, the Gestures button and the capture-control card; Verification gains the custom event and signal cards and the opaque and transparent replay modals. Each control carries its E2E contract id and shows its outcome on its result line.
- `example/connect_sample` adds the E2E Verification checks: Screen Views (the eleven screen-name cases, by navigation and by the direct screenview call, send all, quick visit, re-log, push next, back), Gestures from Showcase (long press, double tap, swipe, pinch, last-gesture line), the focus-events probe, the masked field, the accessibility-masking and masking-rules cards, and capture control. The plugin has no disable/enable, no screenview with a referrer and no null screen name; the capture card and the Screen Views screens say so. The sample's ConnectConfig.json gains the value and id masking rules of the other samples; the id rule does not apply in Flutter, whose MaskIdList matches widget paths, and the masking-rules card says so.

Our environment for this release:

- Flutter SDK 3.50.2 (Android and iOS), 3.44.8 (Android)
- Visual Studio Code Version: 1.99.3 (Universal)
- Xcode 27.2
- MacOS 27.2.1
- iOS 15.1 to 26.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 26-36


Known Issues
- Setting iOS version results in `pod install` failure
- The legacy sample apps (example/gallery, example/gallery_app_clean, example/navigation_and_routing) have build issues with current Flutter; use example/connect_sample.
- Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Text change event not supported yet.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.


## 2.41.7-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes:

- iOS: on a clean build the app's ConnectConfig.json (app key, post URL and the other keys) now reaches the configuration the SDK loads; before, the first build shipped an empty `{}` and the app did not post where configured. The build writes the config into the built `AcousticConnectConfig.bundle` and no longer rewrites the plugin's own `ios/AcousticConnectConfig.json`, so it also works from the read-only pub cache. The unused loose copy of `AcousticConnectConfig.json` in the plugin framework is removed. Without a ConnectConfig.json the plugin defaults apply, as before.

Improvements:

- Raised the minimum versions so the plugin builds on current Flutter: Flutter 3.44, Dart 3.12, Android minSdk 26 (compileSdk 36), iOS 15.1. Added the sample app `example/connect_sample`.
- Android: the Connect Android SDK is now a version range instead of the fixed 10.4.48: `[11.2.7, 12.0.0)` from Maven Central when `useRelease` is true, `[11.2.10-beta, 12.0.0)` with betas from go-acoustic/Android_Maven when it is false. `Connect.AndroidVersion` in ConnectConfig.json replaces the range; clear an old value such as '10.4.48' to get the range. The Sonatype staging repository is removed, and `connect_cli` no longer rewrites the plugin's build.gradle. Connect Android 11.x ships Java 21 bytecode, so the Android build needs JDK 21 or newer (the plugin still targets Java 17).
- iOS: the plugin podspec now requires the Connect iOS SDK `>= 2.1.51` (AcousticConnect or AcousticConnectDebug by `useRelease`). `Connect.iOSVersion` in ConnectConfig.json adds a second constraint instead of breaking `pod install`; an override below 2.1.51 is rejected (the lowest release `AcousticConnect` that matches is 2.2.2). Removed the stale `HEADER_SEARCH_PATHS` entry and the debug output from the podspec.
- Moved the plugin to `flutter_lints` 6 and removed the analyzer suppressions; `flutter analyze --fatal-infos` is clean.
- Android: `Connect.PushEnabled: true` in ConnectConfig.json selects `io.github.go-acoustic:connect-push-fcm` instead of `connect`, with the same version range, repositories and `AndroidVersion` pin; it brings `connect` and firebase-messaging with it. False or absent keeps `connect` only (after `connect_cli` has synced `true`, set it to false rather than deleting it). With push on, the app manifest gains the FCM service and the POST_NOTIFICATIONS and WAKE_LOCK permissions, and the app needs its own Firebase setup (google-services.json); enable it only together with that setup. iOS is unchanged.
- `example/connect_sample` follows the mobile E2E contract: Identity and Behaviour tabs, the Behaviour hub with Showcase and Verification, the identity-defaults card, contract ids through `Semantics(identifier:)`, the `connectProfile` launch argument (Android intent extra, iOS `-connectProfile`) and a ConnectConfig.json that posts to the E2E collector interceptor.
- `example/connect_sample` adds the E2E Verification checks: Screen Views (the eleven screen-name cases, by navigation and by the direct screenview call, send all, quick visit, re-log, push next, back), Gestures from Showcase (long press, double tap, swipe, pinch, last-gesture line), the focus-events probe, the masked field, the accessibility-masking and masking-rules cards, and capture control. The plugin has no disable/enable, no screenview with a referrer and no null screen name; the capture card and the Screen Views screens say so. The sample's ConnectConfig.json gains the value and id masking rules of the other samples; the id rule does not apply in Flutter, whose MaskIdList matches widget paths, and the masking-rules card says so.

Our environment for this release:

- Flutter SDK 3.50.2 (Android and iOS), 3.44.8 (Android)
- Visual Studio Code Version: 1.99.3 (Universal)
- Xcode 27.2
- MacOS 27.2.1
- iOS 15.1 to 26.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 26-36


Known Issues
- Setting iOS version results in `pod install` failure
- The legacy sample apps (example/gallery, example/gallery_app_clean, example/navigation_and_routing) have build issues with current Flutter; use example/connect_sample.
- Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Text change event not supported yet.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.


## 2.41.6-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes:

- None.

Improvements:

- Raised the minimum versions so the plugin builds on current Flutter: Flutter 3.44, Dart 3.12, Android minSdk 26 (compileSdk 36), iOS 15.1. Added the sample app `example/connect_sample`.
- Android: the Connect Android SDK is now a version range instead of the fixed 10.4.48: `[11.2.7, 12.0.0)` from Maven Central when `useRelease` is true, `[11.2.10-beta, 12.0.0)` with betas from go-acoustic/Android_Maven when it is false. `Connect.AndroidVersion` in ConnectConfig.json replaces the range; clear an old value such as '10.4.48' to get the range. The Sonatype staging repository is removed, and `connect_cli` no longer rewrites the plugin's build.gradle. Connect Android 11.x ships Java 21 bytecode, so the Android build needs JDK 21 or newer (the plugin still targets Java 17).
- iOS: the plugin podspec now requires the Connect iOS SDK `>= 2.1.51` (AcousticConnect or AcousticConnectDebug by `useRelease`). `Connect.iOSVersion` in ConnectConfig.json adds a second constraint instead of breaking `pod install`; an override below 2.1.51 is rejected (the lowest release `AcousticConnect` that matches is 2.2.2). Removed the stale `HEADER_SEARCH_PATHS` entry and the debug output from the podspec.
- Moved the plugin to `flutter_lints` 6 and removed the analyzer suppressions; `flutter analyze --fatal-infos` is clean.
- Android: `Connect.PushEnabled: true` in ConnectConfig.json selects `io.github.go-acoustic:connect-push-fcm` instead of `connect`, with the same version range, repositories and `AndroidVersion` pin; it brings `connect` and firebase-messaging with it. False or absent keeps `connect` only (after `connect_cli` has synced `true`, set it to false rather than deleting it). With push on, the app manifest gains the FCM service and the POST_NOTIFICATIONS and WAKE_LOCK permissions, and the app needs its own Firebase setup (google-services.json); enable it only together with that setup. iOS is unchanged.
- `example/connect_sample` follows the mobile E2E contract: Identity and Behaviour tabs, the Behaviour hub with Showcase and Verification, the identity-defaults card, contract ids through `Semantics(identifier:)`, the `connectProfile` launch argument (Android intent extra, iOS `-connectProfile`) and a ConnectConfig.json that posts to the E2E collector interceptor.
- `example/connect_sample` adds the E2E Verification checks: Screen Views (the eleven screen-name cases, by navigation and by the direct screenview call, send all, quick visit, re-log, push next, back), Gestures from Showcase (long press, double tap, swipe, pinch, last-gesture line), the focus-events probe, the masked field, the accessibility-masking and masking-rules cards, and capture control. The plugin has no disable/enable, no screenview with a referrer and no null screen name; the capture card and the Screen Views screens say so. The sample's ConnectConfig.json gains the value and id masking rules of the other samples; the id rule does not apply in Flutter, whose MaskIdList matches widget paths, and the masking-rules card says so.

Our environment for this release:

- Flutter SDK 3.50.2 (Android and iOS), 3.44.8 (Android)
- Visual Studio Code Version: 1.99.3 (Universal)
- Xcode 27.2
- MacOS 27.2.1
- iOS 15.1 to 26.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 26-36


Known Issues
- Setting iOS version results in `pod install` failure
- The legacy sample apps (example/gallery, example/gallery_app_clean, example/navigation_and_routing) have build issues with current Flutter; use example/connect_sample.
- Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Text change event not supported yet.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.


## 2.41.5-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes:

- None.

Improvements:

- Raised the minimum versions so the plugin builds on current Flutter: Flutter 3.44, Dart 3.12, Android minSdk 26 (compileSdk 36), iOS 15.1. Added the sample app `example/connect_sample`.
- Android: the Connect Android SDK is now a version range instead of the fixed 10.4.48: `[11.2.7, 12.0.0)` from Maven Central when `useRelease` is true, `[11.2.10-beta, 12.0.0)` with betas from go-acoustic/Android_Maven when it is false. `Connect.AndroidVersion` in ConnectConfig.json replaces the range; clear an old value such as '10.4.48' to get the range. The Sonatype staging repository is removed, and `connect_cli` no longer rewrites the plugin's build.gradle. Connect Android 11.x ships Java 21 bytecode, so the Android build needs JDK 21 or newer (the plugin still targets Java 17).
- iOS: the plugin podspec now requires the Connect iOS SDK `>= 2.1.51` (AcousticConnect or AcousticConnectDebug by `useRelease`). `Connect.iOSVersion` in ConnectConfig.json adds a second constraint instead of breaking `pod install`; an override below 2.1.51 is rejected (the lowest release `AcousticConnect` that matches is 2.2.2). Removed the stale `HEADER_SEARCH_PATHS` entry and the debug output from the podspec.
- Moved the plugin to `flutter_lints` 6 and removed the analyzer suppressions; `flutter analyze --fatal-infos` is clean.
- Android: `Connect.PushEnabled: true` in ConnectConfig.json selects `io.github.go-acoustic:connect-push-fcm` instead of `connect`, with the same version range, repositories and `AndroidVersion` pin; it brings `connect` and firebase-messaging with it. False or absent keeps `connect` only (after `connect_cli` has synced `true`, set it to false rather than deleting it). With push on, the app manifest gains the FCM service and the POST_NOTIFICATIONS and WAKE_LOCK permissions, and the app needs its own Firebase setup (google-services.json); enable it only together with that setup. iOS is unchanged.
- `example/connect_sample` follows the mobile E2E contract: Identity and Behaviour tabs, the Behaviour hub with Showcase and Verification, the identity-defaults card, contract ids through `Semantics(identifier:)`, the `connectProfile` launch argument (Android intent extra, iOS `-connectProfile`) and a ConnectConfig.json that posts to the E2E collector interceptor.
- `example/connect_sample` adds the E2E Verification checks: Screen Views (the eleven screen-name cases, by navigation and by the direct screenview call, send all, quick visit, re-log, push next, back), Gestures from Showcase (long press, double tap, swipe, pinch, last-gesture line), the focus-events probe, the masked field, the accessibility-masking and masking-rules cards, and capture control. The plugin has no disable/enable, no screenview with a referrer and no null screen name; the capture card and the Screen Views screens say so. The sample's ConnectConfig.json gains the value and id masking rules of the other samples; the id rule does not apply in Flutter, whose MaskIdList matches widget paths, and the masking-rules card says so.

Our environment for this release:

- Flutter SDK 3.50.2 (Android and iOS), 3.44.8 (Android)
- Visual Studio Code Version: 1.99.3 (Universal)
- Xcode 27.2
- MacOS 27.2.1
- iOS 15.1 to 26.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 26-36


Known Issues
- Setting iOS version results in `pod install` failure
- The legacy sample apps (example/gallery, example/gallery_app_clean, example/navigation_and_routing) have build issues with current Flutter; use example/connect_sample.
- Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Text change event not supported yet.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.


## 2.41.4-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes:

- None.

Improvements:

- Raised the minimum versions so the plugin builds on current Flutter: Flutter 3.44, Dart 3.12, Android minSdk 26 (compileSdk 36), iOS 15.1. Added the sample app `example/connect_sample`.
- Android: the Connect Android SDK is now a version range instead of the fixed 10.4.48: `[11.2.7, 12.0.0)` from Maven Central when `useRelease` is true, `[11.2.10-beta, 12.0.0)` with betas from go-acoustic/Android_Maven when it is false. `Connect.AndroidVersion` in ConnectConfig.json replaces the range; clear an old value such as '10.4.48' to get the range. The Sonatype staging repository is removed, and `connect_cli` no longer rewrites the plugin's build.gradle. Connect Android 11.x ships Java 21 bytecode, so the Android build needs JDK 21 or newer (the plugin still targets Java 17).
- iOS: the plugin podspec now requires the Connect iOS SDK `>= 2.1.51` (AcousticConnect or AcousticConnectDebug by `useRelease`). `Connect.iOSVersion` in ConnectConfig.json adds a second constraint instead of breaking `pod install`; an override below 2.1.51 is rejected (the lowest release `AcousticConnect` that matches is 2.2.2). Removed the stale `HEADER_SEARCH_PATHS` entry and the debug output from the podspec.
- Moved the plugin to `flutter_lints` 6 and removed the analyzer suppressions; `flutter analyze --fatal-infos` is clean.
- Android: `Connect.PushEnabled: true` in ConnectConfig.json selects `io.github.go-acoustic:connect-push-fcm` instead of `connect`, with the same version range, repositories and `AndroidVersion` pin; it brings `connect` and firebase-messaging with it. False or absent keeps `connect` only (after `connect_cli` has synced `true`, set it to false rather than deleting it). With push on, the app manifest gains the FCM service and the POST_NOTIFICATIONS and WAKE_LOCK permissions, and the app needs its own Firebase setup (google-services.json); enable it only together with that setup. iOS is unchanged.
- `example/connect_sample` follows the mobile E2E contract: Identity and Behaviour tabs, the Behaviour hub with Showcase and Verification, the identity-defaults card, contract ids through `Semantics(identifier:)`, the `connectProfile` launch argument (Android intent extra, iOS `-connectProfile`) and a ConnectConfig.json that posts to the E2E collector interceptor.

Our environment for this release:

- Flutter SDK 3.50.2 (Android and iOS), 3.44.8 (Android)
- Visual Studio Code Version: 1.99.3 (Universal)
- Xcode 27.2
- MacOS 27.2.1
- iOS 15.1 to 26.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 26-36


Known Issues
- Setting iOS version results in `pod install` failure
- The legacy sample apps (example/gallery, example/gallery_app_clean, example/navigation_and_routing) have build issues with current Flutter; use example/connect_sample.
- Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Text change event not supported yet.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.


## 2.41.3-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes:

- None.

Improvements:

- Raised the minimum versions so the plugin builds on current Flutter: Flutter 3.44, Dart 3.12, Android minSdk 26 (compileSdk 36), iOS 15.1. Added the sample app `example/connect_sample`.
- Android: the Connect Android SDK is now a version range instead of the fixed 10.4.48: `[11.2.7, 12.0.0)` from Maven Central when `useRelease` is true, `[11.2.10-beta, 12.0.0)` with betas from go-acoustic/Android_Maven when it is false. `Connect.AndroidVersion` in ConnectConfig.json replaces the range; clear an old value such as '10.4.48' to get the range. The Sonatype staging repository is removed, and `connect_cli` no longer rewrites the plugin's build.gradle. Connect Android 11.x ships Java 21 bytecode, so the Android build needs JDK 21 or newer (the plugin still targets Java 17).
- iOS: the plugin podspec now requires the Connect iOS SDK `>= 2.1.51` (AcousticConnect or AcousticConnectDebug by `useRelease`). `Connect.iOSVersion` in ConnectConfig.json adds a second constraint instead of breaking `pod install`; an override below 2.1.51 is rejected (the lowest release `AcousticConnect` that matches is 2.2.2). Removed the stale `HEADER_SEARCH_PATHS` entry and the debug output from the podspec.
- Moved the plugin to `flutter_lints` 6 and removed the analyzer suppressions; `flutter analyze --fatal-infos` is clean.
- Android: `Connect.PushEnabled: true` in ConnectConfig.json selects `io.github.go-acoustic:connect-push-fcm` instead of `connect`, with the same version range, repositories and `AndroidVersion` pin; it brings `connect` and firebase-messaging with it. False or absent keeps `connect` only (after `connect_cli` has synced `true`, set it to false rather than deleting it). With push on, the app manifest gains the FCM service and the POST_NOTIFICATIONS and WAKE_LOCK permissions, and the app needs its own Firebase setup (google-services.json); enable it only together with that setup. iOS is unchanged.
- `example/connect_sample` follows the mobile E2E contract: Identity and Behaviour tabs, the Behaviour hub with Showcase and Verification, the identity-defaults card, contract ids through `Semantics(identifier:)`, the `connectProfile` launch argument (Android intent extra, iOS `-connectProfile`) and a ConnectConfig.json that posts to the E2E collector interceptor.

Our environment for this release:

- Flutter SDK 3.50.2 (Android and iOS), 3.44.8 (Android)
- Visual Studio Code Version: 1.99.3 (Universal)
- Xcode 27.2
- MacOS 27.2.1
- iOS 15.1 to 26.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 26-36


Known Issues
- Setting iOS version results in `pod install` failure
- The legacy sample apps (example/gallery, example/gallery_app_clean, example/navigation_and_routing) have build issues with current Flutter; use example/connect_sample.
- Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Text change event not supported yet.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.


## 2.41.2-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes:

- None.

Improvements:

- Raised the minimum versions so the plugin builds on current Flutter: Flutter 3.44, Dart 3.12, Android minSdk 26 (compileSdk 36), iOS 15.1. Added the sample app `example/connect_sample`.
- Android: the Connect Android SDK is now a version range instead of the fixed 10.4.48: `[11.2.7, 12.0.0)` from Maven Central when `useRelease` is true, `[11.2.10-beta, 12.0.0)` with betas from go-acoustic/Android_Maven when it is false. `Connect.AndroidVersion` in ConnectConfig.json replaces the range; clear an old value such as '10.4.48' to get the range. The Sonatype staging repository is removed, and `connect_cli` no longer rewrites the plugin's build.gradle. Connect Android 11.x ships Java 21 bytecode, so the Android build needs JDK 21 or newer (the plugin still targets Java 17).
- iOS: the plugin podspec now requires the Connect iOS SDK `>= 2.1.51` (AcousticConnect or AcousticConnectDebug by `useRelease`). `Connect.iOSVersion` in ConnectConfig.json adds a second constraint instead of breaking `pod install`; an override below 2.1.51 is rejected (the lowest release `AcousticConnect` that matches is 2.2.2). Removed the stale `HEADER_SEARCH_PATHS` entry and the debug output from the podspec.
- Moved the plugin to `flutter_lints` 6 and removed the analyzer suppressions; `flutter analyze --fatal-infos` is clean.
- Android: `Connect.PushEnabled: true` in ConnectConfig.json selects `io.github.go-acoustic:connect-push-fcm` instead of `connect`, with the same version range, repositories and `AndroidVersion` pin; it brings `connect` and firebase-messaging with it. False or absent keeps `connect` only (after `connect_cli` has synced `true`, set it to false rather than deleting it). With push on, the app manifest gains the FCM service and the POST_NOTIFICATIONS and WAKE_LOCK permissions, and the app needs its own Firebase setup (google-services.json); enable it only together with that setup. iOS is unchanged.
- `example/connect_sample` follows the mobile E2E contract: Identity and Behaviour tabs, the Behaviour hub with Showcase and Verification, the identity-defaults card, contract ids through `Semantics(identifier:)`, the `connectProfile` launch argument (Android intent extra, iOS `-connectProfile`) and a ConnectConfig.json that posts to the E2E collector interceptor.

Our environment for this release:

- Flutter SDK 3.50.2 (Android and iOS), 3.44.8 (Android)
- Visual Studio Code Version: 1.99.3 (Universal)
- Xcode 27.2
- MacOS 27.2.1
- iOS 15.1 to 26.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 26-36


Known Issues
- Setting iOS version results in `pod install` failure
- The legacy sample apps (example/gallery, example/gallery_app_clean, example/navigation_and_routing) have build issues with current Flutter; use example/connect_sample.
- Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Text change event not supported yet.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.


## 2.41.1-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes:

- None.

Improvements:

- Raised the minimum versions so the plugin builds on current Flutter: Flutter 3.44, Dart 3.12, Android minSdk 26 (compileSdk 36), iOS 15.1. Added the sample app `example/connect_sample`.
- Android: the Connect Android SDK is now a version range instead of the fixed 10.4.48: `[11.2.7, 12.0.0)` from Maven Central when `useRelease` is true, `[11.2.10-beta, 12.0.0)` with betas from go-acoustic/Android_Maven when it is false. `Connect.AndroidVersion` in ConnectConfig.json replaces the range; clear an old value such as '10.4.48' to get the range. The Sonatype staging repository is removed, and `connect_cli` no longer rewrites the plugin's build.gradle. Connect Android 11.x ships Java 21 bytecode, so the Android build needs JDK 21 or newer (the plugin still targets Java 17).
- iOS: the plugin podspec now requires the Connect iOS SDK `>= 2.1.51` (AcousticConnect or AcousticConnectDebug by `useRelease`). `Connect.iOSVersion` in ConnectConfig.json adds a second constraint instead of breaking `pod install`; an override below 2.1.51 is rejected (the lowest release `AcousticConnect` that matches is 2.2.2). Removed the stale `HEADER_SEARCH_PATHS` entry and the debug output from the podspec.
- Moved the plugin to `flutter_lints` 6 and removed the analyzer suppressions; `flutter analyze --fatal-infos` is clean.
- Android: `Connect.PushEnabled: true` in ConnectConfig.json selects `io.github.go-acoustic:connect-push-fcm` instead of `connect`, with the same version range, repositories and `AndroidVersion` pin; it brings `connect` and firebase-messaging with it. False or absent keeps `connect` only (after `connect_cli` has synced `true`, set it to false rather than deleting it). With push on, the app manifest gains the FCM service and the POST_NOTIFICATIONS and WAKE_LOCK permissions, and the app needs its own Firebase setup (google-services.json); enable it only together with that setup. iOS is unchanged.
- `example/connect_sample` follows the mobile E2E contract: Identity and Behaviour tabs, the Behaviour hub with Showcase and Verification, the identity-defaults card, contract ids through `Semantics(identifier:)`, the `connectProfile` launch argument (Android intent extra, iOS `-connectProfile`) and a ConnectConfig.json that posts to the E2E collector interceptor.

Our environment for this release:

- Flutter SDK 3.50.2 (Android and iOS), 3.44.8 (Android)
- Visual Studio Code Version: 1.99.3 (Universal)
- Xcode 27.2
- MacOS 27.2.1
- iOS 15.1 to 26.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 26-36


Known Issues
- Setting iOS version results in `pod install` failure
- The legacy sample apps (example/gallery, example/gallery_app_clean, example/navigation_and_routing) have build issues with current Flutter; use example/connect_sample.
- Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Text change event not supported yet.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.


## 2.40.3-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes:

- Fixed `connect_cli/bin/connect_cli.dart` so values from ConnectConfig.json at the project level are populated to SDK

Improvements:

- None.

Our environment for this release:

- Flutter SDK 3.27.4
- Visual Studio Code Version: 1.99.3 (Universal)
- Xcode 26.1
- MacOS 26.0.1
- iOS 15.1 to 26.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 21-35


Known Issues
- Setting iOS version results in `pod install` failure
- Sample App has some build issues due to new version of Flutter, will be replaced in later version.
- Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Text change event not supported yet.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.


## 2.40.2-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes:

- Fixed `connect_cli/bin/connect_cli.dart` so values from ConnectConfig.json at the project level are populated to SDK

Improvements:

- None.

Our environment for this release:

- Flutter SDK 3.27.4
- Visual Studio Code Version: 1.99.3 (Universal)
- Xcode 26.1
- MacOS 26.0.1
- iOS 15.1 to 26.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 21-35


Known Issues
- Setting iOS version results in `pod install` failure
- Sample App has some build issues due to new version of Flutter, will be replaced in later version.
- Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Text change event not supported yet.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.


## 2.40.1-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes:

- Fixed `connect_cli/bin/connect_cli.dart` so values from ConnectConfig.json at the project level are populated to SDK

Improvements:

- None.

Our environment for this release:

- Flutter SDK 3.27.4
- Visual Studio Code Version: 1.99.3 (Universal)
- Xcode 26.1
- MacOS 26.0.1
- iOS 15.1 to 26.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 21-35


Known Issues
- Setting iOS version results in `pod install` failure
- Sample App has some build issues due to new version of Flutter, will be replaced in later version.
- Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Text change event not supported yet.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.


## 2.40.0
Beta Connect-Flutter Change Notes: 
Bug Fixes:

- Fixed `connect_cli/bin/connect_cli.dart` so values from ConnectConfig.json at the project level are populated to SDK

Improvements:

- None.

Our environment for this release:

- Flutter SDK 3.27.4
- Visual Studio Code Version: 1.99.3 (Universal)
- Xcode 26.1
- MacOS 26.0.1
- iOS 15.1 to 26.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 21-35


Known Issues
- Setting iOS version results in `pod install` failure
- Sample App has some build issues due to new version of Flutter, will be replaced in later version.
- Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Text change event not supported yet.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.


## 2.38.3-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes:

- None.

Improvements:

- Allow setting log level for Flutter level logging

Our environment for this release:

- Flutter SDK 3.27.4
- Visual Studio Code Version: 1.99.3 (Universal)
- Xcode 26.1
- MacOS 26.0.1
- iOS 13.x to 26.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 21-35


Known Issues

- Sample App has some build issues due to new version of Flutter, will be replaced in later version.
- Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Text change event not supported yet.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.

## 2.39.0
Beta Connect-Flutter Change Notes: 
Bug Fixes:

- None.

Improvements:

- Allow setting log level for Flutter level logging

Our environment for this release:

- Flutter SDK 3.27.4
- Visual Studio Code Version: 1.99.3 (Universal)
- Xcode 26.1
- MacOS 26.0.1
- iOS 13.x to 26.x
- Supported architectures:
    - simulator
        - arm64
        - x86_64
    - device
        - arm64
-Android 21-35


Known Issues

- Sample App has some build issues due to new version of Flutter, will be replaced in later version.
- Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Text change event not supported yet.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.


## 2.38.2-beta

Beta Connect-Flutter Change Notes: 
Bug Fixes:

- None.

Improvements:

- Allow setting log level for Flutter level logging

Our environment for this release:

- Flutter SDK 3.27.4
- Visual Studio Code Version: 1.99.3 (Universal)
- Xcode 26.1
- MacOS 26.0.1
- iOS 13.x to 26.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 21-35


Known Issues

- Sample App has some build issues due to new version of Flutter, will be replaced in later version.
- Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Text change event not supported yet.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.


## 2.38.1-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes:

- None.

Improvements:

- Allow setting log level for Flutter level logging

Our environment for this release:

- Flutter SDK 3.27.4
- Visual Studio Code Version: 1.99.3 (Universal)
- Xcode 26.1
- MacOS 26.0.1
- iOS 13.x to 26.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 21-35


Known Issues

- Sample App has some build issues due to new version of Flutter, will be replaced in later version.
- Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Text change event not supported yet.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.


## 2.38.0
Beta Connect-Flutter Change Notes: 
Bug Fixes:

- None.

Improvements:

- Allow setting log level for Flutter level logging

Our environment for this release:

- Flutter SDK 3.27.4
- Visual Studio Code Version: 1.99.3 (Universal)
- Xcode 26.1
- MacOS 26.0.1
- iOS 13.x to 26.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 21-35


Known Issues

- Sample App has some build issues due to new version of Flutter, will be replaced in later version.
- Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Text change event not supported yet.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.

## 2.37.5-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes:

- None.

Improvements:

- Allow setting log level for Flutter level logging

Our environment for this release:

- Flutter SDK 3.27.4
- Visual Studio Code Version: 1.99.3 (Universal)
- Xcode 26.1
- MacOS 26.0.1
- iOS 13.x to 26.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 21-35


Known Issues

- Sample App has some build issues due to new version of Flutter, will be replaced in later version.
- Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Text change event not supported yet.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.

## 2.37.4-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes:

- Default to system value for User-Agent header if it is not available

Improvements:

## 2.38.0
Beta Connect-Flutter Change Notes: 
Bug Fixes

- Fixed documentation link issues.

Improvements

- None.

Our environment for this release:

- Flutter SDK 3.27.4
- Visual Studio Code Version: 1.99.3 (Universal)
- Xcode 26.1
- MacOS 26.0.1
- iOS 13.x to 26.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 21-35


Known Issues

- Sample App has some build issues due to new version of Flutter, will be replaced in later version.
- Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Text change event not supported yet.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.

## 2.37.2-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes

- Fixed documentation link issues.

Improvements

- None.

Our environment for this release:

- Flutter SDK 3.27.4
- Visual Studio Code Version: 1.99.3 (Universal)
- Xcode 26.1
- MacOS 26.0.1
- iOS 13.x to 26.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 21-35


Known Issues

- Sample App has some build issues due to new version of Flutter, will be replaced in later version.
- Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Text change event not supported yet.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.

## 2.37.1-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes

- Fixed documentation link issues.

Improvements

- None.

Our environment for this release:

- Flutter SDK 3.27.4
- Visual Studio Code Version: 1.99.3 (Universal)
- Xcode 26.1
- MacOS 26.0.1
- iOS 13.x to 26.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 21-35


Known Issues

- Sample App has some build issues due to new version of Flutter, will be replaced in later version.
- Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Text change event not supported yet.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.

## 2.36.5-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes

- Fix issue with not updating logicalPageName from AutoLayout/<<Navigation Route Name>>

Improvements

- Add support to set a logicalPageName for route item that does not have a value for property name.
  With the following logic:
		- First checking if route.settings.name exists and is not empty
		- If null/empty, it examines the route's runtime type to provide meaningful names:
			- ModalBottomSheetRoute → 'ModalBottomSheet'
			- DialogRoute → 'Dialog'
			- PopupRoute → 'Popup'
			- PageRoute → 'Page_{hashCode}'
			- Any other route type → '{RouteType}_{hashCode}'
- Add support for Android build.gradle.kts.

Our environment for this release:

- Flutter SDK 3.27.4
- Visual Studio Code Version: 1.99.3 (Universal)
- Xcode 26.1
- MacOS 26.0.1
- iOS 13.x to 26.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 21-35


Known Issues

- Sample App has some build issues will be fixed in later version.
- Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Text change event not supported yet.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.

## 2.36.4-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes

- Fix issue with not updating logicalPageName from AutoLayout/<<Navigation Route Name>>

Improvements

- Add support to set a logicalPageName for route item that does not have a value for property name.
  With the following logic:
		- First checking if route.settings.name exists and is not empty
		- If null/empty, it examines the route's runtime type to provide meaningful names:
			- ModalBottomSheetRoute → 'ModalBottomSheet'
			- DialogRoute → 'Dialog'
			- PopupRoute → 'Popup'
			- PageRoute → 'Page_{hashCode}'
			- Any other route type → '{RouteType}_{hashCode}'
- Add support for Android build.gradle.kts.

Our environment for this release:

- Flutter SDK 3.27.4
- Visual Studio Code Version: 1.99.3 (Universal)
- Xcode 26.1
- MacOS 26.0.1
- iOS 13.x to 26.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 21-35


Known Issues

- Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Text change event not supported yet.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.


## 2.36.3-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes

- Minor bug fix.
- Fix issue with masking text in type 10 data.

Improvements

- Support layoutConfigIos/layoutConfigAndroid as separate LayoutConfig in ConnectConfig.json.
- Support common custom UI Widgets.

Our environment for this release:

- Flutter SDK 3.27.4
- Visual Studio Code Version: 1.99.3 (Universal)
- Xcode 16.4
- MacOS 15.5
- iOS 13.x to 18.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 21-35


Known Issues

- Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Text change event not supported yet.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.


## 2.35.2-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes

- Fix issue with masking text in type 10 data.

Improvements

- None.

Our environment for this release:

- Flutter SDK 3.27.4
- Visual Studio Code Version: 1.99.3 (Universal)
- Xcode 16.4
- MacOS 15.5
- iOS 13.x to 18.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 21-35


Known Issues

- Android app will have build issues on AS IDE LadyBug and newer, due to out of date packages.
- Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.


## 2.35.1-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes

- Fix issue with masking text in type 10 data.

Improvements

- None.

Our environment for this release:

- Flutter SDK 3.27.4
- Visual Studio Code Version: 1.99.3 (Universal)
- Xcode 16.4
- MacOS 15.5
- iOS 13.x to 18.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 21-35


Known Issues

- Android app will have build issues on AS IDE LadyBug and newer, due to out of date packages.
- Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.


## 2.35.0
Beta Connect-Flutter Change Notes: 
Bug Fixes

- None.

Improvements

- Support Logger 2.0.0

Our environment for this release:

- Flutter SDK 3.27.4
- Visual Studio Code Version: 1.90.2 (Universal)
- Xcode 15.4
- MacOS 15.2
- iOS 13.x to 18.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 21-35


Known Issues

- Android app will have build issues on AS IDE LadyBug and newer, due to out of date packages.
- Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.
## 2.34.2-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes

- None.

Improvements

- Support Logger 2.0.0

Our environment for this release:

- Flutter SDK 3.27.4
- Visual Studio Code Version: 1.90.2 (Universal)
- Xcode 15.4
- MacOS 15.2
- iOS 13.x to 18.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 21-35


Known Issues

- Android app will have build issues on AS IDE LadyBug and newer, due to out of date packages.
- Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.
## 2.34.1-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes

- None.

Improvements

- Support Logger 2.0.0

Our environment for this release:

- Flutter SDK 3.27.4
- Visual Studio Code Version: 1.90.2 (Universal)
- Xcode 15.4
- MacOS 15.2
- iOS 13.x to 18.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 21-35


Known Issues

- Android app will have build issues on AS IDE LadyBug and newer, due to out of date packages.
- Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.
## 2.34.0
Beta Connect-Flutter Change Notes: 
Bug Fixes

- None.

Improvements

- Support Connect Android SDK Config. file names

Our environment for this release:

- Flutter SDK 3.22.2
- Visual Studio Code Version: 1.90.2 (Universal)
- Xcode 15.4
- MacOS 14.5
- iOS 13.x to 15.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 21-34


Known Issues

- Android app will have build issues on AS IDE LadyBug and newer, due to out of date packages.
- Only Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.
## 2.33.4-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes

- None.

Improvements

- Support Connect Android SDK Config. file names

Our environment for this release:

- Flutter SDK 3.22.2
- Visual Studio Code Version: 1.90.2 (Universal)
- Xcode 15.4
- MacOS 14.5
- iOS 13.x to 15.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 21-34


Known Issues

- Android app will have build issues on AS IDE LadyBug and newer, due to out of date packages.
- Only Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.
## 2.33.3-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes

- None.

Improvements

- Support Connect Android SDK Config. file names

Our environment for this release:

- Flutter SDK 3.22.2
- Visual Studio Code Version: 1.90.2 (Universal)
- Xcode 15.4
- MacOS 14.5
- iOS 13.x to 15.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 21-34


Known Issues

- Android app will have build issues on AS IDE LadyBug and newer, due to out of date packages.
- Only Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.
## 2.33.2-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes

- None.

Improvements

- Support Enable or Disable Screen based on ConnectConfig.json

Our environment for this release:

- Flutter SDK 3.22.2
- Visual Studio Code Version: 1.90.2 (Universal)
- Xcode 15.4
- MacOS 14.5
- iOS 13.x to 15.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 21-34


Known Issues

- Only Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.
## 2.33.1-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes

- None.

Improvements

- Flutter plugin for Connect SDKs.
- Support Emit Signal API.
- Support native SDK configuration item plugin APIs.

Our environment for this release:

- Flutter SDK 3.22.2
- Visual Studio Code Version: 1.90.2 (Universal)
- Xcode 15.4
- MacOS 14.5
- iOS 13.x to 15.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 21-34


Known Issues

- Only Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.
## 2.33.0
Beta Connect-Flutter Change Notes: 
Bug Fixes

- None.

Improvements

- Flutter plugin for Connect SDKs.
- Support Emit Signal API.
- Support native SDK configuration item plugin APIs.

Our environment for this release:

- Flutter SDK 3.22.2
- Visual Studio Code Version: 1.90.2 (Universal)
- Xcode 15.4
- MacOS 14.5
- iOS 12.x to 15.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 21-34


Known Issues

- Only Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.
## 2.32.3-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes

- None.

Improvements

- Flutter plugin for Connect SDKs.
- Support Emit Signal API.
- Support native SDK configuration item plugin APIs.

Our environment for this release:

- Flutter SDK 3.22.2
- Visual Studio Code Version: 1.90.2 (Universal)
- Xcode 15.4
- MacOS 14.5
- iOS 12.x to 15.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 21-34


Known Issues

- Only Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.
## 2.32.2-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes

- None.

Improvements

- Flutter plugin for Connect SDKs.
- Support Emit Signal API.
- Support native SDK configuration item plugin APIs.

Our environment for this release:

- Flutter SDK 3.22.2
- Visual Studio Code Version: 1.90.2 (Universal)
- Xcode 15.4
- MacOS 14.5
- iOS 12.x to 15.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 21-34


Known Issues

- Only Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.
## 2.6.5-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes

- None.

Improvements

- Flutter plugin for Connect SDKs.

Our environment for this release:

- Flutter SDK 3.22.2
- Visual Studio Code Version: 1.90.2 (Universal)
- Xcode 15.4
- MacOS 14.5
- iOS 12.x to 15.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 21-34


Known Issues

- Only Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.
## 2.6.4-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes

- None.

Improvements

- Flutter plugin for Connect SDKs.

Our environment for this release:

- Flutter SDK 3.22.2
- Visual Studio Code Version: 1.90.2 (Universal)
- Xcode 15.4
- MacOS 14.5
- iOS 12.x to 15.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 21-34


Known Issues

- Only Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.
## 2.6.3-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes

- None.

Improvements

- Flutter plugin for Connect SDKs.

Our environment for this release:

- Visual Studio Code Version: 1.90.2 (Universal)
- Xcode 15.4
- MacOS 14.5
- iOS 12.x to 15.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 21-34


Known Issues

- Only Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.
## 2.6.2-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes

- None.

Improvements

- Flutter plugin for Connect SDKs.

Our environment for this release:

- Visual Studio Code Version: 1.90.2 (Universal)
- Xcode 15.4
- MacOS 14.5
- iOS 12.x to 15.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 21-34


Known Issues

- Only Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.
## 2.6.1-beta
Beta Connect-Flutter Change Notes: 
Bug Fixes

- None.

Improvements

- Flutter plugin for Connect SDKs.

Our environment for this release:

- Visual Studio Code Version: 1.90.2 (Universal)
- Xcode 15.4
- MacOS 14.5
- iOS 12.x to 15.x
- Supported architectures:
	- simulator
		- arm64
		- x86_64
	- device
		- arm64
-Android 21-34


Known Issues

- Only Android & IOS platforms are supported.
- When Navigation route isn't set, replay shows null screenview.
- Sometimes masking overlay carries to next screen due to Flutter view tree design.
