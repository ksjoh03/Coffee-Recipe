# Coffee Recipe: On-Device Storage and iCloud Sync Plan

Status: **built; automated tests pass on iOS 18.5 and iOS 27.2 (and 26.4). iCloud and real-device checks are still to do.**
Branch: `local-storage` (not committed)

## Goal

Remove login and Firebase. Store everything on the user's device and sync it through the user's own iCloud account, so there is no server cost. Users can also export a backup file and import it.

## Decisions

| Part | Decision |
|---|---|
| iOS versions | Minimum iOS 18.0 (lowered from 18.5); built with the latest SDK (iOS 27.2), so it runs on iOS 27 |
| Storage | SwiftData, on the device |
| Sync | iCloud (CloudKit private database), using the Apple Account signed in on the device |
| Backup | JSON file, exported through the share sheet |
| Existing Firebase data | Not migrated; everyone starts fresh |
| Login and accounts | Removed |
| Recipes per bean | One for each grinder and tool combination, as today |
| Brew log | Not included |
| Roast date | Optional date on each bean; the bean card shows days since roast |
| Brew methods | Espresso and drip only |
| Water temperature | Optional, on drip recipes |
| Target shot time | Optional, on espresso recipes |
| Recipe notes | Optional free text on every recipe |
| Timer | Keeps the screen awake; sound and vibration when each step starts and ends |
| Brew ratio | Shown on the recipe screen, calculated (espresso: yield ÷ dose; drip: total water ÷ dose) |

### Details for the additions

- Temperature is saved in Celsius and shown in the device's unit, °C or °F.
- The screen stays awake only while the timer runs.
- Sound follows the phone's silent switch; vibration still works when silent.
- The ratio is hidden when the numbers it needs are missing.

### Behavior

| Part | Decision |
|---|---|
| Import | Replaces all current data on every synced device, after a confirmation that says so |
| Deleting a grinder or tool that recipes use | Blocked with a message |
| Deleting a roastery or bean | Also deletes what is inside it, as today |
| Deleting the currently selected grinder, tool, or roastery | Blocked with a message, as today |
| Settings heading | "Settings" instead of "Hello, name!" |
| Pours | Same 5-row form, stored as a list |

### Why SwiftData and not JSON for storage

The old Firestore data was one nested block, so editing a recipe meant looping through roasteries, beans, and recipes. SwiftData stores linked objects that can be edited directly, and it can sync through iCloud. JSON is only used for backups, which are read or written all at once.

### Cost

- The developer pays nothing for storage or sync. Private iCloud data counts against each user's own iCloud storage, and this app's data is tiny.
- iCloud sync requires a paid Apple Developer Program membership ($99/year), which is also needed to publish on the App Store.

### Trade-offs accepted

- Sync works only between devices signed in to the same Apple Account. It does not share data between people.
- Users signed out of iCloud keep their data on that device only.
- Changes can take seconds to minutes to reach other devices.
- After release, the data structure can only gain new fields. Existing fields cannot be renamed or removed.
- Lost data cannot be recovered by the developer.

## Data model

| Model | Fields | Links |
|---|---|---|
| `Grinder` | id, created at, name, mode | recipes |
| `Tool` | id, created at, name, mode | recipes |
| `Roastery` | id, created at, name, mode (no longer used) | beans |
| `Bean` | id, created at, name, color, roast date (optional), pinned at (optional) | roastery (optional), recipes |
| `Recipe` | id, updated at, dose, grind low, grind high, yield (espresso), target shot time (espresso), water temperature (drip), notes | bean, grinder, tool, pour steps |
| `PourStep` | id, position, grams, seconds | recipe (bloom is position 0) |

