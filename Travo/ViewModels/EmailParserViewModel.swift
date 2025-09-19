//
//  EmailParserViewModel.swift
//  Travo
//
//  Created on 2025
//

import Foundation
import SwiftUI
import Combine
import NaturalLanguage
import MessageUI

// MARK: - Booking Type
enum BookingType {
    case flight
    case hotel
    case carRental
    case restaurant
    case unknown
}

// MARK: - Parsed Booking
struct ParsedBooking {
    let type: BookingType
    let title: String
    let confirmationNumber: String?
    let startDate: Date?
    let endDate: Date?
    let location: String?
    let details: [String: Any]
}

// MARK: - Email Parser View Model
@MainActor
class EmailParserViewModel: ObservableObject {
    @Published var isProcessing: Bool = false
    @Published var parsedBookings: [ParsedBooking] = []
    @Published var errorMessage: String?
    @Published var successMessage: String?
    
    private var cancellables = Set<AnyCancellable>()
    
    // Email patterns for different booking types
    private let flightPatterns = [
        "confirmation number",
        "booking reference",
        "flight number",
        "departure",
        "arrival",
        "airline"
    ]
    
    private let hotelPatterns = [
        "check-in",
        "check-out",
        "reservation",
        "confirmation",
        "hotel",
        "property"
    ]
    
    private let carRentalPatterns = [
        "pickup",
        "drop-off",
        "rental",
        "vehicle",
        "car"
    ]
    
    private let restaurantPatterns = [
        "reservation",
        "party size",
        "guests",
        "table",
        "dining"
    ]
    
    // MARK: - Main Parse Method
    func parseEmail(_ emailContent: String) async {
        isProcessing = true
        errorMessage = nil
        successMessage = nil
        parsedBookings = []
        
        do {
            let bookingType = detectBookingType(emailContent)
            
            switch bookingType {
            case .flight:
                if let booking = parseFlightBooking(emailContent) {
                    parsedBookings.append(booking)
                }
            case .hotel:
                if let booking = parseHotelBooking(emailContent) {
                    parsedBookings.append(booking)
                }
            case .carRental:
                if let booking = parseCarRentalBooking(emailContent) {
                    parsedBookings.append(booking)
                }
            case .restaurant:
                if let booking = parseRestaurantBooking(emailContent) {
                    parsedBookings.append(booking)
                }
            case .unknown:
                throw EmailParsingError.unknownBookingType
            }
            
            if !parsedBookings.isEmpty {
                successMessage = "Successfully parsed \(parsedBookings.count) booking(s)"
            }
        } catch {
            errorMessage = error.localizedDescription
        }
        
        isProcessing = false
    }
    
    // MARK: - Booking Type Detection
    private func detectBookingType(_ content: String) -> BookingType {
        let lowercasedContent = content.lowercased()
        
        let flightScore = flightPatterns.filter { lowercasedContent.contains($0) }.count
        let hotelScore = hotelPatterns.filter { lowercasedContent.contains($0) }.count
        let carScore = carRentalPatterns.filter { lowercasedContent.contains($0) }.count
        let restaurantScore = restaurantPatterns.filter { lowercasedContent.contains($0) }.count
        
        let scores = [
            (BookingType.flight, flightScore),
            (BookingType.hotel, hotelScore),
            (BookingType.carRental, carScore),
            (BookingType.restaurant, restaurantScore)
        ]
        
        if let maxScore = scores.max(by: { $0.1 < $1.1 }), maxScore.1 > 0 {
            return maxScore.0
        }
        
        return .unknown
    }
    
