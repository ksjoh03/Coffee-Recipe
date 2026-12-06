//
//  NumberText.swift
//  Coffee Recipe
//

import Foundation

/// Converts between numbers and the text in recipe fields.
enum NumberText {

    /// A non-negative number, accepting "18.5", "18,5", and non-Latin digits. Nil for anything else.
    static func double(_ text: String) -> Double? {
        let cleaned = normalize(text)
        guard !cleaned.isEmpty, let value = Double(cleaned), value.isFinite, value >= 0 else {
            return nil
        }
        return value
    }

    /// A non-negative whole number. "30" works; "1.5" and "abc" do not.
    static func wholeNumber(_ text: String) -> Int? {
        guard let value = double(text), value == value.rounded(), value <= 1_000_000 else {
            return nil
        }
        return Int(value)
    }

    /// "18" for whole numbers, otherwise up to two decimals ("18.5", "18.25").
    static func format(_ value: Double) -> String {
        let rounded = (value * 100).rounded() / 100
        if rounded == rounded.rounded() {
            return String(Int(rounded))
        }
        var text = String(format: "%.2f", rounded)
        while text.hasSuffix("0") { text.removeLast() }
        return text
    }

    /// "1:16" or "1:2.1".
    static func ratio(_ value: Double) -> String {
        "1:" + format((value * 10).rounded() / 10)
    }

    private static func normalize(_ text: String) -> String {
        var result = ""
        for character in text.trimmingCharacters(in: .whitespacesAndNewlines) {
            if character.isWholeNumber, let digit = character.wholeNumberValue {
                result += String(digit)
            } else if character == "," || character == "٫" {
                result += "."
            } else {
                result.append(character)
            }
        }
        return result
    }
}

/// Water temperature is saved in Celsius and shown in the unit chosen in Settings.
/// Each conversion takes the unit as a parameter, so tests don't depend on this device's settings.
enum TemperatureText {

    /// "celsius" or "fahrenheit", chosen in Settings. Missing until then, which follows the iPhone.
    static let unitKey = "temperatureUnit"

    static var usesFahrenheit: Bool {
        usesFahrenheit(
            choice: UserDefaults.standard.string(forKey: unitKey),
            deviceUnit: UserDefaults.standard.string(forKey: "AppleTemperatureUnit"),
            region: Locale.current.measurementSystem
        )
    }

    /// The iPhone's Temperature setting in Language & Region, or the region's usual unit
    /// when it was never changed.
    static var deviceUsesFahrenheit: Bool {
        usesFahrenheit(
            choice: nil,
            deviceUnit: UserDefaults.standard.string(forKey: "AppleTemperatureUnit"),
            region: Locale.current.measurementSystem
        )
    }

    /// The choice made in Settings wins, then the iPhone's Temperature setting, then the region.
    static func usesFahrenheit(choice: String?, deviceUnit: String?, region: Locale.MeasurementSystem) -> Bool {
        switch choice {
        case "fahrenheit": return true
        case "celsius": return false
        default: break
        }
        if let deviceUnit {
            return deviceUnit == "Fahrenheit"
        }
        return region == .us
    }

    static var unitSymbol: String {
        symbol(fahrenheit: usesFahrenheit)
    }

    static func symbol(fahrenheit: Bool) -> String {
        fahrenheit ? "°F" : "°C"
    }

    static func celsius(fromDisplayed value: Double, fahrenheit: Bool = usesFahrenheit) -> Double {
        fahrenheit ? (value - 32) * 5 / 9 : value
    }

    /// Rounded to one decimal, as the recipe shows it.
    static func displayed(fromCelsius celsius: Double, fahrenheit: Bool = usesFahrenheit) -> Double {
        let value = fahrenheit ? celsius * 9 / 5 + 32 : celsius
        return (value * 10).rounded() / 10
    }

    static func format(celsius: Double, fahrenheit: Bool = usesFahrenheit) -> String {
        NumberText.format(displayed(fromCelsius: celsius, fahrenheit: fahrenheit)) + symbol(fahrenheit: fahrenheit)
    }
}
