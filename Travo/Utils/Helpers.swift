//
//  Helpers.swift
//  Travo
//
//  Created on 2025
//

import Foundation
import SwiftUI
import UIKit

// MARK: - Device Utilities
struct DeviceUtilities {
    static var isIPad: Bool {
        UIDevice.current.userInterfaceIdiom == .pad
    }
    
    static var isIPhone: Bool {
        UIDevice.current.userInterfaceIdiom == .phone
    }
    
    static var hasNotch: Bool {
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
            return windowScene.windows.first?.safeAreaInsets.bottom ?? 0 > 0
        }
        return false
    }
    
    static var screenWidth: CGFloat {
        UIScreen.main.bounds.width
    }
    
    static var screenHeight: CGFloat {
        UIScreen.main.bounds.height
    }
    
    static var systemVersion: String {
        UIDevice.current.systemVersion
    }
    
    static var deviceModel: String {
        UIDevice.current.model
    }
}

// MARK: - File Utilities
struct FileUtilities {
    static var documentsDirectory: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
    }
    
    static var cachesDirectory: URL {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first!
    }
    
    static var temporaryDirectory: URL {
        FileManager.default.temporaryDirectory
    }
    
    static func save<T: Codable>(_ object: T, to fileName: String) throws {
        let url = documentsDirectory.appendingPathComponent(fileName)
        let encoder = JSONEncoder()
        encoder.outputFormatting = .prettyPrinted
        let data = try encoder.encode(object)
        try data.write(to: url)
    }
    
    static func load<T: Codable>(_ type: T.Type, from fileName: String) throws -> T {
        let url = documentsDirectory.appendingPathComponent(fileName)
        let data = try Data(contentsOf: url)
        let decoder = JSONDecoder()
        return try decoder.decode(type, from: data)
    }
    
    static func delete(fileName: String) throws {
        let url = documentsDirectory.appendingPathComponent(fileName)
        try FileManager.default.removeItem(at: url)
    }
    
    static func exists(fileName: String) -> Bool {
        let url = documentsDirectory.appendingPathComponent(fileName)
        return FileManager.default.fileExists(atPath: url.path)
    }
    
    static func fileSize(at url: URL) -> Int64? {
        do {
            let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
            return attributes[.size] as? Int64
        } catch {
            return nil
        }
    }
}

// MARK: - Network Utilities
struct NetworkUtilities {
    static func isConnected() -> Bool {
        // Simplified check - in production use Reachability
        return true
    }
    
    static func download(from url: URL) async throws -> Data {
        let (data, _) = try await URLSession.shared.data(from: url)
        return data
    }
    
    static func upload(data: Data, to url: URL) async throws {
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.httpBody = data
        _ = try await URLSession.shared.data(for: request)
    }
}

// MARK: - Currency Utilities
struct CurrencyUtilities {
    static func format(amount: Double, currency: String) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = currency
        return formatter.string(from: NSNumber(value: amount)) ?? "\(currency) \(amount)"
    }
    
    static func symbol(for currencyCode: String) -> String {
        return Constants.Currencies.list[currencyCode] ?? currencyCode
    }
    
    // Mock exchange rates - in production use real API
    static func convert(amount: Double, from: String, to: String) -> Double {
        let rates: [String: Double] = [
            "USD": 1.0,
            "EUR": 0.85,
            "GBP": 0.73,
            "JPY": 110.0,
            "CNY": 6.45
        ]
        
        guard let fromRate = rates[from], let toRate = rates[to] else {
            return amount
        }
        
        let usdAmount = amount / fromRate
        return usdAmount * toRate
    }
}

// MARK: - Image Utilities
struct ImageUtilities {
    static func resize(image: UIImage, to size: CGSize) -> UIImage? {
        UIGraphicsBeginImageContextWithOptions(size, false, 0.0)
        image.draw(in: CGRect(origin: .zero, size: size))
        let resizedImage = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        return resizedImage
    }
    
    static func compress(image: UIImage, maxSizeKB: Int = 1024) -> Data? {
        let maxSizeBytes = maxSizeKB * 1024
        var compression: CGFloat = 1.0
        var imageData = image.jpegData(compressionQuality: compression)
        
        while let data = imageData, data.count > maxSizeBytes && compression > 0 {
            compression -= 0.1
            imageData = image.jpegData(compressionQuality: compression)
        }
        
        return imageData
    }
    
    static func generateQRCode(from string: String) -> UIImage? {
        let data = string.data(using: .ascii)
        
        if let filter = CIFilter(name: "CIQRCodeGenerator") {
            filter.setValue(data, forKey: "inputMessage")
            let transform = CGAffineTransform(scaleX: 10, y: 10)
            
            if let output = filter.outputImage?.transformed(by: transform) {
                let context = CIContext()
                if let cgImage = context.createCGImage(output, from: output.extent) {
                    return UIImage(cgImage: cgImage)
                }
            }
        }
        
        return nil
    }
}