    // MARK: - Flight Parsing
    private func parseFlightBooking(_ content: String) -> ParsedBooking? {
        var details: [String: Any] = [:]
        
        // Extract confirmation number
        let confirmationNumber = extractPattern(
            from: content,
            patterns: [
                "(?:confirmation|booking reference|confirmation code):?\\s*([A-Z0-9]{6})",
                "(?:confirmation number):?\\s*([A-Z0-9]{6})"
            ]
        )
        
        // Extract flight number
        if let flightNumber = extractPattern(
            from: content,
            patterns: [
                "(?:flight|flight number):?\\s*([A-Z]{2}\\s*\\d{1,4})",
                "([A-Z]{2}\\d{1,4})"
            ]
        ) {
            details["flightNumber"] = flightNumber
        }
        
        // Extract airports
        if let departure = extractPattern(
            from: content,
            patterns: ["(?:from|departure|depart):?\\s*([A-Z]{3})"]
        ) {
            details["departureAirport"] = departure
        }
        
        if let arrival = extractPattern(
            from: content,
            patterns: ["(?:to|arrival|arrive):?\\s*([A-Z]{3})"]
        ) {
            details["arrivalAirport"] = arrival
        }
        
        // Extract dates
        let dates = extractDates(from: content)
        let startDate = dates.first
        let endDate = dates.count > 1 ? dates[1] : nil
        
        // Extract airline
        let airline = extractAirline(from: content)
        if let airline = airline {
            details["airline"] = airline
        }
        
        // Create title
        let title = createFlightTitle(details: details)
        
        return ParsedBooking(
            type: .flight,
            title: title,
            confirmationNumber: confirmationNumber,
            startDate: startDate,
            endDate: endDate,
            location: nil,
            details: details
        )
    }
    
    // MARK: - Hotel Parsing
    private func parseHotelBooking(_ content: String) -> ParsedBooking? {
        var details: [String: Any] = [:]
        
        // Extract confirmation number
        let confirmationNumber = extractPattern(
            from: content,
            patterns: [
                "(?:confirmation|booking|reservation):?\\s*(?:number|code)?:?\\s*([A-Z0-9]{6,12})",
                "(?:confirmation number):?\\s*([A-Z0-9]{6,12})"
            ]
        )
        
        // Extract hotel name
        if let hotelName = extractHotelName(from: content) {
            details["hotelName"] = hotelName
        }
        
        // Extract check-in and check-out dates
        let dates = extractDates(from: content)
        var checkInDate: Date?
        var checkOutDate: Date?
        
        // Look for specific check-in/check-out mentions
        if content.lowercased().contains("check-in") && dates.count > 0 {
            checkInDate = dates[0]
        }
        if content.lowercased().contains("check-out") && dates.count > 1 {
            checkOutDate = dates[1]
        } else if dates.count == 2 {
            checkInDate = dates[0]
            checkOutDate = dates[1]
        }
        
        // Extract location
        let location = extractLocation(from: content)
        
        // Create title
        let title = details["hotelName"] as? String ?? "Hotel Reservation"
        
        return ParsedBooking(
            type: .hotel,
            title: title,
            confirmationNumber: confirmationNumber,
            startDate: checkInDate,
            endDate: checkOutDate,
            location: location,
            details: details
        )
    }
    
    // MARK: - Car Rental Parsing
    private func parseCarRentalBooking(_ content: String) -> ParsedBooking? {
        var details: [String: Any] = [:]
        
        // Extract confirmation number
        let confirmationNumber = extractPattern(
            from: content,
            patterns: [
                "(?:confirmation|reservation):?\\s*(?:number)?:?\\s*([A-Z0-9]{6,12})"
            ]
        )
        
        // Extract rental company
        let companies = ["Hertz", "Enterprise", "Avis", "Budget", "National", "Alamo", "Thrifty", "Dollar", "Sixt", "Europcar"]
        for company in companies {
            if content.contains(company) {
                details["company"] = company
                break
            }
        }
        
        // Extract dates
        let dates = extractDates(from: content)
        let pickupDate = dates.first
        let dropoffDate = dates.count > 1 ? dates[1] : nil
        
        // Extract locations
        let location = extractLocation(from: content)
        
        // Create title
        let title = (details["company"] as? String ?? "Car") + " Rental"
        
        return ParsedBooking(
            type: .carRental,
            title: title,
            confirmationNumber: confirmationNumber,
            startDate: pickupDate,
            endDate: dropoffDate,
            location: location,
            details: details
        )
    }
    
