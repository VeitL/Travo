//
//  String+Extensions.swift
//  Travo
//
//  Created on 2025
//

import Foundation
import UIKit

extension String {
    // MARK: - Validation
    var isValidEmail: Bool {
        let emailRegEx = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        let emailPredicate = NSPredicate(format: "SELF MATCHES %@", emailRegEx)
        return emailPredicate.evaluate(with: self)
    }
    
    var isValidURL: Bool {
        if let url = URL(string: self) {
            return UIApplication.shared.canOpenURL(url)
        }
        return false
    }
    
    var isValidPhoneNumber: Bool {
        let phoneRegex = "^[+]?[(]?[0-9]{1,3}[)]?[-\\s\\.]?[(]?[0-9]{1,3}[)]?[-\\s\\.]?[0-9]{3,5}[-\\s\\.]?[0-9]{4,6}$"
        let phonePredicate = NSPredicate(format: "SELF MATCHES %@", phoneRegex)
        return phonePredicate.evaluate(with: self)
    }
    
    var isNotEmpty: Bool {
        !self.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    // MARK: - Formatting
    var trimmed: String {
        self.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    var capitalized: String {
        self.prefix(1).uppercased() + self.dropFirst().lowercased()
    }
    
    var titleCased: String {
        self.split(separator: " ")
            .map { $0.capitalized }
            .joined(separator: " ")
    }
    
    func truncated(to length: Int, trailing: String = "...") -> String {
        if self.count > length {
            return String(self.prefix(length)) + trailing
        }
        return self
    }
    
    // MARK: - URL Encoding
    var urlEncoded: String? {
        self.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed)
    }
    
    var urlDecoded: String? {
        self.removingPercentEncoding
    }
    
    // MARK: - HTML
    var htmlToAttributedString: NSAttributedString? {
        guard let data = self.data(using: .utf8) else { return nil }
        do {
            return try NSAttributedString(
                data: data,
                options: [
                    .documentType: NSAttributedString.DocumentType.html,
                    .characterEncoding: String.Encoding.utf8.rawValue
                ],
                documentAttributes: nil
            )
        } catch {
            return nil
        }
    }
    
    var htmlToString: String {
        return htmlToAttributedString?.string ?? self
    }
    
    // MARK: - Parsing
    func matches(for regex: String) -> [String] {
        do {
            let regex = try NSRegularExpression(pattern: regex)
            let results = regex.matches(
                in: self,
                range: NSRange(self.startIndex..., in: self)
            )
            return results.compactMap {
                Range($0.range, in: self).map { String(self[$0]) }
            }
        } catch {
            return []
        }
    }
    
    func extractNumbers() -> [Int] {
        self.split(whereSeparator: { !$0.isNumber })
            .compactMap { Int($0) }
    }
    
    func extractURLs() -> [URL] {
        let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue)
        let matches = detector?.matches(
            in: self,
            options: [],
            range: NSRange(location: 0, length: self.utf16.count)
        ) ?? []
        
        return matches.compactMap { match in
            guard let range = Range(match.range, in: self) else { return nil }
            return URL(string: String(self[range]))
        }
    }
    
    // MARK: - Conversion
    var toDate: Date? {
        let formatters = [
            "yyyy-MM-dd",
            "yyyy-MM-dd HH:mm:ss",
            "MM/dd/yyyy",
            "MM-dd-yyyy",
            "MMM d, yyyy",
            "MMMM d, yyyy"
        ]
        
        for format in formatters {
            let formatter = DateFormatter()
            formatter.dateFormat = format
            if let date = formatter.date(from: self) {
                return date
            }
        }
        
        return nil
    }
    
    var toInt: Int? {
        Int(self)
    }
    
    var toDouble: Double? {
        Double(self)
    }
    
    var toURL: URL? {
        URL(string: self)
    }
    
    // MARK: - Localization
    var localized: String {
        NSLocalizedString(self, comment: "")
    }
    
    func localized(with arguments: CVarArg...) -> String {
        String(format: self.localized, arguments: arguments)
    }
    
    // MARK: - Airport Codes
    var isAirportCode: Bool {
        let pattern = "^[A-Z]{3}$"
        let predicate = NSPredicate(format: "SELF MATCHES %@", pattern)
        return predicate.evaluate(with: self)
    }
    
    // MARK: - Flight Number
    var isFlightNumber: Bool {
        let pattern = "^[A-Z]{2}\\s*\\d{1,4}$"
        let predicate = NSPredicate(format: "SELF MATCHES %@", pattern)
        return predicate.evaluate(with: self)
    }
    
    // MARK: - Currency
    func formatAsCurrency(code: String = "USD") -> String? {
        guard let amount = Double(self) else { return nil }
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = code
        return formatter.string(from: NSNumber(value: amount))
    }
    
    // MARK: - File Path
    var lastPathComponent: String {
        (self as NSString).lastPathComponent
    }
    
    var pathExtension: String {
        (self as NSString).pathExtension
    }
    
    var deletingLastPathComponent: String {
        (self as NSString).deletingLastPathComponent
    }
    
    var deletingPathExtension: String {
        (self as NSString).deletingPathExtension
    }
    
    // MARK: - Base64
    var base64Encoded: String? {
        self.data(using: .utf8)?.base64EncodedString()
    }
    
    var base64Decoded: String? {
        guard let data = Data(base64Encoded: self) else { return nil }
        return String(data: data, encoding: .utf8)
    }
    
    // MARK: - Subscripts
    subscript(safe index: Int) -> Character? {
        guard index >= 0, index < count else { return nil }
        return self[self.index(startIndex, offsetBy: index)]
    }
    
    subscript(safe range: Range<Int>) -> String? {
        guard range.lowerBound >= 0,
              range.upperBound <= count else { return nil }
        
        let start = self.index(startIndex, offsetBy: range.lowerBound)
        let end = self.index(startIndex, offsetBy: range.upperBound)
        return String(self[start..<end])
    }
}

// MARK: - Optional String Extensions
extension Optional where Wrapped == String {
    var isNilOrEmpty: Bool {
        self?.isEmpty ?? true
    }
    
    var isNotNilOrEmpty: Bool {
        !isNilOrEmpty
    }
}
