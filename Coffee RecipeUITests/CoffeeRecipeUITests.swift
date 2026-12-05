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

    /// Opens the speed test data in espresso mode, whichever mode the last run left it in.
    private func launchSpeedData(_ app: XCUIApplication, timeout: TimeInterval) {
        app.launch()
        let espresso = app.staticTexts["Espresso Roastery 01"]
        let drip = app.staticTexts["Drip Roastery 01"]
        let deadline = Date().addingTimeInterval(timeout)
        while !espresso.exists && !drip.exists && Date() < deadline {
            _ = espresso.waitForExistence(timeout: 1)
        }
        if drip.exists {
            app.tabBars.buttons["Settings"].tap()
            app.buttons["Espresso"].tap()
            app.tabBars.buttons["Home"].tap()
        }
        wait(espresso, 10)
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

    private func addBasics(_ app: XCUIApplication, grinder: String, tool: String, roastery: String, bean: String, color: String) {
        wait(app.staticTexts["Add a grinder and tool to get started"])
        type(app, "Grinder Name", grinder)
        type(app, "Tool Name", tool)
        app.buttons["Go"].tap()

        wait(app.buttons["Tap to add a new roastery"])
        app.buttons["Tap to add a new roastery"].tap()
        type(app, "Roastery name", roastery)
        app.buttons["Add"].tap()
        wait(app.staticTexts[roastery])

        app.buttons["Add bean"].tap()
        type(app, "Bean name", bean)
        app.buttons["color-\(color)"].tap()
        app.buttons["Add"].tap()
        wait(app.staticTexts[bean])
    }

    // MARK: - Main flow

    func testEspressoDripTimerAndRestart() throws {
        var app = launch(reset: true)

        // First launch: onboarding with import.
        wait(app.staticTexts["Add a grinder and tool to get started"])
        XCTAssertTrue(app.buttons["Import Backup"].exists)

        // Espresso: grinder, tool, roastery, bean with roast date, recipe.
        type(app, "Grinder Name", "DF64")
        type(app, "Tool Name", "Linea Mini")
        app.buttons["Go"].tap()
        wait(app.buttons["Tap to add a new roastery"])
        app.buttons["Tap to add a new roastery"].tap()
        type(app, "Roastery name", "Stumptown")
        app.buttons["Add"].tap()
        wait(app.staticTexts["Stumptown"])
        XCTAssertTrue(app.staticTexts["Espresso Mode"].exists)

        app.buttons["Add bean"].tap()
        type(app, "Bean name", "Hair Bender")
        app.buttons["color-Dark Red"].tap()
        let roastToggle = app.switches["Roast date"]
        wait(roastToggle)
        roastToggle.switches.firstMatch.exists ? roastToggle.switches.firstMatch.tap() : roastToggle.tap()
        app.buttons["Add"].tap()
        wait(app.staticTexts["Hair Bender"])
        wait(app.staticTexts["Roasted today"])

        app.staticTexts["Hair Bender"].tap()
        wait(app.buttons["Tap to add recipe"])
        app.buttons["Tap to add recipe"].tap()
        type(app, "Beans", "18")
        type(app, "Grind level low", "12")
        type(app, "Grind level high", "14")
        type(app, "Extraction", "36")
        type(app, "Shot Time", "28")
        closeKeyboard(app)
        type(app, "Notes", "Grind finer if sour")
        closeKeyboard(app)
        app.buttons["Add"].tap()

        wait(app.staticTexts["18g"])
        XCTAssertTrue(app.staticTexts["12 - 14"].exists)
        XCTAssertTrue(app.staticTexts["36g"].exists)
        XCTAssertTrue(app.staticTexts["28s"].exists)
        XCTAssertTrue(app.staticTexts["1:2"].exists)
        XCTAssertTrue(app.staticTexts["Grind finer if sour"].exists)
        app.buttons["Close"].tap()

        // Data survives a restart.
        app.terminate()
        app = launch(reset: false)
        wait(app.staticTexts["Stumptown"])
        wait(app.staticTexts["Hair Bender"])
        app.staticTexts["Hair Bender"].tap()
        wait(app.staticTexts["18g"])
        app.buttons["Close"].tap()

        // Drip mode has its own grinders, tools, and roasteries.
        app.tabBars.buttons["Settings"].tap()
        app.buttons["Drip"].tap()
        app.tabBars.buttons["Home"].tap()
        addBasics(app, grinder: "C40", tool: "V60", roastery: "Onyx", bean: "Geometry", color: "Grape")

        app.staticTexts["Geometry"].tap()
        wait(app.buttons["Tap to add recipe"])
        app.buttons["Tap to add recipe"].tap()
        type(app, "Beans", "15")
        type(app, "Grind level low", "20")
        type(app, "Grind level high", "22")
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
        wait(app.staticTexts["Tap the screen to start your bloom"])
        app.staticTexts["Tap the screen to start your bloom"].tap()
        wait(app.staticTexts["Tap the screen to start your first pour"], 10)
        app.staticTexts["Tap the screen to start your first pour"].tap()
        let done = app.buttons["Your Coffee is done! Enjoy!"]
        wait(done, 10)
        done.tap()
        wait(app.buttons["Start"])
        app.buttons["Close"].tap()

        // The current grinder can't be deleted; an unused one can.
        app.tabBars.buttons["Settings"].tap()
        app.buttons["Change or Edit grinder"].tap()
        wait(app.buttons["+ Add new grinder"])
        app.buttons["+ Add new grinder"].tap()
        type(app, "Grinder name", "Ode")
        app.buttons["Add"].tap()
        // Adding makes it current and keeps the list open; tap C40 to switch back.
        wait(app.staticTexts["Ode"])
        app.staticTexts["C40"].tap()
        wait(app.buttons["Change or Edit grinder"])
        app.buttons["Change or Edit grinder"].tap()
        wait(app.staticTexts["Ode"])
        swipeRow(app, "Ode")
        app.buttons["Delete"].tap()
        XCTAssertTrue(app.staticTexts["Ode"].waitForNonExistence(timeout: 5))
        swipeRow(app, "C40")
        app.buttons["Delete"].tap()
        wait(app.staticTexts["You cannot delete the current grinder.\nPlease select another grinder as your current grinder and try again."])
        app.buttons["OK"].tap()
        app.buttons["Close"].tap()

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
        addBasics(app, grinder: "DF64", tool: "Linea Mini", roastery: "Stumptown", bean: "Hair Bender", color: "Dark Red")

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
        XCTAssertTrue(app.staticTexts["You have 1 grinder, 1 tool, 1 roastery, 1 bean, 0 recipes."].exists)
        XCTAssertTrue(app.buttons["Export Backup First"].exists)
        snap("Delete 1 warning")

        // Closing here keeps everything.
        app.buttons["Close"].tap()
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
        wait(app.staticTexts["Add a grinder and tool to get started"])
        XCTAssertFalse(app.staticTexts["Hair Bender"].exists)

        // It stays empty after a relaunch.
        app.terminate()
        let relaunched = launch(reset: false)
        wait(relaunched.staticTexts["Add a grinder and tool to get started"])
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
        wait(app.staticTexts["Add a grinder and tool to get started"])
        snap("01 Onboarding")
        app.terminate()

        app = XCUIApplication()
        app.launchArguments = ["-speedTest"]
        launchSpeedData(app, timeout: 180)
        snap("02 Home espresso")

        app.staticTexts["Espresso Roastery 01"].tap()
        wait(app.staticTexts["Roastery Selection"])
        snap("03 Roastery list")
        app.buttons["Close"].tap()

        app.staticTexts["Bean 1"].press(forDuration: 1.0)
        wait(app.buttons["color-Dark Red"])
        snap("04 Edit bean")
        app.buttons["Save"].tap()
        sleep(1)

        app.staticTexts["Bean 1"].tap()
        wait(app.buttons["Edit"])
        snap("05 Recipe espresso")
        app.buttons["Edit"].tap()
        wait(app.textFields["Beans"])
        snap("06 Edit recipe espresso")
        app.textFields["Beans"].tap()
        snap("07 Keyboard with Done")
        closeKeyboard(app)
        app.buttons["Save"].tap()
        wait(app.buttons["Edit"])
        app.buttons["Close"].tap()

        app.tabBars.buttons["Settings"].tap()
        wait(app.buttons["Export backup"])
        snap("08 Settings")
        app.buttons["Change or Edit grinder"].tap()
        wait(app.buttons["+ Add new grinder"])
        snap("09 Grinder list")
        swipeRow(app, "Espresso Grinder 1")
        wait(app.buttons["Delete"], 3)
        app.buttons["Delete"].tap()
        wait(app.buttons["OK"])
        snap("10 Cannot delete notice")
        app.buttons["OK"].tap()
        app.buttons["Close"].tap()

        app.buttons["Drip"].tap()
        app.tabBars.buttons["Home"].tap()
        wait(app.staticTexts["Drip Roastery 01"])
        app.staticTexts["Bean 1"].tap()
        wait(app.buttons["Start"])
        snap("11 Recipe drip")
        app.buttons["Start"].tap()
        snap("12 Timer prompt")
        app.tap()
        sleep(2)
        snap("13 Timer running")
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
        wait(app.staticTexts["Espresso Roastery 01"], 30)

        // Open a bean's recipe and save an edit.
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
        app.buttons["Close"].tap()

        // Switch mode, then open Home.
        app.tabBars.buttons["Settings"].tap()
        app.buttons["Drip"].tap()
        app.tabBars.buttons["Home"].tap()
        wait(app.staticTexts["Drip Roastery 01"])
        app.tabBars.buttons["Settings"].tap()
        app.buttons["Espresso"].tap()
        app.tabBars.buttons["Home"].tap()
        wait(app.staticTexts["Espresso Roastery 01"])

        // Export and import all the data.
        app.terminate()
        app.launchArguments = ["-speedTest", "-speedTestBackup"]
        app.launch()
        wait(app.staticTexts["Espresso Roastery 01"], 30)
        sleep(15)
        XCTAssertTrue(app.staticTexts["Espresso Roastery 01"].exists)
    }
}
