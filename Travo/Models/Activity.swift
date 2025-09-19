//
//  Activity.swift
//  Travo
//
//  Created on 2025
//

import Foundation
import CoreLocation
import SwiftUI
import Combine

// MARK: - Activity Type
public enum ActivityType: String, CaseIterable, Codable {
    case flight = "Flight"
    case hotel = "Hotel"
    case restaurant = "Restaurant"
    case tour = "Tour"
    case transport = "Transport"
    case museum = "Museum"
    case entertainment = "Entertainment"
    case shopping = "Shopping"
    case car = "Car Rental"
    case train = "Train"
    case bus = "Bus"
    case ferry = "Ferry"
    case walk = "Walking"
    case note = "Note"
    case custom = "Custom"
    
    var icon: String {
        switch self {
        case .flight: return "airplane"
        case .hotel: return "bed.double.fill"
        case .restaurant: return "fork.knife"
        case .tour: return "binoculars.fill"
        case .transport: return "bus.fill"
        case .museum: return "building.columns.fill"
        case .entertainment: return "theatermasks.fill"
        case .shopping: return "bag.fill"
        case .car: return "car.fill"
        case .train: return "tram.fill"
        case .bus: return "bus.fill"
        case .ferry: return "ferry.fill"
        case .walk: return "figure.walk"
        case .note: return "note.text"
        case .custom: return "star.fill"
        }
    }
    
    var color: Color {
        switch self {
        case .flight: return .blue
        case .hotel: return .purple
        case .restaurant: return .orange
        case .tour: return .green
        case .transport: return .indigo
        case .museum: return .brown
        case .entertainment: return .pink
        case .shopping: return .teal
        case .car: return .red
        case .train: return .gray
        case .bus: return .yellow
        case .ferry: return .cyan
        case .walk: return .mint
        case .note: return .secondary
        case .custom: return .primary
        }
    }
}

// MARK: - Activity Model
public class Activity: ObservableObject, Identifiable, Codable {
    @Published public var id: UUID
    @Published var type: ActivityType
    @Published var title: String
    @Published var location: String
    @Published var startTime: Date
    @Published var endTime: Date?
    @Published var notes: String
    @Published var address: String
    @Published var phoneNumber: String
    @Published var website: String
    @Published var confirmationNumber: String
    @Published var price: Double?
    @Published var currency: String
    @Published var coordinate: CLLocationCoordinate2D?
    @Published var attachments: [Document]
    @Published var createdAt: Date
    @Published var updatedAt: Date
    
    // Flight-specific properties
    @Published var flightNumber: String?
    @Published var airline: String?
    @Published var departureAirport: String?
    @Published var arrivalAirport: String?
    @Published var gate: String?
    @Published var seat: String?
    @Published var bookingReference: String?
    
    // Hotel-specific properties
    @Published var checkInTime: Date?
    @Published var checkOutTime: Date?
    @Published var roomNumber: String?
    @Published var hotelName: String?
    
    // Restaurant-specific properties
    @Published var reservationTime: Date?
    @Published var numberOfGuests: Int?
    @Published var cuisine: String?
    
    // Computed properties
    var duration: TimeInterval? {
        guard let endTime = endTime else { return nil }
        return endTime.timeIntervalSince(startTime)
    }
    
