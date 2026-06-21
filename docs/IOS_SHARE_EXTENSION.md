# iOS Share Extension setup (SBA)

The Android share sheet works out of the box. iOS requires a **Share Extension
target**, which must be created in **Xcode's GUI** (it can't be added reliably by
editing files). Everything on the Dart side is already wired — once these steps
are done, sharing a link into SBA on iOS will open the add sheet, exactly
like Android.

Bundle id: `com.kevin.sba` · App Group: `group.com.kevin.sba`

## 1. Open the iOS project in Xcode
```sh
open ios/Runner.xcworkspace
```
(Use the **.xcworkspace**, not the .xcodeproj — CocoaPods.)

## 2. Add a Share Extension target
1. **File → New → Target…**
2. Choose **Share Extension** → Next.
3. Product Name: `ShareExtension` → Finish.
4. When prompted "Activate scheme?", click **Cancel** (keep the Runner scheme).

## 3. Add the App Group to BOTH targets
For **Runner** *and* **ShareExtension**:
1. Select the target → **Signing & Capabilities** → **+ Capability** → **App Groups**.
2. Click **+** and add: `group.com.kevin.sba` (tick it on).

Both targets must have the *same* group checked.

## 4. Set the deployment target
Set **ShareExtension**'s minimum iOS to match Runner (e.g. iOS 13+) under the
target's **General → Minimum Deployments**.

## 5. Replace the extension's ShareViewController
The `receive_sharing_intent` package ships the code to drop in. In the new
`ShareExtension` group Xcode created, replace `ShareViewController.swift` with the
package's version and set the app group. Follow the package's iOS section
verbatim (it's the source of truth):

  https://pub.dev/packages/receive_sharing_intent#ios

Key points from that guide:
- Make `ShareViewController` subclass `RSIShareViewController` (from the package).
- In the extension's **Info.plist**, set `NSExtensionActivationRule` to accept
  web URLs and text (the package provides the snippet — supports
  `NSExtensionActivationSupportsWebURLWithMaxCount` and text).
- Use the **same** app group `group.com.kevin.sba` in the controller.

## 6. (If using a custom app group name)
The Dart side reads the default group derived from the bundle id. We're using
`group.com.kevin.sba`, which matches the convention, so no Dart change is
needed. If you ever change the group name, update it in the ShareViewController
and the App Groups capability on both targets.

## 7. Build & test
```sh
flutter run -d <your-iphone-or-simulator>
```
Then from Safari → Share → **SBA**. The app opens to the add sheet,
prefilled with the shared URL.

---

### Why this is manual
A Share Extension is a *separate executable target* embedded in the app, with its
own bundle id, entitlements, and Info.plist. Xcode generates a large set of
linked build settings and a new scheme for it; doing that by hand-editing
`project.pbxproj` is error-prone and routinely corrupts the project. The Xcode
wizard is the supported path. Everything else (Dart pipeline, app group naming,
add-sheet prefill) is already in place.