// MARK: - Validation Utilities
struct ValidationUtilities {
    static func isValidEmail(_ email: String) -> Bool {
        let emailRegEx = Constants.Regex.email
        let emailPredicate = NSPredicate(format: "SELF MATCHES %@", emailRegEx)
        return emailPredicate.evaluate(with: email)
    }
    
    static func isValidPhoneNumber(_ phone: String) -> Bool {
        let phoneRegEx = Constants.Regex.phoneNumber
        let phonePredicate = NSPredicate(format: "SELF MATCHES %@", phoneRegEx)
        return phonePredicate.evaluate(with: phone)
    }
    
    static func isValidFlightNumber(_ flight: String) -> Bool {
        let flightRegEx = Constants.Regex.flightNumber
        let flightPredicate = NSPredicate(format: "SELF MATCHES %@", flightRegEx)
        return flightPredicate.evaluate(with: flight)
    }
    
    static func isValidAirportCode(_ code: String) -> Bool {
        let codeRegEx = Constants.Regex.airportCode
        let codePredicate = NSPredicate(format: "SELF MATCHES %@", codeRegEx)
        return codePredicate.evaluate(with: code)
    }
    
    static func isValidConfirmationNumber(_ number: String) -> Bool {
        let confirmationRegEx = Constants.Regex.confirmationNumber
        let confirmationPredicate = NSPredicate(format: "SELF MATCHES %@", confirmationRegEx)
        return confirmationPredicate.evaluate(with: number)
    }
}

// MARK: - Haptic Utilities
struct HapticUtilities {
    static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .medium) {
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.prepare()
        generator.impactOccurred()
    }
    
    static func notification(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(type)
    }
    
    static func selection() {
        let generator = UISelectionFeedbackGenerator()
        generator.prepare()
        generator.selectionChanged()
    }
}

// MARK: - Share Utilities
struct ShareUtilities {
    static func share(items: [Any], from viewController: UIViewController? = nil) {
        let activityController = UIActivityViewController(
            activityItems: items,
            applicationActivities: nil
        )
        
        if let viewController = viewController {
            viewController.present(activityController, animated: true)
        } else if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
                  let rootViewController = windowScene.windows.first?.rootViewController {
            rootViewController.present(activityController, animated: true)
        }
    }
    
    static func shareTrip(_ trip: Trip) {
        let text = """
        Check out my trip to \(trip.destination)!
        
        📅 \(trip.startDate.mediumDate) - \(trip.endDate.mediumDate)
        📍 \(trip.activities.count) activities planned
        💰 Budget: \(trip.currency) \(Int(trip.totalExpenses))
        
        Created with Travo - Your Travel Companion
        """
        
        share(items: [text])
    }
    
    static func exportTrip(_ trip: Trip) -> URL? {
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = .prettyPrinted
            encoder.dateEncodingStrategy = .iso8601
            let data = try encoder.encode(trip)
            
            let fileName = "\(trip.name.replacingOccurrences(of: " ", with: "_"))_\(Date().iso8601).travo"
            let url = FileUtilities.temporaryDirectory.appendingPathComponent(fileName)
            try data.write(to: url)
            
            return url
        } catch {
            print("Failed to export trip: \(error)")
            return nil
        }
    }
}

// MARK: - Analytics Utilities
struct AnalyticsUtilities {
    static func logEvent(_ event: String, parameters: [String: Any]? = nil) {
        // Implement analytics tracking (Firebase, Mixpanel, etc.)
        #if DEBUG
        print("📊 Analytics Event: \(event)")
        if let parameters = parameters {
            print("   Parameters: \(parameters)")
        }
        #endif
    }
    
    static func logScreen(_ screen: String) {
        logEvent("screen_view", parameters: ["screen_name": screen])
    }
    
    static func logAction(_ action: String, category: String, label: String? = nil) {
        var params: [String: Any] = [
            "action": action,
            "category": category
        ]
        if let label = label {
            params["label"] = label
        }
        logEvent("user_action", parameters: params)
    }
}

// MARK: - Debug Utilities
struct DebugUtilities {
    static func print(_ items: Any..., separator: String = " ", terminator: String = "\n") {
        #if DEBUG
        Swift.print(items, separator: separator, terminator: terminator)
        #endif
    }
    
    static func measureTime<T>(operation: () throws -> T) rethrows -> T {
        let startTime = CFAbsoluteTimeGetCurrent()
        let result = try operation()
        let timeElapsed = CFAbsoluteTimeGetCurrent() - startTime
        print("⏱ Time elapsed: \(String(format: "%.3f", timeElapsed)) seconds")
        return result
    }
    
    static var memoryUsage: String {
        var info = mach_task_basic_info()
        var count = mach_msg_type_number_t(MemoryLayout<mach_task_basic_info>.size) / 4
        
        let result = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: 1) {
                task_info(mach_task_self_,
                         task_flavor_t(MACH_TASK_BASIC_INFO),
                         $0,
                         &count)
            }
        }
        
        if result == KERN_SUCCESS {
            let usedMemory = Double(info.resident_size) / 1024.0 / 1024.0
            return String(format: "%.1f MB", usedMemory)
        }
        return "Unknown"
    }
}
