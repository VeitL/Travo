//
//  Expense.swift
//  Travo
//
//  Created on 2025
//

import Foundation
import SwiftUI
import Combine

// MARK: - Expense Category
public enum ExpenseCategory: String, CaseIterable, Codable {
    case flight = "Flight"
    case accommodation = "Accommodation"
    case food = "Food & Dining"
    case transport = "Transportation"
    case activities = "Activities"
    case shopping = "Shopping"
    case entertainment = "Entertainment"
    case insurance = "Insurance"
    case visa = "Visa & Documents"
    case tips = "Tips"
    case other = "Other"
    
    var icon: String {
        switch self {
        case .flight: return "airplane"
        case .accommodation: return "bed.double.fill"
        case .food: return "fork.knife"
        case .transport: return "bus.fill"
        case .activities: return "figure.hiking"
        case .shopping: return "bag.fill"
        case .entertainment: return "theatermasks.fill"
        case .insurance: return "shield.fill"
        case .visa: return "doc.text.fill"
        case .tips: return "hand.raised.fill"
        case .other: return "ellipsis.circle.fill"
        }
    }
    
    var color: Color {
        switch self {
        case .flight: return .blue
        case .accommodation: return .purple
        case .food: return .orange
        case .transport: return .green
        case .activities: return .red
        case .shopping: return .pink
        case .entertainment: return .indigo
        case .insurance: return .teal
        case .visa: return .brown
        case .tips: return .yellow
        case .other: return .gray
        }
    }
}

// MARK: - Expense Model
public class Expense: ObservableObject, Identifiable, Codable {
    @Published public var id: UUID
    @Published var amount: Double
    @Published var currency: String
    @Published var category: ExpenseCategory
    @Published var description: String
    @Published var date: Date
    @Published var paidBy: String
    @Published var splitWith: [String]
    @Published var receipt: Document?
    @Published var notes: String
    @Published var createdAt: Date
    @Published var updatedAt: Date
    
    // Computed properties
    var splitAmount: Double {
        guard !splitWith.isEmpty else { return amount }
        return amount / Double(splitWith.count + 1) // +1 for the payer
    }
    
    var formattedAmount: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = currency
        return formatter.string(from: NSNumber(value: amount)) ?? "\(currency) \(amount)"
    }
    
    var splitDescription: String {
        if splitWith.isEmpty {
            return "Paid by \(paidBy)"
        } else {
            let count = splitWith.count + 1
            return "Split \(count) ways"
        }
    }
    
    // MARK: - Initialization
    init(id: UUID = UUID(),
         amount: Double,
         currency: String = "USD",
         category: ExpenseCategory,
         description: String,
         date: Date = Date(),
         paidBy: String = "Me",
         splitWith: [String] = [],
         receipt: Document? = nil,
         notes: String = "") {
        self.id = id
        self.amount = amount
        self.currency = currency
        self.category = category
        self.description = description
        self.date = date
        self.paidBy = paidBy
        self.splitWith = splitWith
        self.receipt = receipt
        self.notes = notes
        self.createdAt = Date()
        self.updatedAt = Date()
    }
    
    // MARK: - Codable
    enum CodingKeys: String, CodingKey {
        case id, amount, currency, category, description
        case date, paidBy, splitWith, receipt, notes
        case createdAt, updatedAt
    }
    
    required public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        amount = try container.decode(Double.self, forKey: .amount)
        currency = try container.decode(String.self, forKey: .currency)
        category = try container.decode(ExpenseCategory.self, forKey: .category)
        description = try container.decode(String.self, forKey: .description)
        date = try container.decode(Date.self, forKey: .date)
        paidBy = try container.decode(String.self, forKey: .paidBy)
        splitWith = try container.decode([String].self, forKey: .splitWith)
        receipt = try container.decodeIfPresent(Document.self, forKey: .receipt)
        notes = try container.decode(String.self, forKey: .notes)
        createdAt = try container.decode(Date.self, forKey: .createdAt)
        updatedAt = try container.decode(Date.self, forKey: .updatedAt)
    }
    
    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(amount, forKey: .amount)
        try container.encode(currency, forKey: .currency)
        try container.encode(category, forKey: .category)
        try container.encode(description, forKey: .description)
        try container.encode(date, forKey: .date)
        try container.encode(paidBy, forKey: .paidBy)
        try container.encode(splitWith, forKey: .splitWith)
        try container.encodeIfPresent(receipt, forKey: .receipt)
        try container.encode(notes, forKey: .notes)
        try container.encode(createdAt, forKey: .createdAt)
        try container.encode(updatedAt, forKey: .updatedAt)
    }
    
    // MARK: - Methods
    func addSplitPerson(_ person: String) {
        if !splitWith.contains(person) {
            splitWith.append(person)
            updatedAt = Date()
        }
    }
    
    func removeSplitPerson(_ person: String) {
        splitWith.removeAll { $0 == person }
        updatedAt = Date()
    }
    
    func attachReceipt(_ document: Document) {
        self.receipt = document
        updatedAt = Date()
    }
}

// MARK: - Expense Summary
public struct ExpenseSummary {
    let totalAmount: Double
    let currency: String
    let categoryBreakdown: [ExpenseCategory: Double]
    let dailyAverage: Double
    
    init(expenses: [Expense], tripDuration: Int, currency: String = "USD") {
        // Convert all expenses to base currency (simplified - in production use proper exchange rates)
        self.totalAmount = expenses.reduce(0) { $0 + $1.amount }
        self.currency = currency
        
        // Calculate category breakdown
        var breakdown: [ExpenseCategory: Double] = [:]
        for expense in expenses {
            breakdown[expense.category, default: 0] += expense.amount
        }
        self.categoryBreakdown = breakdown
        
        // Calculate daily average
        self.dailyAverage = tripDuration > 0 ? totalAmount / Double(tripDuration) : 0
    }
    
    var formattedTotal: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = currency
        return formatter.string(from: NSNumber(value: totalAmount)) ?? "\(currency) \(totalAmount)"
    }
    
    var formattedDailyAverage: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = currency
        return formatter.string(from: NSNumber(value: dailyAverage)) ?? "\(currency) \(dailyAverage)"
    }
}

// MARK: - Sample Data
extension Expense {
    static var sampleFlightExpense: Expense {
        Expense(
            amount: 850.00,
            currency: "USD",
            category: .flight,
            description: "Round-trip flight LAX-NRT"
        )
    }
    
    static var sampleDinnerExpense: Expense {
        Expense(
            amount: 120.00,
            currency: "JPY",
            category: .food,
            description: "Dinner at Sushi Dai",
            paidBy: "Me",
            splitWith: ["John", "Sarah"]
        )
    }
}
