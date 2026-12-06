//
//  CoffeeRecipeUITests.swift
//  Coffee RecipeUITests
//
//  Drives the app in the simulator. Uses a separate local store with sync off,
//  so it never touches real data or iCloud.
//

import XCTest

final class CoffeeRecipeUITests: XCTestCase {

    override func setUp() {
        continueAfterFailure = false
    }

    // MARK: - Helpers

    private func launch(reset: Bool) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting"] + (reset ? ["-uiTestingReset"] : [])
        app.launch()
        return app
    }

    private func wait(_ element: XCUIElement, _ timeout: TimeInterval = 10, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element.waitForExistence(timeout: timeout), "Missing: \(element)", file: file, line: line)
    }

    /// A text field or multi-line text field by its label or placeholder.
    private func field(_ app: XCUIApplication, _ name: String) -> XCUIElement {
        let textField = app.textFields[name]
        return textField.exists ? textField : app.textViews[name]
    }

    private func type(_ app: XCUIApplication, _ name: String, _ text: String) {
        let element = field(app, name)
        wait(element)
        // The keyboard and its Done bar can cover fields lower on the screen; close it first.
        let keyboard = app.keyboards.firstMatch
        if keyboard.exists, element.frame.maxY > keyboard.frame.minY - 60, app.buttons["Done"].exists {
            app.buttons["Done"].tap()
            _ = keyboard.waitForNonExistence(timeout: 2)
        }
        var tries = 0
        while !element.isHittable && tries < 4 {
            app.scrollViews.firstMatch.swipeUp(velocity: .slow)
            tries += 1
        }
        element.tap()
        element.typeText(text)
    }

    /// Opens the speed test data and waits for Home to show it.
    private func launchSpeedData(_ app: XCUIApplication, timeout: TimeInterval) {
        app.launch()
        wait(app.searchFields.firstMatch, timeout)
        wait(app.staticTexts["Bean 1"].firstMatch, 30)
    }

    /// Types into Home's search field, replacing what was there.
    private func search(_ app: XCUIApplication, _ text: String) {
        let field = app.searchFields.firstMatch
        wait(field)
        clearSearch(app)
        field.tap()
        field.typeText(text)
    }

    /// Empties Home's search field with its clear button, if it has text.
    private func clearSearch(_ app: XCUIApplication) {
        let clear = app.searchFields.firstMatch.buttons["Clear text"]
        if clear.exists {
            clear.tap()
        }
    }

    /// Taps Done above the keyboard. Fails if it's missing.
    private func closeKeyboard(_ app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        let done = app.buttons["Done"]
        wait(done, 3, file: file, line: line)
        done.tap()
    }

    /// Swipes the whole list row, so a short label isn't read as a tap.
    private func swipeRow(_ app: XCUIApplication, _ name: String) {
        let cell = app.cells.containing(.staticText, identifier: name).firstMatch
        let target = cell.exists ? cell : app.staticTexts[name]
        target.swipeLeft()
    }

    /// Adds a bean from Home. A blank roastery leaves it without one.
    private func addBean(_ app: XCUIApplication, _ name: String, roastery: String = "", color: String) {
        let first = app.buttons["Add a Bean"]
        if first.exists { first.tap() } else { app.buttons["Add bean"].tap() }
        type(app, "Bean name", name)
        if !roastery.isEmpty {
            type(app, "Roastery", roastery)
        }
        app.buttons["color-\(color)"].tap()
        app.buttons["Add"].tap()
        wait(app.staticTexts[name])
    }

    /// Fills in the setup shown inside a bean the first time a mode is used.
    /// Grinders are shared, so pass nil when a grinder already exists and only the
    /// machine or dripper is asked for.
    private func setUpEquipment(_ app: XCUIApplication, mode: String, grinder: String?, tool: String) {
        let noun = mode == "espresso" ? "machine" : "dripper"
        let fullName = mode == "espresso" ? "espresso machine" : "dripper"
        if let grinder {
            wait(app.staticTexts["Add your grinder and \(fullName)"])
            type(app, "Grinder Name", grinder)
        } else {
            wait(app.staticTexts["Add your \(fullName)"])
            XCTAssertFalse(app.textFields["Grinder Name"].exists)
        }
        type(app, "\(noun.capitalized) Name", tool)
        app.buttons["Save"].tap()
        wait(app.buttons["Add Recipe"])
    }

    // MARK: - Main flow

    func testEspressoDripTimerAndRestart() throws {
        var app = launch(reset: true)

        // First launch: the setup checklist, with import.
        wait(app.staticTexts["Brew your first cup"])
        XCTAssertTrue(app.buttons["Import Backup"].exists)

        // One form: bean, roastery, color, roast date.
        app.buttons["Add a Bean"].tap()
        type(app, "Bean name", "Hair Bender")
        type(app, "Roastery", "Stumptown")
        app.buttons["color-Dark Red"].tap()
        let roastToggle = app.switches["Roast date"]
        wait(roastToggle)
        roastToggle.switches.firstMatch.exists ? roastToggle.switches.firstMatch.tap() : roastToggle.tap()
        app.buttons["Add"].tap()
        wait(app.staticTexts["Hair Bender"])
        XCTAssertTrue(app.staticTexts["Stumptown"].exists)
        wait(app.staticTexts["Roasted today"])

        // Espresso inside the bean: set up the grinder and machine once, then the recipe.
        app.staticTexts["Hair Bender"].tap()
        wait(app.buttons["Espresso"])
        setUpEquipment(app, mode: "espresso", grinder: "DF64", tool: "Linea Mini")
        app.buttons["Add Recipe"].tap()
        type(app, "Beans", "18")
        type(app, "Grind level", "12")
        type(app, "Extraction", "36")
        type(app, "Shot Time", "28")
        closeKeyboard(app)
        type(app, "Notes", "Grind finer if sour")
        closeKeyboard(app)
        app.buttons["Add"].tap()

        wait(app.staticTexts["18g"])
        XCTAssertTrue(app.staticTexts["12"].exists)
        XCTAssertTrue(app.staticTexts["36g"].exists)
        XCTAssertTrue(app.staticTexts["28s"].exists)
        XCTAssertTrue(app.staticTexts["1:2"].exists)
        XCTAssertTrue(app.staticTexts["Grind finer if sour"].exists)

        // Tapping the grinder opens the shared grinder list.
        app.buttons["Grinder: DF64"].tap()
        wait(app.staticTexts["Grinders"])
        // Picking a grinder closes the list.
        app.cells.staticTexts["DF64"].tap()
        wait(app.staticTexts["18g"])
        // The machine works the same way.
        app.buttons["Machine: Linea Mini"].tap()
        wait(app.staticTexts["Espresso Machines"])
        XCTAssertTrue(app.cells.staticTexts["1 recipe"].exists)
        app.cells.staticTexts["Linea Mini"].tap()
        wait(app.staticTexts["18g"])

        // Drip in the same bean: it shares the DF64, so only the dripper is asked for.
        app.buttons["Drip"].tap()
        setUpEquipment(app, mode: "drip", grinder: nil, tool: "V60")
        XCTAssertTrue(app.buttons["Grinder: DF64"].exists)
        app.buttons["Add Recipe"].tap()
        type(app, "Beans", "15")
        type(app, "Grind level", "20")
        type(app, "Water Temperature", "93")
        type(app, "Bloom", "30")
        type(app, "Bloom time", "2")
        type(app, "1st Pour", "100")
        type(app, "1st Pour time", "2")
        closeKeyboard(app)
        app.buttons["Add"].tap()

        wait(app.staticTexts["15g"])
        XCTAssertTrue(app.staticTexts["1:8.7"].exists)
        XCTAssertTrue(app.staticTexts["Bloom"].exists)
        XCTAssertTrue(app.staticTexts["1st Pour"].exists)
        XCTAssertTrue(app.staticTexts["130g"].exists)

        // Timer: bloom, then first pour, then done.
        app.buttons["Start"].tap()
        wait(app.buttons["Tap the screen to start your bloom"])
        app.buttons["Tap the screen to start your bloom"].tap()
        wait(app.buttons["Tap the screen to start your first pour"], 10)
        app.buttons["Tap the screen to start your first pour"].tap()
        let done = app.buttons["Your Coffee is done! Enjoy!"]
        wait(done, 10)
        done.tap()
        wait(app.buttons["Start"])

        // Switching back shows the espresso recipe again.
        app.buttons["Espresso"].tap()
        wait(app.staticTexts["18g"])
        app.buttons["close-sheet"].tap()

        // Data survives a restart, and the bean opens in the mode used last.
        app.terminate()
        app = launch(reset: false)
        wait(app.staticTexts["Hair Bender"])
        app.staticTexts["Hair Bender"].tap()
        wait(app.staticTexts["18g"])
        app.buttons["Drip"].tap()
        wait(app.staticTexts["15g"])
        app.buttons["close-sheet"].tap()

        // A second bean: past roasteries are suggested, and a roastery is optional.
        app.buttons["Add bean"].tap()
        type(app, "Bean name", "Holler Mountain")
        type(app, "Roastery", "stum")
        // In the app's suggestion row: on iOS 27 the keyboard's predictions also offer "Stumptown".
        let suggestion = app.scrollViews.buttons["Stumptown"]
        wait(suggestion)
        suggestion.tap()
        app.buttons["color-Grass"].tap()
        app.buttons["Add"].tap()
        wait(app.staticTexts["Holler Mountain"])
        addBean(app, "Kenya AA", color: "Lemon")
        XCTAssertEqual(app.staticTexts.matching(identifier: "Stumptown").count, 2)

        // Newest first: Kenya AA, Holler Mountain, Hair Bender.
        let kenya = app.staticTexts["Kenya AA"]
        let holler = app.staticTexts["Holler Mountain"]
        let hairBender = app.staticTexts["Hair Bender"]
        XCTAssertLessThan(kenya.frame.minX, holler.frame.minX)
        XCTAssertGreaterThan(hairBender.frame.minY, kenya.frame.minY)

        // Search by bean or roastery.
        search(app, "stump")
        XCTAssertTrue(holler.waitForExistence(timeout: 3))
        XCTAssertTrue(hairBender.exists)
        XCTAssertFalse(kenya.exists)
        search(app, "kenya")
        wait(kenya)
        XCTAssertFalse(hairBender.exists)
        search(app, "nothing like this")
        wait(app.staticTexts["No beans match \u{201C}nothing like this\u{201D}"])
        clearSearch(app)
        wait(hairBender)

        // Pin the oldest bean to the top.
        hairBender.press(forDuration: 1.2)
        let pin = app.buttons["Pin to Top"]
        wait(pin)
        pin.tap()
        wait(app.images["Pinned"])
        XCTAssertLessThan(hairBender.frame.minX, kenya.frame.minX)
        XCTAssertLessThan(hairBender.frame.minY, holler.frame.minY + 1)

        // It stays pinned after a restart, and can be unpinned.
        app.terminate()
        app = launch(reset: false)
        wait(app.images["Pinned"])
        app.staticTexts["Hair Bender"].press(forDuration: 1.2)
        wait(app.buttons["Unpin"])
        app.buttons["Unpin"].tap()
        XCTAssertTrue(app.images["Pinned"].waitForNonExistence(timeout: 3))

        // Settings has one grinder list for both modes. A grinder in use can't be deleted; an unused one can.
        app.tabBars.buttons["Settings"].tap()
        app.buttons["Grinders"].tap()
        wait(app.buttons["Add grinder"])
        XCTAssertTrue(app.cells.staticTexts["2 recipes \u{00B7} In use for espresso and drip"].exists)
        app.buttons["Add grinder"].tap()
        type(app, "Grinder name", "Ode")
        app.buttons["Add"].tap()
        // Added from Settings, it isn't used by either mode yet.
        wait(app.cells.staticTexts["No recipes yet"])
        swipeRow(app, "Ode")
        app.buttons["Delete"].tap()
        XCTAssertTrue(app.staticTexts["Ode"].waitForNonExistence(timeout: 5))
        swipeRow(app, "DF64")
        app.buttons["Delete"].tap()
        wait(app.staticTexts["You cannot delete the current grinder.\nPlease select another grinder as your current grinder and try again."])
        app.buttons["OK"].tap()
        app.buttons["close-sheet"].tap()

        // Export opens the share sheet.
        app.buttons["Export backup"].tap()
        let shareSheet = app.otherElements["ActivityListView"]
        let saveToFiles = app.buttons["Save to Files"]
        let appeared = shareSheet.waitForExistence(timeout: 10) || saveToFiles.exists
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Export share sheet"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        XCTAssertTrue(appeared, "The share sheet didn't appear")
    }

    // MARK: - Delete all data

    func testDeleteAllDataTakesSeveralSteps() throws {
        let app = launch(reset: true)
        wait(app.staticTexts["Brew your first cup"])
        addBean(app, "Hair Bender", roastery: "Stumptown", color: "Dark Red")

        app.tabBars.buttons["Settings"].tap()
        let row = app.buttons["Delete all data"]
        wait(row)
        var tries = 0
        while !row.isHittable && tries < 4 {
            app.scrollViews.firstMatch.swipeUp(velocity: .slow)
            tries += 1
        }
        row.tap()

        // Step 1: the warning lists what will be deleted.
        wait(app.staticTexts["This deletes everything in Coffee Recipe"])
        XCTAssertTrue(app.staticTexts["You have 0 grinders, 0 machines, 0 drippers, 1 roastery, 1 bean, 0 recipes."].exists)
        XCTAssertTrue(app.buttons["Export Backup First"].exists)
        snap("Delete 1 warning")

        // Closing here keeps everything.
        app.buttons["close-sheet"].tap()
        wait(row)
        row.tap()
        wait(app.buttons["Continue"])
        app.buttons["Continue"].tap()

        // Step 2: Delete stays off until the whole sentence is typed.
        let delete = app.buttons["Delete All Data"]
        wait(delete)
        XCTAssertFalse(delete.isEnabled)
        type(app, "Confirmation sentence", "I agree")
        XCTAssertFalse(delete.isEnabled)
        field(app, "Confirmation sentence").typeText(" to delete all data")
        XCTAssertTrue(delete.isEnabled)
        snap("Delete 2 sentence")

        // Step 3: one last confirmation. Cancel keeps everything.
        delete.tap()
        let alert = app.alerts["Delete all data?"]
        wait(alert)
        snap("Delete 3 last confirmation")
        alert.buttons["Cancel"].tap()
        XCTAssertTrue(alert.waitForNonExistence(timeout: 3))
        delete.tap()
        wait(alert)
        alert.buttons["Delete"].tap()

        // The sheet closes and the app starts fresh.
        XCTAssertTrue(delete.waitForNonExistence(timeout: 10))
        app.tabBars.buttons["Home"].tap()
        wait(app.staticTexts["Brew your first cup"])
        XCTAssertFalse(app.staticTexts["Hair Bender"].exists)

        // It stays empty after a relaunch.
        app.terminate()
        let relaunched = launch(reset: false)
        wait(relaunched.staticTexts["Brew your first cup"])
    }

    // MARK: - Screenshots

    private func snap(_ name: String) {
        // Let sheets and animations settle.
        Thread.sleep(forTimeInterval: 1.2)
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// Captures each screen for a visual check. Doesn't assert much on its own.
    func testScreenshots() throws {
        var app = launch(reset: true)
        wait(app.staticTexts["Brew your first cup"])
        snap("01 Empty home")
        app.buttons["Add a Bean"].tap()
        type(app, "Bean name", "Hair Bender")
        type(app, "Roastery", "Stumptown")
        app.buttons["color-Dark Red"].tap()
        snap("02 Add bean")
        app.buttons["Add"].tap()
        wait(app.staticTexts["Hair Bender"])
        app.staticTexts["Hair Bender"].tap()
        wait(app.staticTexts["Add your grinder and espresso machine"])
        snap("03 Equipment setup in a bean")
        app.terminate()

        app = XCUIApplication()
        app.launchArguments = ["-speedTest"]
        launchSpeedData(app, timeout: 180)
        snap("04 Home")

        search(app, "Espresso Roastery 01")
        wait(app.staticTexts["Bean 5"])
        snap("05 Search")

        app.staticTexts["Bean 1"].press(forDuration: 1.2)
        wait(app.buttons["Pin to Top"])
        snap("06 Bean menu")
        app.buttons["Edit Bean"].tap()
        wait(app.buttons["color-Dark Red"])
        snap("07 Edit bean")
        app.buttons["Save"].tap()
        sleep(1)

        app.staticTexts["Bean 1"].tap()
        wait(app.buttons["Edit"])
        snap("08 Recipe espresso")
        app.buttons["Edit"].tap()
        wait(app.textFields["Beans"])
        snap("09 Edit recipe espresso")
        app.textFields["Beans"].tap()
        snap("10 Keyboard with Done")
        closeKeyboard(app)
        app.buttons["Save"].tap()
        wait(app.buttons["Edit"])
        app.buttons["close-sheet"].tap()

        app.tabBars.buttons["Settings"].tap()
        wait(app.buttons["Export backup"])
        snap("11 Settings")
        app.buttons["Grinders"].tap()
        wait(app.buttons["Add grinder"])
        snap("12 Grinder list")
        swipeRow(app, "Espresso Grinder 1")
        wait(app.buttons["Delete"], 3)
        app.buttons["Delete"].tap()
        wait(app.buttons["OK"])
        snap("13 Cannot delete notice")
        app.buttons["OK"].tap()
        app.buttons["close-sheet"].tap()
        app.buttons["Drippers"].tap()
        wait(app.buttons["Add dripper"])
        snap("13b Dripper list")
        app.buttons["close-sheet"].tap()

        app.tabBars.buttons["Home"].tap()
        search(app, "Drip Roastery 01")
        wait(app.staticTexts["Bean 5"])
        app.staticTexts["Bean 1"].tap()
        wait(app.buttons["Start"])
        snap("14 Recipe drip")
        app.buttons["Start"].tap()
        snap("15 Timer prompt")
        app.tap()
        sleep(2)
        snap("16 Timer running")
    }

    // MARK: - Speed test

    /// Prints timings to the device log. Read them with:
    /// xcrun simctl spawn booted log show --last 30m --predicate 'category == "SpeedTest"'
    func testSpeed() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-speedTest"]
        // The first launch creates the test data.
        launchSpeedData(app, timeout: 180)

        // Measure launch with the data already saved.
        app.terminate()
        app.launch()
        wait(app.staticTexts["Bean 1"].firstMatch, 30)

        // Search all 500 beans, open one, and save an edit.
        search(app, "Espresso Roastery 01")
        wait(app.staticTexts["Bean 5"])
        app.staticTexts["Bean 1"].tap()
        wait(app.buttons["Edit"])
        app.buttons["Edit"].tap()
        let beans = app.textFields["Beans"]
        wait(beans)
        beans.tap()
        beans.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 4) + "19")
        closeKeyboard(app)
        app.buttons["Save"].tap()
        wait(app.staticTexts["19g"])

        // Switch to drip and back inside the bean.
        app.buttons["Drip"].tap()
        wait(app.buttons["Add Recipe"])
        app.buttons["Espresso"].tap()
        wait(app.staticTexts["19g"])
        app.buttons["close-sheet"].tap()

        // A drip bean opens in drip.
        search(app, "Drip Roastery 01")
        wait(app.staticTexts["Bean 5"])
        app.staticTexts["Bean 1"].tap()
        wait(app.buttons["Start"])
        app.buttons["close-sheet"].tap()

        // Export and import all the data.
        app.terminate()
        app.launchArguments = ["-speedTest", "-speedTestBackup"]
        app.launch()
        wait(app.staticTexts["Bean 1"].firstMatch, 30)
        sleep(15)
        XCTAssertTrue(app.staticTexts["Bean 1"].firstMatch.exists)
    }
}