- `mode` is `espresso` or `drip`, saved as text so it can be used in queries. Each mode keeps its own tools (espresso machines, drippers). Grinders, beans and roasteries are shared by both modes; a bean can have an espresso recipe and a drip recipe, and a recipe's mode comes from its tool. Grinders and roasteries still have a `mode` field so older data and backups read, but it's ignored.
- Pour steps keep a `position`, because SwiftData does not keep the order of linked lists.
- Grind levels stay as text, since grinders use different scales. A recipe has one grind level: `grind low` holds it and `grind high` repeats it, so older versions still show it. Recipes saved with a range before this keep showing the range until they're edited; the edit screen shows the old range under the field.
- iCloud rules: every field has a default value, every link is optional and has a link back, and there are no unique constraints. Duplicate names, and a second recipe for the same bean, grinder, and tool, are checked in code.

### Saved per device, not synced

The last mode used and each mode's current grinder and tool are saved (each mode remembers its own grinder from the shared list; a mode with none chosen uses the other mode's) in the device's settings (`UserDefaults`), not in SwiftData. If they were synced, two devices could each create their own copy and show duplicates.

- If a current item was deleted on another device, the app picks the first remaining one, or none.
- Backups still include them, so an import restores the selections.

## Sync rules

- Each change is saved on the device first, then sent to iCloud in the background. The app works fully offline.
- Two devices can create the same item before syncing, such as a grinder named "DF64" in espresso mode. When the app finds duplicates, it merges them: it keeps the oldest one and moves everything linked to the other onto it. Grinders match by name across modes, which also joins the separate espresso and drip grinders older versions made. Tools match by name within a mode. Roasteries match by name across modes, ignoring case. Beans match by name within the same roastery, or among beans with no roastery.
- The same merge joins the separate espresso and drip roasteries that version 1.0 made, so existing data moves to the shared bean list on its own.
- When two recipes exist for the same bean, grinder, and tool, it keeps the one edited most recently.
- A recipe whose grinder or tool was deleted on another device is hidden, not deleted.
- Settings shows the sync status: on, signed out of iCloud, or iCloud storage full.

## App flow

1. **First launch:** Home shows "Add your first bean to get started" with **Add a Bean** and **Import Backup**. When iCloud is on, it notes that data from other devices may take a minute to appear.
2. **Home:** one grid of every bean. Each block shows the bean, its roastery if it has one, and days since roast.
   - **Order:** pinned beans first (most recently pinned on top), then the newest beans.
   - **Search** filters by bean or roastery name. Case and accents don't matter.
   - **Long-press** a block for **Pin to Top** / **Unpin** and **Edit Bean**.
3. **Adding a bean:** one form with the bean name, an optional roastery, a color, and an optional roast date. Past roastery names are suggested while typing. A roastery is just a name on the bean: typing an existing one (any case) reuses it, and a roastery with no beans left is removed.
4. **Inside a bean:** an **Espresso | Drip** switch at the top. Each mode shows its own grinder, tool, and recipe. Tapping the grinder or tool opens its list to switch or add one. The first time a mode is used, a short form asks for what's missing: a grinder (only if there are none yet) and its espresso machine or dripper. A bean opens in the only mode it has a recipe for, or else the mode used last.
5. **Settings:** no mode picker. Rows for grinders (shared; tap one to rename, and each row says which mode uses it), espresso machines, and drippers, then the sync status, **Export Backup**, **Import Backup**, and **Delete All Data**.

### Delete All Data

Lets someone start fresh. With iCloud sync on, it also deletes the data from iCloud and the user's other devices, so it takes several deliberate steps:

1. A warning lists how much will be deleted and where, and offers **Export Backup First**. **Continue** moves on.
2. The user types "I agree to delete all data". Case and spaces at the ends don't matter. **Delete All Data** stays off until it matches.
3. A last alert asks "Delete all data?" with **Delete** and **Cancel**.

Afterward the app shows the first-launch screen. The current mode stays; the saved grinder, tool, and roastery choices are cleared. Items are deleted one by one, like an import, so the deletions sync.

There is no in-app switch to turn iCloud sync off. iOS already has one per app in the Settings app, and switching the store while the app runs risks deleted items coming back or items appearing twice.

## Backup rules

- The file contains a format version, so later app versions can still read old backups. Version 2 adds beans without a roastery and pins; version 1 files still import, and their separate espresso and drip roasteries are joined. Version 1.0 of the app refuses version 2 files and asks to update, instead of silently dropping beans.
- The whole file is checked before any existing data changes.
- A damaged file, a different kind of file, or a newer unsupported version shows an error and changes nothing.