    var durationString: String {
        guard let duration = duration else { return "" }
        let hours = Int(duration) / 3600
        let minutes = (Int(duration) % 3600) / 60
        
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        } else {
            return "\(minutes)m"
        }
    }
    
    var isUpcoming: Bool {
        startTime > Date()
    }
    
    var isActive: Bool {
        let now = Date()
        if let endTime = endTime {
            return now >= startTime && now <= endTime
        }
        return Calendar.current.isDate(startTime, inSameDayAs: now)
    }
    
    // MARK: - Initialization
    init(id: UUID = UUID(),
         type: ActivityType,
         title: String,
         location: String = "",
         startTime: Date,
         endTime: Date? = nil,
         notes: String = "",
         address: String = "",
         phoneNumber: String = "",
         website: String = "",
         confirmationNumber: String = "",
         price: Double? = nil,
         currency: String = "USD",
         coordinate: CLLocationCoordinate2D? = nil,
         attachments: [Document] = []) {
        self.id = id
        self.type = type
        self.title = title
        self.location = location
        self.startTime = startTime
        self.endTime = endTime
        self.notes = notes
        self.address = address
        self.phoneNumber = phoneNumber
        self.website = website
        self.confirmationNumber = confirmationNumber
        self.price = price
        self.currency = currency
        self.coordinate = coordinate
        self.attachments = attachments
        self.createdAt = Date()
        self.updatedAt = Date()
    }
    
    // MARK: - Codable
    enum CodingKeys: String, CodingKey {
        case id, type, title, location, startTime, endTime
        case notes, address, phoneNumber, website
        case confirmationNumber, price, currency
        case latitude, longitude
        case attachments, createdAt, updatedAt
        case flightNumber, airline, departureAirport, arrivalAirport
        case gate, seat, bookingReference
        case checkInTime, checkOutTime, roomNumber, hotelName
        case reservationTime, numberOfGuests, cuisine
    }
    
    required public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        type = try container.decode(ActivityType.self, forKey: .type)
        title = try container.decode(String.self, forKey: .title)
        location = try container.decode(String.self, forKey: .location)
        startTime = try container.decode(Date.self, forKey: .startTime)
        endTime = try container.decodeIfPresent(Date.self, forKey: .endTime)
        notes = try container.decode(String.self, forKey: .notes)
        address = try container.decode(String.self, forKey: .address)
        phoneNumber = try container.decode(String.self, forKey: .phoneNumber)
        website = try container.decode(String.self, forKey: .website)
        confirmationNumber = try container.decode(String.self, forKey: .confirmationNumber)
        price = try container.decodeIfPresent(Double.self, forKey: .price)
        currency = try container.decode(String.self, forKey: .currency)
        
        if let latitude = try container.decodeIfPresent(Double.self, forKey: .latitude),
           let longitude = try container.decodeIfPresent(Double.self, forKey: .longitude) {
            coordinate = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
        }
        
        attachments = try container.decode([Document].self, forKey: .attachments)
        createdAt = try container.decode(Date.self, forKey: .createdAt)
        updatedAt = try container.decode(Date.self, forKey: .updatedAt)
        
        // Flight-specific
        flightNumber = try container.decodeIfPresent(String.self, forKey: .flightNumber)
        airline = try container.decodeIfPresent(String.self, forKey: .airline)
        departureAirport = try container.decodeIfPresent(String.self, forKey: .departureAirport)
        arrivalAirport = try container.decodeIfPresent(String.self, forKey: .arrivalAirport)
        gate = try container.decodeIfPresent(String.self, forKey: .gate)
        seat = try container.decodeIfPresent(String.self, forKey: .seat)
        bookingReference = try container.decodeIfPresent(String.self, forKey: .bookingReference)
        
        // Hotel-specific
        checkInTime = try container.decodeIfPresent(Date.self, forKey: .checkInTime)
        checkOutTime = try container.decodeIfPresent(Date.self, forKey: .checkOutTime)
        roomNumber = try container.decodeIfPresent(String.self, forKey: .roomNumber)
        hotelName = try container.decodeIfPresent(String.self, forKey: .hotelName)
        
        // Restaurant-specific
        reservationTime = try container.decodeIfPresent(Date.self, forKey: .reservationTime)
        numberOfGuests = try container.decodeIfPresent(Int.self, forKey: .numberOfGuests)
        cuisine = try container.decodeIfPresent(String.self, forKey: .cuisine)
    }
    
    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(type, forKey: .type)
        try container.encode(title, forKey: .title)
        try container.encode(location, forKey: .location)
        try container.encode(startTime, forKey: .startTime)
        try container.encodeIfPresent(endTime, forKey: .endTime)
        try container.encode(notes, forKey: .notes)
        try container.encode(address, forKey: .address)
        try container.encode(phoneNumber, forKey: .phoneNumber)
        try container.encode(website, forKey: .website)
        try container.encode(confirmationNumber, forKey: .confirmationNumber)
        try container.encodeIfPresent(price, forKey: .price)
        try container.encode(currency, forKey: .currency)
        
        if let coordinate = coordinate {
            try container.encode(coordinate.latitude, forKey: .latitude)
            try container.encode(coordinate.longitude, forKey: .longitude)
        }
        
        try container.encode(attachments, forKey: .attachments)
        try container.encode(createdAt, forKey: .createdAt)
        try container.encode(updatedAt, forKey: .updatedAt)
        
        // Flight-specific
        try container.encodeIfPresent(flightNumber, forKey: .flightNumber)
        try container.encodeIfPresent(airline, forKey: .airline)
        try container.encodeIfPresent(departureAirport, forKey: .departureAirport)
        try container.encodeIfPresent(arrivalAirport, forKey: .arrivalAirport)
        try container.encodeIfPresent(gate, forKey: .gate)
        try container.encodeIfPresent(seat, forKey: .seat)
        try container.encodeIfPresent(bookingReference, forKey: .bookingReference)
        
        // Hotel-specific
        try container.encodeIfPresent(checkInTime, forKey: .checkInTime)
        try container.encodeIfPresent(checkOutTime, forKey: .checkOutTime)
        try container.encodeIfPresent(roomNumber, forKey: .roomNumber)
        try container.encodeIfPresent(hotelName, forKey: .hotelName)
        
        // Restaurant-specific
        try container.encodeIfPresent(reservationTime, forKey: .reservationTime)
        try container.encodeIfPresent(numberOfGuests, forKey: .numberOfGuests)
        try container.encodeIfPresent(cuisine, forKey: .cuisine)
    }
    
    // MARK: - Methods
    func updateLocation(_ coordinate: CLLocationCoordinate2D) {
        self.coordinate = coordinate
        self.updatedAt = Date()
    }
}

// MARK: - Sample Data
extension Activity {
    static var sampleFlight: Activity {
        let activity = Activity(
            type: .flight,
            title: "Flight to Tokyo",
            location: "LAX → NRT",
            startTime: Date().addingTimeInterval(86400 * 30),
            endTime: Date().addingTimeInterval(86400 * 30 + 39600),
            confirmationNumber: "ABC123"
        )
        activity.flightNumber = "NH 105"
        activity.airline = "All Nippon Airways"
        activity.departureAirport = "LAX"
        activity.arrivalAirport = "NRT"
        return activity
    }
    
    static var sampleHotel: Activity {
        let activity = Activity(
            type: .hotel,
            title: "Park Hyatt Tokyo",
            location: "Shinjuku, Tokyo",
            startTime: Date().addingTimeInterval(86400 * 31),
            endTime: Date().addingTimeInterval(86400 * 36),
            address: "3-7-1-2 Nishi Shinjuku, Tokyo",
            confirmationNumber: "HTL456"
        )
        activity.hotelName = "Park Hyatt Tokyo"
        return activity
    }
}