    // MARK: - Restaurant Parsing
    private func parseRestaurantBooking(_ content: String) -> ParsedBooking? {
        var details: [String: Any] = [:]
        
        // Extract confirmation number
        let confirmationNumber = extractPattern(
            from: content,
            patterns: [
                "(?:confirmation|reservation):?\\s*(?:number)?:?\\s*([A-Z0-9]{4,12})"
            ]
        )
        
        // Extract party size
        if let partySize = extractPattern(
            from: content,
            patterns: [
                "(?:party of|guests?|people):?\\s*(\\d+)",
                "(\\d+)\\s*(?:guests?|people)"
            ]
        ) {
            details["partySize"] = Int(partySize)
        }
        
        // Extract date and time
        let dates = extractDates(from: content)
        let reservationDate = dates.first
        
        // Extract restaurant name (simplified - in production use more sophisticated NER)
        let restaurantName = extractRestaurantName(from: content)
        
        // Extract location
        let location = extractLocation(from: content)
        
        // Create title
        let title = restaurantName ?? "Restaurant Reservation"
        
        return ParsedBooking(
            type: .restaurant,
            title: title,
            confirmationNumber: confirmationNumber,
            startDate: reservationDate,
            endDate: nil,
            location: location,
            details: details
        )
    }
    
    // MARK: - Helper Methods
    private func extractPattern(from text: String, patterns: [String]) -> String? {
        for pattern in patterns {
            if let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) {
                let range = NSRange(text.startIndex..., in: text)
                if let match = regex.firstMatch(in: text, options: [], range: range) {
                    if match.numberOfRanges > 1 {
                        let matchRange = match.range(at: 1)
                        if let swiftRange = Range(matchRange, in: text) {
                            return String(text[swiftRange])
                        }
                    }
                }
            }
        }
        return nil
    }
    
    private func extractDates(from text: String) -> [Date] {
        var dates: [Date] = []
        
        // Use NSDataDetector to find dates
        if let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.date.rawValue) {
            let matches = detector.matches(in: text, options: [], range: NSRange(text.startIndex..., in: text))
            for match in matches {
                if let date = match.date {
                    dates.append(date)
                }
            }
        }
        
        // Also try common date patterns as fallback
        let datePatterns = [
            "\\b(\\d{1,2})[/-](\\d{1,2})[/-](\\d{2,4})\\b",
            "\\b(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)[a-z]*\\s+(\\d{1,2}),?\\s+(\\d{4})\\b",
            "\\b(\\d{1,2})\\s+(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)[a-z]*\\s+(\\d{4})\\b"
        ]
        
        for pattern in datePatterns {
            if let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) {
                let matches = regex.matches(in: text, options: [], range: NSRange(text.startIndex..., in: text))
                for match in matches {
                    if let range = Range(match.range, in: text) {
                        let dateString = String(text[range])
                        if let date = parseDate(dateString) {
                            // Only add if we don't already have this date
                            if !dates.contains(where: { Calendar.current.isDate($0, inSameDayAs: date) }) {
                                dates.append(date)
                            }
                        }
                    }
                }
            }
        }
        
        return dates.sorted()
    }
    
    private func parseDate(_ dateString: String) -> Date? {
        let formatters = [
            DateFormatter.dateFormat("MM/dd/yyyy"),
            DateFormatter.dateFormat("MM-dd-yyyy"),
            DateFormatter.dateFormat("MMM d, yyyy"),
            DateFormatter.dateFormat("d MMM yyyy"),
            DateFormatter.dateFormat("MMMM d, yyyy")
        ]
        
        for formatter in formatters {
            if let date = formatter.date(from: dateString) {
                return date
            }
        }
        
        return nil
    }
    
    private func extractLocation(from text: String) -> String? {
        // Simple location extraction - in production use geocoding API
        let locationPatterns = [
            "(?:in|at|location:)\\s*([A-Z][a-z]+(?:\\s+[A-Z][a-z]+)*)",
            "([A-Z][a-z]+,\\s*[A-Z][a-z]+)"
        ]
        
        return extractPattern(from: text, patterns: locationPatterns)
    }
    
    private func extractAirline(from text: String) -> String? {
        let airlines = [
            "American Airlines", "United", "Delta", "Southwest",
            "JetBlue", "Alaska", "Spirit", "Frontier",
            "British Airways", "Lufthansa", "Emirates",
            "Air France", "KLM", "Singapore Airlines",
            "Cathay Pacific", "Japan Airlines", "ANA"
        ]
        
        for airline in airlines {
            if text.contains(airline) {
                return airline
            }
        }
        
        return nil
    }
    
    private func extractHotelName(from text: String) -> String? {
        let hotelChains = [
            "Marriott", "Hilton", "Hyatt", "InterContinental",
            "Holiday Inn", "Hampton", "Sheraton", "Westin",
            "Four Seasons", "Ritz-Carlton", "Waldorf Astoria"
        ]
        
        for chain in hotelChains {
            if text.contains(chain) {
                // Try to get the full hotel name
                if let fullName = extractPattern(
                    from: text,
                    patterns: ["(\(chain)[^,\\n]*)"]
                ) {
                    return fullName
                }
                return chain
            }
        }
        
        return nil
    }
    
    private func extractRestaurantName(from text: String) -> String? {
        // Simple extraction - look for quoted names or capitalized sequences
        if let quoted = extractPattern(
            from: text,
            patterns: ["\"([^\"]+)\"", "'([^']+)'"]
        ) {
            return quoted
        }
        
        // Look for restaurant after "at" or "restaurant"
        return extractPattern(
            from: text,
            patterns: ["(?:at|restaurant:?)\\s*([A-Z][^,\n]{2,30})"]
        )
    }
    
    private func createFlightTitle(details: [String: Any]) -> String {
        if let departure = details["departureAirport"] as? String,
           let arrival = details["arrivalAirport"] as? String {
            return "Flight: \(departure) → \(arrival)"
        } else if let flightNumber = details["flightNumber"] as? String {
            return "Flight \(flightNumber)"
        } else if let airline = details["airline"] as? String {
            return "\(airline) Flight"
        }
        return "Flight Booking"
    }
    
    // MARK: - Convert to Activity
    func convertToActivity(_ booking: ParsedBooking) -> Activity {
        let activityType: ActivityType
        switch booking.type {
        case .flight:
            activityType = .flight
        case .hotel:
            activityType = .hotel
        case .carRental:
            activityType = .car
        case .restaurant:
            activityType = .restaurant
        case .unknown:
            activityType = .custom
        }
        
        let activity = Activity(
            type: activityType,
            title: booking.title,
            location: booking.location ?? "",
            startTime: booking.startDate ?? Date(),
            endTime: booking.endDate,
            confirmationNumber: booking.confirmationNumber ?? ""
        )
        
        // Set type-specific properties
        switch booking.type {
        case .flight:
            activity.flightNumber = booking.details["flightNumber"] as? String
            activity.airline = booking.details["airline"] as? String
            activity.departureAirport = booking.details["departureAirport"] as? String
            activity.arrivalAirport = booking.details["arrivalAirport"] as? String
        case .hotel:
            activity.hotelName = booking.details["hotelName"] as? String
            activity.checkInTime = booking.startDate
            activity.checkOutTime = booking.endDate
        case .restaurant:
            activity.reservationTime = booking.startDate
            activity.numberOfGuests = booking.details["partySize"] as? Int
        default:
            break
        }
        
        return activity
    }
}

// MARK: - Error Types
enum EmailParsingError: LocalizedError {
    case unknownBookingType
    case parsingFailed
    case noBookingsFound
    
    var errorDescription: String? {
        switch self {
        case .unknownBookingType:
            return "Could not determine the type of booking in this email"
        case .parsingFailed:
            return "Failed to parse booking details from the email"
        case .noBookingsFound:
            return "No bookings were found in this email"
        }
    }
}

// MARK: - Date Formatter Extension
extension DateFormatter {
    static func dateFormat(_ format: String) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.dateFormat = format
        formatter.locale = Locale(identifier: "en_US_POSIX")
        return formatter
    }
}