## Error handling

- If a save fails, show an error instead of failing silently.
- If the saved data cannot be opened, show an error and leave the file alone. Never erase it automatically.
- If iCloud storage is full, show a message; data stays saved on the device.

## Bugs to fix

- [x] A new recipe can vanish after its timer resets, because `addRecipe` does not update the selected bean. (The recipe screen now reads recipes from the bean itself.)
- [x] The timer crashes when a time is not a whole number, such as a pasted `1.5`. (Times must be whole seconds to save; covered by a unit test.)
- [x] Start does nothing when a drip recipe has no bloom. (The timer starts at the first step, bloom or not. Fixed in code, not covered by a test.)

These disappear with Firebase:

- The mode can be saved as `"error"` after a failed load.
- Switching modes can reload before the new mode is saved.
- Duplicate or lost roasteries caused by multi-step writes.
- The account deletion, password, and email problems.

## Build order

- [x] **1. Models:** create the SwiftData models above and the per-device settings.
- [x] **2. Backup:** JSON converter and import checks, with tests for export, import, and bad files.
- [x] **3. Screens:** update the first-launch screen, add backup options and sync status, and move Home, Roastery, Bean, Recipe, Grinder, and Tool to SwiftData with the same look.
- [x] **4. Recipe screen:** rebuild the timer around the list of pours, and add the new fields, notes, ratio, keep-awake, sound, and vibration.
- [x] **5. iCloud:** turn on the iCloud capability with a CloudKit container and remote notifications, connect SwiftData to it, and add the duplicate merge. Uses the project's existing team and bundle ID (`com.johkeonsang.Coffee-Recipe`), with the container `iCloud.com.johkeonsang.Coffee-Recipe`. Creating the container may need you to be signed in to your developer account in Xcode.
- [x] **6. Cleanup:** remove everything in the next section.
- [x] **7. Check:** run the test list below, including the speed test. Automated parts done; the rest needs a real device, two devices for iCloud, or the iOS 27 simulator.

## Files to remove

- `Authentication/` (both files)
- `Settings/Account/` (all five files)
- `DataService.swift`
- `GoogleService-Info.plist`
- `Models/Coffee.swift` and `Models/UserData.swift`
- `AppDelegate` and the Firebase setup in `CoffeeRecipe.swift`
- Firebase packages, the Crashlytics script, and the `-ObjC` linker flag in the Xcode project

The Xcode project's minimum iOS version also changes from 18.5 to 18.0.

## Changes made while building

Small additions that were not in the plan:

- **Delete Recipe** button on the recipe edit screen. Without it, a grinder or tool used by a recipe could never be deleted.
- Deleting a roastery asks for confirmation and says how many beans go with it.
- A **Done** button above the number keyboard, which has no return key.
- Two test targets: `Coffee RecipeTests` (21 unit tests) and `Coffee RecipeUITests` (3 UI tests, including one that screenshots each screen), both in the shared scheme.
- Accessibility labels on the color choices, the add-bean button, the close button, and the recipe fields. They help VoiceOver and let the UI tests find each field.
- Debug-only launch options, not in release builds:
  - `-uiTesting` uses a separate local store with sync off. Add `-uiTestingReset` to start it empty.
  - `-speedTest` fills a separate local store with the speed test data. Add `-speedTestBackup` to also time an export and an import.
- Previews are debug-only, so release builds compile.

## iOS 27 look

The app supports iOS 18.0 and later and is built with the iOS 27.2 SDK. On iOS 26 and later, system parts (tab bar, sheets, alerts, buttons, keyboard bar) automatically use the Liquid Glass design. Changes made so the app's own parts match, while iOS 18 keeps its look:

- The sheet close button uses the system glass close button on iOS 26 and later, and the original gray circle before that.
- The custom dimmed "can't delete" pop-up is now a system alert on every version.
- The recipe editor sits in a navigation container, so its keyboard Done button actually appears. Before this it never showed, on any iOS version.

