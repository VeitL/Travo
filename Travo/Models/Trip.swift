//
//  Trip.swift
//  Travo
//
//  Created on 2025
//

import Foundation
import SwiftUI
import CoreLocation
import Combine

// MARK: - Trip Model
public class Trip: ObservableObject, Identifiable, Codable {
    @Published public var id: UUID
    @Published var name: String
    @Published var destination: String
    @Published var startDate: Date
    @Published var endDate: Date
    @Published var coverImageData: Data?
    @Published var notes: String
    @Published var isShared: Bool
    @Published var collaboratorEmails: [String]
    @Published var activities: [Activity]
    @Published var documents: [Document]
    @Published var expenses: [Expense]
    @Published var createdAt: Date
    @Published var updatedAt: Date
    @Published var timezone: TimeZone
    @Published var currency: String
    
    // Computed properties
    var duration: Int {
        Calendar.current.dateComponents([.day], from: startDate, to: endDate).day ?? 0
    }
    
    var totalExpenses: Double {
        expenses.reduce(0) { $0 + $1.amount }
    }
    
    var upcomingActivities: [Activity] {
        activities.filter { $0.startTime > Date() }.sorted { $0.startTime < $1.startTime }
    }
    
    var daysUntilTrip: Int? {
        let days = Calendar.current.dateComponents([.day], from: Date(), to: startDate).day
        return days != nil && days! >= 0 ? days : nil
    }
    
    var isActive: Bool {
        let now = Date()
        return now >= startDate && now <= endDate
    }
    
    var isPast: Bool {
        return endDate < Date()
    }
    
    // MARK: - Initialization
    init(id: UUID = UUID(),
         name: String,
         destination: String,
         startDate: Date,
         endDate: Date,
         coverImageData: Data? = nil,
         notes: String = "",
         isShared: Bool = false,
         collaboratorEmails: [String] = [],
         activities: [Activity] = [],
         documents: [Document] = [],
         expenses: [Expense] = [],
         timezone: TimeZone = TimeZone.current,
         currency: String = "USD") {
        self.id = id
        self.name = name
        self.destination = destination
        self.startDate = startDate
        self.endDate = endDate
        self.coverImageData = coverImageData
        self.notes = notes
        self.isShared = isShared
        self.collaboratorEmails = collaboratorEmails
        self.activities = activities
        self.documents = documents
        self.expenses = expenses
        self.createdAt = Date()
        self.updatedAt = Date()
        self.timezone = timezone
        self.currency = currency
    }
    
    // MARK: - Codable
    enum CodingKeys: String, CodingKey {
        case id, name, destination, startDate, endDate
        case coverImageData, notes, isShared, collaboratorEmails
        case activities, documents, expenses
        case createdAt, updatedAt, timezone, currency
    }
    
    required public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        destination = try container.decode(String.self, forKey: .destination)
        startDate = try container.decode(Date.self, forKey: .startDate)
        endDate = try container.decode(Date.self, forKey: .endDate)
        coverImageData = try container.decodeIfPresent(Data.self, forKey: .coverImageData)
        notes = try container.decode(String.self, forKey: .notes)
        isShared = try container.decode(Bool.self, forKey: .isShared)
        collaboratorEmails = try container.decode([String].self, forKey: .collaboratorEmails)
        activities = try container.decode([Activity].self, forKey: .activities)
        documents = try container.decode([Document].self, forKey: .documents)
        expenses = try container.decode([Expense].self, forKey: .expenses)
        createdAt = try container.decode(Date.self, forKey: .createdAt)
        updatedAt = try container.decode(Date.self, forKey: .updatedAt)
        
        let timezoneIdentifier = try container.decode(String.self, forKey: .timezone)
        timezone = TimeZone(identifier: timezoneIdentifier) ?? TimeZone.current
        currency = try container.decode(String.self, forKey: .currency)
    }
    
    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        try container.encode(destination, forKey: .destination)
        try container.encode(startDate, forKey: .startDate)
        try container.encode(endDate, forKey: .endDate)
        try container.encodeIfPresent(coverImageData, forKey: .coverImageData)
        try container.encode(notes, forKey: .notes)
        try container.encode(isShared, forKey: .isShared)
        try container.encode(collaboratorEmails, forKey: .collaboratorEmails)
        try container.encode(activities, forKey: .activities)
        try container.encode(documents, forKey: .documents)
        try container.encode(expenses, forKey: .expenses)
        try container.encode(createdAt, forKey: .createdAt)
        try container.encode(updatedAt, forKey: .updatedAt)
        try container.encode(timezone.identifier, forKey: .timezone)
        try container.encode(currency, forKey: .currency)
    }
    
    // MARK: - Methods
    func addActivity(_ activity: Activity) {
        activities.append(activity)
        updateTimestamp()
    }
    
    func removeActivity(at offsets: IndexSet) {
        activities.remove(atOffsets: offsets)
        updateTimestamp()
    }
    
    func addDocument(_ document: Document) {
        documents.append(document)
        updateTimestamp()
    }
    
    func addExpense(_ expense: Expense) {
        expenses.append(expense)
        updateTimestamp()
    }
    
    func activitiesForDate(_ date: Date) -> [Activity] {
        activities.filter { activity in
            Calendar.current.isDate(activity.startTime, inSameDayAs: date)
        }.sorted { $0.startTime < $1.startTime }
    }
    
    private func updateTimestamp() {
        updatedAt = Date()
    }
}

// MARK: - Sample Data
extension Trip {
    static var sampleTrip: Trip {
        Trip(
            name: "Tokyo Adventure",
            destination: "Tokyo, Japan",
            startDate: Date().addingTimeInterval(86400 * 30),
            endDate: Date().addingTimeInterval(86400 * 37),
            notes: "Can't wait to explore Tokyo!",
            currency: "JPY"
        )
    }
}
