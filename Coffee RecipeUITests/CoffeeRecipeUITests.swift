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

    /// Closes the keyboard if it's up, with its Done button or Return. On a short screen,
    /// like the iPhone Duo's outer one, the keyboard and its suggestions can swallow the next tap.
    private func dismissKeyboard(_ app: XCUIApplication) {
        let keyboard = app.keyboards.firstMatch
        guard keyboard.exists else { return }
        // Done first: Return would add a line to a multi-line field like Notes.
        if app.buttons["Done"].exists {
            app.buttons["Done"].tap()
        } else if keyboard.buttons["Return"].exists {
            app.typeText("\n")
        }
        _ = keyboard.waitForNonExistence(timeout: 3)
    }

    /// Taps a form's Add or Save button, closing the keyboard first.
    private func submit(_ app: XCUIApplication, _ name: String, file: StaticString = #filePath, line: UInt = #line) {
        dismissKeyboard(app)
        let button = app.buttons[name]
        wait(button, file: file, line: line)
        button.tap()
    }

    /// Edit screens save on their own: wait for the "Saved" note, then close the sheet.
    private func closeAfterAutosave(_ app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        dismissKeyboard(app)
        wait(app.staticTexts["Saved"], 5, file: file, line: line)
        closeTopSheet(app, file: file, line: line)
    }

    /// Closes the top sheet and waits until it's gone, so the next tap lands on the sheet below.
    /// On small phones the sheet is still sliding away for a moment after the tap.
    private func closeTopSheet(_ app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        let closeButtons = app.buttons.matching(identifier: "close-sheet")
        let before = closeButtons.count
        // With sheets stacked, the one below can still be found. The top sheet sits lowest.
        let top = closeButtons.allElementsBoundByIndex.max { $0.frame.minY < $1.frame.minY }
        (top ?? closeButtons.firstMatch).tap()
        let deadline = Date().addingTimeInterval(5)
        while closeButtons.count >= before && Date() < deadline {
            RunLoop.current.run(until: Date().addingTimeInterval(0.1))
        }
        XCTAssertLessThan(closeButtons.count, before, "The sheet didn't close", file: file, line: line)
    }

    /// A tab: in the tab bar on most phones, or down the side on the iPhone Duo's outer screen.
    private func tab(_ app: XCUIApplication, _ name: String) -> XCUIElement {
        let inTabBar = app.tabBars.buttons[name]
        if inTabBar.exists { return inTabBar }
        return app.buttons.matching(NSPredicate(format: "label == %@ AND identifier IN %@", name, ["house", "gear"])).firstMatch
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
        dismissKeyboard(app)
        app.buttons["color-\(color)"].tap()
        submit(app, "Add")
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
        submit(app, "Save")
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
        submit(app, "Add")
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
        submit(app, "Add")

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
        submit(app, "Add")

        wait(app.staticTexts["15g"])
        XCTAssertTrue(app.staticTexts["1:8.7"].exists)
        XCTAssertTrue(app.staticTexts["Bloom"].exists)
        XCTAssertTrue(app.staticTexts["1st Pour"].exists)
        XCTAssertTrue(app.staticTexts["130g"].exists)

        // Timer: a tap starts the bloom, then the first pour starts on its own, then done.
        app.buttons["Start"].tap()
        wait(app.buttons["Tap the screen to start your bloom"])
        app.buttons["Tap the screen to start your bloom"].tap()
        wait(app.staticTexts["Step 2 of 2"], 10)
        XCTAssertTrue(app.staticTexts["130g"].exists)
        XCTAssertFalse(app.buttons["Tap the screen to start your first pour"].exists)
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
        submit(app, "Add")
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
        tab(app, "Settings").tap()
        app.buttons["Grinders"].tap()
        wait(app.buttons["Add grinder"])
        XCTAssertTrue(app.cells.staticTexts["2 recipes \u{00B7} In use for espresso and drip"].exists)
        app.buttons["Add grinder"].tap()
        type(app, "Grinder name", "Ode")
        submit(app, "Add")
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

    // MARK: - More helpers

    /// Any element whose label contains this text, such as a banner read as one line.
    private func element(_ app: XCUIApplication, containing text: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    /// Replaces a field's text. Taps near its end, so deleting removes what's there.
    private func replace(_ app: XCUIApplication, _ name: String, with text: String) {
        let element = field(app, name)
        wait(element)
        element.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
        let current = element.value as? String ?? ""
        element.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: current.count + 2) + text)
    }

    /// Picks °C or °F in Settings.
    private func setTemperatureUnit(_ app: XCUIApplication, fahrenheit: Bool) {
        tab(app, "Settings").tap()
        let names = fahrenheit ? ["Fahrenheit", "°F"] : ["Celsius", "°C"]
        let segment = app.buttons.matching(NSPredicate(format: "label IN %@", names)).firstMatch
        wait(segment)
        segment.tap()
        XCTAssertTrue(segment.isSelected, "\(names[0]) wasn't selected")
    }

    /// From the first-launch checklist: a bean, drip equipment, and a drip recipe with a bloom and one pour.
    private func addDripRecipe(_ app: XCUIApplication, bean: String, temperature: String = "93", bloomSeconds: String = "2") {
        addBean(app, bean, roastery: "Onyx", color: "Grape")
        app.staticTexts[bean].tap()
        wait(app.buttons["Drip"])
        app.buttons["Drip"].tap()
        setUpEquipment(app, mode: "drip", grinder: "C40", tool: "V60")
        app.buttons["Add Recipe"].tap()
        type(app, "Beans", "15")
        type(app, "Grind level", "20")
        if !temperature.isEmpty {
            type(app, "Water Temperature", temperature)
        }
        type(app, "Bloom", "30")
        type(app, "Bloom time", bloomSeconds)
        type(app, "1st Pour", "100")
        type(app, "1st Pour time", "2")
        closeKeyboard(app)
        submit(app, "Add")
        wait(app.staticTexts["15g"])
    }

    // MARK: - Temperature unit

    /// The °C/°F row fits on any phone: run it on the smallest (iPhone SE) and a large one.
    /// The switch narrows on small screens instead of cutting off the label or wrapping.
    func testTemperatureRowFitsOnOneLine() throws {
        let app = launch(reset: true)
        wait(app.staticTexts["Brew your first cup"])
        tab(app, "Settings").tap()

        let label = app.staticTexts["Water temperature"]
        let celsius = app.buttons.matching(NSPredicate(format: "label IN %@", ["Celsius", "°C"])).firstMatch
        let fahrenheit = app.buttons.matching(NSPredicate(format: "label IN %@", ["Fahrenheit", "°F"])).firstMatch
        wait(label)
        wait(celsius)

        // The switch sits beside the label, not under it or on top of it.
        XCTAssertEqual(label.frame.midY, celsius.frame.midY, accuracy: 6, "The switch moved under the label")
        XCTAssertLessThanOrEqual(label.frame.maxX, celsius.frame.minX, "The switch covers the label")
        XCTAssertLessThanOrEqual(fahrenheit.frame.maxX, app.windows.firstMatch.frame.maxX, "The switch runs off the screen")

        // The label isn't cut short ("Water tempera…").
        let fullWidth = ("Water temperature" as NSString)
            .size(withAttributes: [.font: UIFont.preferredFont(forTextStyle: .body)]).width
        XCTAssertGreaterThanOrEqual(label.frame.width, fullWidth - 1, "The label is cut off")

        // Each unit is still an easy target.
        XCTAssertGreaterThanOrEqual(celsius.frame.width, 44)
        XCTAssertGreaterThanOrEqual(fahrenheit.frame.width, 44)

        // The row is the same height as the others.
        let row = app.cells.containing(.staticText, identifier: "Water temperature").firstMatch
        let otherRow = app.cells.containing(.staticText, identifier: "iCloud sync").firstMatch
        wait(row)
        wait(otherRow)
        XCTAssertEqual(row.frame.height, otherRow.frame.height, accuracy: 1, "The row is taller than the others")

        // And it still switches.
        fahrenheit.tap()
        XCTAssertTrue(fahrenheit.isSelected)
        celsius.tap()
        XCTAssertTrue(celsius.isSelected)
    }

    func testTemperatureUnitSwitch() throws {
        var app = launch(reset: true)
        wait(app.staticTexts["Brew your first cup"])
        setTemperatureUnit(app, fahrenheit: false)
        tab(app, "Home").tap()
        addDripRecipe(app, bean: "Geometry")
        wait(app.staticTexts["93°C"])
        app.buttons["close-sheet"].tap()

        // In Fahrenheit, the recipe and the form both convert.
        setTemperatureUnit(app, fahrenheit: true)
        tab(app, "Home").tap()
        app.staticTexts["Geometry"].tap()
        wait(app.staticTexts["199.4°F"])
        app.buttons["Edit"].tap()
        let temperature = app.textFields["Water Temperature"]
        wait(temperature)
        XCTAssertEqual(temperature.value as? String, "199.4")
        XCTAssertTrue(app.staticTexts["°F"].exists)
        // Closing without touching it keeps exactly 93°C.
        closeTopSheet(app)
        wait(app.staticTexts["199.4°F"])
        app.buttons["close-sheet"].tap()

        // A new temperature typed in Fahrenheit is saved in Celsius.
        app.staticTexts["Geometry"].tap()
        app.buttons["Edit"].tap()
        replace(app, "Water Temperature", with: "212")
        closeAfterAutosave(app)
        wait(app.staticTexts["212°F"])
        app.buttons["close-sheet"].tap()

        setTemperatureUnit(app, fahrenheit: false)
        tab(app, "Home").tap()
        app.staticTexts["Geometry"].tap()
        wait(app.staticTexts["100°C"])
        app.buttons["close-sheet"].tap()

        // The choice survives a restart.
        app.terminate()
        app = launch(reset: false)
        wait(app.staticTexts["Geometry"])
        app.staticTexts["Geometry"].tap()
        wait(app.staticTexts["100°C"])
    }

    // MARK: - Recipe form

    func testRecipeFormChecksEditsAndDeletes() throws {
        let app = launch(reset: true)
        wait(app.staticTexts["Brew your first cup"])
        addBean(app, "Geometry", roastery: "Onyx", color: "Grape")
        app.staticTexts["Geometry"].tap()
        wait(app.buttons["Drip"])
        app.buttons["Drip"].tap()
        setUpEquipment(app, mode: "drip", grinder: "C40", tool: "V60")
        app.buttons["Add Recipe"].tap()

        // Add stays off until the required fields are in.
        let add = app.buttons["Add"]
        wait(add)
        XCTAssertFalse(add.isEnabled)
        type(app, "Beans", "15")
        type(app, "Grind level", "20")
        closeKeyboard(app)
        XCTAssertTrue(add.isEnabled)

        // A pour needs both its grams and its time.
        let message = app.staticTexts["Enter both grams and time for each pour."]
        type(app, "Bloom", "30")
        closeKeyboard(app)
        wait(message)
        XCTAssertFalse(add.isEnabled)
        type(app, "Bloom time", "40")
        closeKeyboard(app)
        XCTAssertTrue(message.waitForNonExistence(timeout: 3))
        XCTAssertTrue(add.isEnabled)

        // A pour typed in a later row, with empty rows above it, becomes the 1st pour.
        type(app, "3rd Pour", "200")
        type(app, "3rd Pour time", "60")
        closeKeyboard(app)
        add.tap()
        wait(app.staticTexts["1st Pour"])
        XCTAssertTrue(app.staticTexts["Bloom"].exists)
        XCTAssertFalse(app.staticTexts["3rd Pour"].exists)
        XCTAssertTrue(app.staticTexts["230g"].exists)

        // Editing saves on its own, with no Save button.
        app.buttons["Edit"].tap()
        XCTAssertFalse(app.buttons["Save"].exists)
        replace(app, "Beans", with: "16")
        closeKeyboard(app)
        wait(app.staticTexts["Saved"], 5)

        // A change that can't be saved yet says so, and the last saved version stays.
        replace(app, "Bloom time", with: "")
        closeKeyboard(app)
        wait(app.staticTexts["Enter both grams and time for each pour. Your last saved version is kept."])
        closeTopSheet(app)
        wait(app.staticTexts["16g"])
        XCTAssertTrue(app.staticTexts["40s"].exists)

        // Deleting asks first, then the bean has no drip recipe.
        app.buttons["Edit"].tap()
        let delete = app.buttons["Delete"]
        wait(delete)
        delete.tap()
        let confirm = app.buttons["Delete Recipe"]
        wait(confirm)
        confirm.tap()
        wait(app.buttons["Add Recipe"])
    }

    // MARK: - Timer and checklist

    func testTimerCancelAndChecklistProgress() throws {
        var app = launch(reset: true)
        wait(app.staticTexts["Brew your first cup"])
        XCTAssertTrue(element(app, containing: "save a recipe").exists)

        // The checklist moves to one line above the beans and counts each step.
        addBean(app, "Kenya", color: "Grass")
        wait(element(app, containing: "1 of 4"))
        app.staticTexts["Kenya"].tap()
        wait(app.buttons["Drip"])
        app.buttons["Drip"].tap()
        setUpEquipment(app, mode: "drip", grinder: "C40", tool: "V60")
        app.buttons["close-sheet"].tap()
        wait(element(app, containing: "2 of 4"))

        app.staticTexts["Kenya"].tap()
        app.buttons["Add Recipe"].tap()
        type(app, "Beans", "15")
        type(app, "Grind level", "20")
        type(app, "Bloom", "30")
        type(app, "Bloom time", "20")
        type(app, "1st Pour", "100")
        type(app, "1st Pour time", "2")
        closeKeyboard(app)
        submit(app, "Add")
        wait(app.buttons["Start"])

        // Cancel during a pour goes back to the recipe.
        app.buttons["Start"].tap()
        let bloom = app.buttons["Tap the screen to start your bloom"]
        wait(bloom)
        bloom.tap()
        let cancel = app.buttons["brew-cancel"]
        wait(cancel, 5)
        cancel.tap()
        wait(app.buttons["Start"])
        app.buttons["close-sheet"].tap()
        wait(element(app, containing: "3 of 4"))

        // Shorten the bloom, then brew to the end.
        app.staticTexts["Kenya"].tap()
        app.buttons["Edit"].tap()
        replace(app, "Bloom time", with: "2")
        closeAfterAutosave(app)
        wait(app.buttons["Start"])
        app.buttons["Start"].tap()
        wait(bloom)
        bloom.tap()
        // No tap for the first pour: it follows the bloom on its own.
        let done = app.buttons["Your Coffee is done! Enjoy!"]
        wait(done, 10)
        done.tap()
        app.buttons["close-sheet"].tap()

        // The first brew finishes the checklist.
        wait(element(app, containing: "You're all set"))
        app.buttons["close-banner"].tap()
        XCTAssertTrue(element(app, containing: "You're all set").waitForNonExistence(timeout: 3))

        // Neither comes back after a restart.
        app.terminate()
        app = launch(reset: false)
        wait(app.staticTexts["Kenya"])
        XCTAssertFalse(element(app, containing: "Get started").exists)
        XCTAssertFalse(element(app, containing: "You're all set").exists)
    }

    // MARK: - Beans

    func testBeanDuplicateEditAndDelete() throws {
        let app = launch(reset: true)
        wait(app.staticTexts["Brew your first cup"])
        addBean(app, "Kenya", roastery: "Sey", color: "Grass")

        // The same name from the same roastery (in any case) is refused.
        app.buttons["Add bean"].tap()
        type(app, "Bean name", "Kenya")
        type(app, "Roastery", "sey")
        app.buttons["color-Lemon"].tap()
        submit(app, "Add")
        wait(app.staticTexts["You already have a bean with this name from this roastery. Please choose a different name."])
        app.buttons["close-sheet"].tap()
        XCTAssertEqual(app.staticTexts.matching(identifier: "Kenya").count, 1)

        // Rename it from the card's menu.
        app.staticTexts["Kenya"].press(forDuration: 1.2)
        let edit = app.buttons["Edit Bean"]
        wait(edit)
        edit.tap()
        replace(app, "Bean name", with: "Kenya AA")
        // Return closes the keyboard and its autocorrect suggestion, which can swallow the close tap.
        field(app, "Bean name").typeText("\n")
        XCTAssertFalse(app.buttons["Save"].exists)
        closeAfterAutosave(app)
        wait(app.staticTexts["Kenya AA"])
        XCTAssertFalse(app.staticTexts["Kenya"].exists)

        // Delete asks first.
        app.staticTexts["Kenya AA"].press(forDuration: 1.2)
        wait(edit)
        edit.tap()
        let delete = app.buttons["Delete"]
        wait(delete)
        delete.tap()
        let confirm = app.buttons["Yes, delete it"]
        wait(confirm)
        confirm.tap()
        XCTAssertTrue(app.staticTexts["Kenya AA"].waitForNonExistence(timeout: 5))
        // With no beans left, the checklist is back.
        wait(app.staticTexts["Brew your first cup"])
    }

    // MARK: - Equipment lists

    func testDripperListAddsRenamesAndRefusesDuplicates() throws {
        let app = launch(reset: true)
        wait(app.staticTexts["Brew your first cup"])
        tab(app, "Settings").tap()
        app.buttons["Drippers"].tap()
        wait(app.staticTexts["No drippers yet"])
        app.buttons["Add Dripper"].tap()
        type(app, "Dripper name", "V60")
        submit(app, "Add")
        wait(app.cells.staticTexts["V60"])
        XCTAssertTrue(app.cells.staticTexts["No recipes yet"].exists)

        // The same name, with spaces around it, is refused.
        app.buttons["Add dripper"].tap()
        type(app, "Dripper name", " V60 ")
        submit(app, "Add")
        wait(app.staticTexts["You already have a dripper with this name. Please choose a different name."])
        app.buttons["close-sheet"].firstMatch.tap()
        XCTAssertEqual(app.cells.staticTexts.matching(identifier: "V60").count, 1)

        // Rename from the row's menu.
        app.cells.staticTexts["V60"].press(forDuration: 1.2)
        let rename = app.buttons["Rename"]
        wait(rename)
        rename.tap()
        replace(app, "Dripper name", with: "Hario V60")
        XCTAssertFalse(app.buttons["Save"].exists)
        closeAfterAutosave(app)
        wait(app.cells.staticTexts["Hario V60"])

        // The only dripper is the current one, so it can't be deleted.
        swipeRow(app, "Hario V60")
        app.buttons["Delete"].tap()
        wait(app.staticTexts["You cannot delete the current dripper.\nPlease select another dripper as your current dripper and try again."])
        app.buttons["OK"].tap()
    }

    // MARK: - Delete all data

    func testDeleteAllDataTakesSeveralSteps() throws {
        let app = launch(reset: true)
        wait(app.staticTexts["Brew your first cup"])
        addBean(app, "Hair Bender", roastery: "Stumptown", color: "Dark Red")

        tab(app, "Settings").tap()
        let row = app.buttons["Delete all data"]
        // The list only builds rows near the screen, so scroll before looking for it.
        wait(tab(app, "Settings"))
        let list = app.collectionViews.firstMatch.exists ? app.collectionViews.firstMatch : app.scrollViews.firstMatch
        var tries = 0
        while !(row.exists && row.isHittable) && tries < 6 {
            list.swipeUp(velocity: .slow)
            tries += 1
        }
        wait(row)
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
        tab(app, "Home").tap()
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
        submit(app, "Add")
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
        closeTopSheet(app)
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
        closeTopSheet(app)
        wait(app.buttons["Edit"])
        app.buttons["close-sheet"].tap()

        tab(app, "Settings").tap()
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

        tab(app, "Home").tap()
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
        closeAfterAutosave(app)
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