**iPhone Duo:** checked on the iOS 27.2 iPhone Duo simulator, closed, half-open, and open. The app fills each screen with no black bars, and its launch screen, iPad orientations, and resizing settings already meet the requirements. It uses none of the APIs that assume one fixed screen. The Home bean grid used to always show two columns sized to half the screen, so on the open Duo each card became a huge ~430-point square. It now fits as many columns as the width allows (four on the open Duo), with cards about phone size. Phones still show two columns at the same size as before. A unit test covers both.

Left as the system default: partial-height sheets, such as Edit Bean, have a see-through glass background on iOS 26 and later.

Fixed along the way: after an import, or an iCloud merge that deletes duplicates, a screen could briefly read a deleted bean and crash. Seen on iOS 18 in the speed test. Screens now skip deleted items, and Home rebuilds after those changes. A unit test covers it.

## How to run the tests

In Xcode, choose Product > Test, or from Terminal:

```bash
xcodebuild test -project "Coffee Recipe.xcodeproj" -scheme "Coffee Recipe" -destination "platform=iOS Simulator,name=iPhone 16" -parallel-testing-enabled NO
```

The UI tests take about 3 minutes. Speed times are written to the simulator's log; read them with:

```bash
xcrun simctl spawn booted log show --last 30m --predicate 'category == "SpeedTest"'
```

## Test list

- [x] Create recipes in both espresso and drip mode, and restart the app (UI test)
- [ ] Rename and delete grinders, tools, roasteries, and beans. Done: deleting a grinder, and the block on deleting the current one (UI test); deleting a roastery removes its beans, recipes, and pours (unit test). Not yet: renaming, and deleting tools and beans in the app.
- [ ] Add, change, and clear a bean's roast date, and check the days-since-roast count. Done: adding one shows "Roasted today" (UI test); the day count (unit test). Not yet: changing and clearing it.
- [ ] Run the drip timer to the end, cancel it, and run it right after adding a recipe. Done: run to the end right after adding (UI test). Not yet: Cancel.
- [ ] Confirm the screen stays awake during the timer, and sound and vibration play at each step. Needs a real iPhone.
- [x] Check temperature, shot time, notes, and ratio on both modes (UI test, values filled in; the ratio math has a unit test)
- [ ] Export, delete the app, reinstall, import, and confirm everything returns. Done: export then import restores everything (unit test, and in the app with the speed test data); Export opens the share sheet (UI test). Not yet: picking the file in the Files picker, which UI tests can't drive reliably.
- [x] Import a damaged file and confirm existing data is unchanged (unit tests: damaged, wrong kind, and newer version)
- [x] Delete all data: every step, Cancel and Close keep the data, the sentence must match, and the app starts fresh after a relaunch (UI test; unit tests for the delete and the sentence check)
- [ ] Check light mode, dark mode, and iPad
- [x] Run the app on the oldest and newest supported versions: iOS 18.5 and iOS 27.2 (all tests), and iOS 26.4 (unit tests and the main UI test)
- [x] Run the speed test below

### iCloud tests

Needs two devices, or a device and the simulator, signed in to the same Apple Account.

- [ ] Add, edit, and delete on one device, and confirm the change appears on the other
- [ ] Make changes offline, reconnect, and confirm they sync
- [ ] Create the same grinder on both devices before they sync, and confirm they merge into one
- [ ] Delete the app, reinstall, and confirm the data returns from iCloud
- [ ] Sign out of iCloud and confirm the app still works on the device
- [ ] Import a backup and confirm the other device ends up with the same data
- [ ] Delete all data and confirm the other device ends up empty too

### Speed test

Fill the app with about 10 times a heavy user's data, then time the main actions. Run it with sync turned off, so the test data is not uploaded to iCloud.

**Test data:** 100 roasteries, 500 beans, 2,000 recipes, and 10,000 pour steps, split across both modes. It is created by a debug-only option that is not included in release builds.

