//
//  Constants.swift
//  Travo
//
//  Created on 2025
//

import Foundation
import SwiftUI

// MARK: - App Constants
struct Constants {
    // MARK: - App Info
    struct App {
        static let name = "Travo"
        static let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        static let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        static let bundleId = Bundle.main.bundleIdentifier ?? "com.app.travo"
        static let supportEmail = "support@travo.app"
        static let importEmail = "import@travo.app"
        static let websiteURL = "https://travo.app"
        static let privacyURL = "https://travo.app/privacy"
        static let termsURL = "https://travo.app/terms"
    }
    
    // MARK: - Storage Keys
    struct Storage {
        static let trips = "SavedTrips"
        static let settings = "UserSettings"
        static let onboardingCompleted = "OnboardingCompleted"
        static let lastSyncDate = "LastSyncDate"
        static let userProfile = "UserProfile"
        static let favoriteDestinations = "FavoriteDestinations"
    }
    
    // MARK: - Notification Identifiers
    struct Notifications {
        static let tripReminder = "trip_reminder"
        static let activityReminder = "activity_reminder"
        static let flightCheckin = "flight_checkin"
        static let hotelCheckin = "hotel_checkin"
        static let expenseReminder = "expense_reminder"
        static let weatherAlert = "weather_alert"
    }
    
    // MARK: - API Keys (Store securely in production)
    struct API {
        static let weatherAPIKey = "YOUR_OPENWEATHERMAP_API_KEY"
        static let flightAPIKey = "YOUR_FLIGHTAWARE_API_KEY"
        static let googleMapsAPIKey = "YOUR_GOOGLE_MAPS_API_KEY"
        static let currencyAPIKey = "YOUR_FIXER_API_KEY"
    }
    
    // MARK: - API Endpoints
    struct Endpoints {
        static let weatherBase = "https://api.openweathermap.org/data/2.5"
        static let flightBase = "https://aeroapi.flightaware.com/aeroapi"
        static let currencyBase = "https://api.fixer.io/latest"
        static let geocodingBase = "https://maps.googleapis.com/maps/api/geocode"
    }
    
    // MARK: - Date Formats
    struct DateFormats {
        static let api = "yyyy-MM-dd'T'HH:mm:ss'Z'"
        static let display = "MMM d, yyyy"
        static let displayWithTime = "MMM d, yyyy 'at' h:mm a"
        static let shortDate = "MM/dd/yyyy"
        static let time = "h:mm a"
        static let time24 = "HH:mm"
    }
    
    // MARK: - Limits
    struct Limits {
        static let maxTripsFreeTier = 3
        static let maxActivitiesPerTrip = 100
        static let maxDocumentsPerTrip = 50
        static let maxDocumentSizeMB = 10
        static let maxImageSizeMB = 5
        static let maxNotesLength = 5000
        static let maxTripNameLength = 100
        static let maxActivityTitleLength = 200
    }
    
    // MARK: - Default Values
    struct Defaults {
        static let currency = "USD"
        static let temperatureUnit = "Celsius"
        static let distanceUnit = "Kilometers"
        static let notificationMinutesBefore = 30
        static let tripReminderDaysBefore = 1
        static let mapZoomLevel = 0.1
    }
    
    // MARK: - Subscription
    struct Subscription {
        static let monthlyPriceUSD = 4.99
        static let yearlyPriceUSD = 49.99
        static let monthlyProductId = "com.travo.premium.monthly"
        static let yearlyProductId = "com.travo.premium.yearly"
        static let sharedSecretKey = "YOUR_SHARED_SECRET"
    }
    
    // MARK: - Colors
    struct Colors {
        static let primaryBlue = Color(hex: "007AFF")
        static let secondaryPurple = Color(hex: "5856D6")
        static let successGreen = Color(hex: "34C759")
        static let warningOrange = Color(hex: "FF9500")
        static let errorRed = Color(hex: "FF3B30")
        static let backgroundLight = Color(hex: "F2F2F7")
        static let backgroundDark = Color(hex: "1C1C1E")
    }
    
    // MARK: - Fonts
    struct Fonts {
        static let largeTitle = Font.largeTitle
        static let title = Font.title
        static let headline = Font.headline
        static let body = Font.body
        static let caption = Font.caption
        
        static let customTitle = Font.custom("SF Pro Display", size: 28)
        static let customBody = Font.custom("SF Pro Text", size: 17)
    }
    
    // MARK: - Animation
    struct Animation {
        static let defaultDuration = 0.3
        static let springDamping = 0.8
        static let springResponse = 0.5
    }
    
    // MARK: - Regular Expressions
    struct Regex {
        static let email = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        static let phoneNumber = "^[+]?[(]?[0-9]{1,3}[)]?[-\\s\\.]?[(]?[0-9]{1,3}[)]?[-\\s\\.]?[0-9]{3,5}[-\\s\\.]?[0-9]{4,6}$"
        static let flightNumber = "^[A-Z]{2}\\s*\\d{1,4}$"
        static let airportCode = "^[A-Z]{3}$"
        static let confirmationNumber = "^[A-Z0-9]{6,12}$"
    }
    
    // MARK: - Supported Airlines
    struct Airlines {
        static let list = [
            "American Airlines": "AA",
            "Delta Air Lines": "DL",
            "United Airlines": "UA",
            "Southwest Airlines": "WN",
            "Alaska Airlines": "AS",
            "JetBlue Airways": "B6",
            "Spirit Airlines": "NK",
            "Frontier Airlines": "F9",
            "Air Canada": "AC",
            "British Airways": "BA",
            "Lufthansa": "LH",
            "Air France": "AF",
            "KLM": "KL",
            "Emirates": "EK",
            "Qatar Airways": "QR",
            "Singapore Airlines": "SQ",
            "Cathay Pacific": "CX",
            "Japan Airlines": "JL",
            "All Nippon Airways": "NH",
            "Qantas": "QF"
        ]
    }
    
    // MARK: - Supported Currencies
    struct Currencies {
        static let list = [
            "USD": "$",
            "EUR": "€",
            "GBP": "£",
            "JPY": "¥",
            "CNY": "¥",
            "AUD": "A$",
            "CAD": "C$",
            "CHF": "Fr",
            "SEK": "kr",
            "NZD": "NZ$",
            "SGD": "S$",
            "HKD": "HK$",
            "NOK": "kr",
            "MXN": "$",
            "INR": "₹",
            "RUB": "₽",
            "ZAR": "R",
            "BRL": "R$",
            "AED": "د.إ",
            "THB": "฿"
        ]
    }
    
    // MARK: - Time Zones
    struct TimeZones {
        static let popular = [
            "America/New_York",
            "America/Chicago",
            "America/Denver",
            "America/Los_Angeles",
            "Europe/London",
            "Europe/Paris",
            "Europe/Berlin",
            "Europe/Rome",
            "Asia/Tokyo",
            "Asia/Shanghai",
            "Asia/Singapore",
            "Asia/Dubai",
            "Australia/Sydney",
            "Australia/Melbourne",
            "Pacific/Auckland",
            "Pacific/Honolulu"
        ]
    }
}

// MARK: - Environment Keys
struct AppEnvironmentKey: EnvironmentKey {
    static let defaultValue = Constants.App.self
}

extension EnvironmentValues {
    var appConstants: Constants.App.Type {
        get { self[AppEnvironmentKey.self] }
        set { self[AppEnvironmentKey.self] = newValue }
    }
}

// MARK: - Color Extension for Hex
extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue:  Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}