| Action | Goal | Measured (2026-12-04) | Result |
|---|---|---|---|
| App launch to Home screen | Under 1 second | 0.3–0.9 s | Met |
| Open a bean's recipe | Under 100 ms | 41 ms | Met |
| Save a recipe edit | Under 100 ms, with no visible stutter | 9 ms | Met |
| Switch mode | Under 100 ms | 7 ms | Met |
| Export a backup | Under 2 seconds | 0.5 s | Met |
| Import that backup | Under 3 seconds, with progress shown if it takes longer than a moment | 2.9–3.2 s | Borderline |

Measured on the iOS 18.5 iPhone 16 simulator, debug build. Creating the test data takes about 1 second on first launch, which is why that launch takes 1.3–1.9 s.

On the iOS 27.2 iPhone 18 Pro simulator: launch 0.6 s once the simulator is warmed up (2.6–3.7 s right after it boots), opening a recipe 82 ms, saving an edit 63 ms, switching mode under 10 ms, export 0.3 s, and import 2.7 s.

**Why import is borderline:** about 2 of the 3 seconds go to deleting the existing 14,600 items. Each one is deleted separately, rather than in one bulk delete, because iCloud only syncs deletions made that way. Deleting from the roasteries down was tried and was slower (2.8 s just to save). The test data is about 10 times a heavy user's, so a real import should take well under a second. The "Importing…" overlay shows while it runs, but the screen doesn't respond until it finishes.

- Run it in the simulator, and on a real iPhone if one is available, since the simulator uses the Mac's faster hardware.
- Record the measured times here. Not yet run on a real iPhone.
- If a goal is missed, find the cause before moving on.

## Before TestFlight and App Store release

- [x] Add a privacy manifest (`PrivacyInfo.xcprivacy`): no tracking, no data collected, UserDefaults with reason CA92.1.
- [x] Set `ITSAppUsesNonExemptEncryption` to NO, so App Store Connect doesn't ask about encryption for every build.
- [x] Create the development schema: run a debug build on an iPhone signed in to iCloud. Add one of everything with every field filled in: a grinder, a tool, a roastery, a bean with a roast date, an espresso recipe with yield, shot time, and notes, and a drip recipe with temperature and pours.
- [x] Deploy the CloudKit schema to production in the CloudKit Console. TestFlight and App Store builds use production, so sync won't work for testers until this is done. After this, the data structure can only gain new fields, so finish and test the models first.
- [x] Create the app in App Store Connect with bundle ID `com.johkeonsang.Coffee-Recipe`, or use the existing record. Raise the build number above any earlier upload.
- [x] In Xcode, choose Product > Archive with "Any iOS Device (arm64)" as the destination, then Distribute App > App Store Connect > Upload.

### Before the next TestFlight build (shared bean list)

- [ ] The bean's new **pinned at** field must reach production. Run a debug build from Xcode on an iPhone signed in to iCloud and pin a bean, so CloudKit adds `CD_pinnedAt` to `CD_Bean` in Development. Then choose **Deploy Schema Changes** in the CloudKit Console. Do this before uploading: production rejects records with a field it doesn't know, so once a TestFlight tester pins a bean, that device's changes stop uploading to iCloud.
- [ ] Raise the build number, archive, and upload.

## Feature ideas for later

None of these are in the first version. "Changes data" means it would affect the models.

| Idea | Changes data | Suggested |
|---|---|---|
| More bean details: roast level, origin, process | Yes | Later |
| More brew methods, such as French press, AeroPress, or moka pot | Yes | Later |
| Scale a recipe to a different dose | No | Later |
| Copy a recipe to another bean | No | Later |
| Show a bean's recipes for other grinders and tools when none match | No | Later |
| More than 5 pours | No | Later |
| Espresso shot timer | No | Later |
| Search, sort, and archive beans | Archive only | Later |
| Share one recipe with a friend as a file | No | Later |
| Backup reminder | No | Later |
| Text that follows the system text size (sizes are fixed today) | No | Later |
| Home screen widget, Live Activity timer, Apple Watch | No | Much later |

## Open questions

None. All decisions above are approved, and the developer account is paid.
