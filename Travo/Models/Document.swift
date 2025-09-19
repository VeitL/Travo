//
//  Document.swift
//  Travo
//
//  Created on 2025
//

import Foundation
import SwiftUI
import UniformTypeIdentifiers
import Combine

// MARK: - Document Type
public enum DocumentType: String, CaseIterable, Codable {
    case boardingPass = "Boarding Pass"
    case hotelReservation = "Hotel Reservation"
    case carRental = "Car Rental"
    case insurance = "Insurance"
    case passport = "Passport"
    case visa = "Visa"
    case ticket = "Ticket"
    case receipt = "Receipt"
    case itinerary = "Itinerary"
    case pdf = "PDF"
    case image = "Image"
    case other = "Other"
    
    var icon: String {
        switch self {
        case .boardingPass: return "airplane.circle.fill"
        case .hotelReservation: return "bed.double.circle.fill"
        case .carRental: return "car.circle.fill"
        case .insurance: return "shield.fill"
        case .passport: return "doc.text.fill"
        case .visa: return "doc.badge.gearshape.fill"
        case .ticket: return "ticket.fill"
        case .receipt: return "receipt.fill"
        case .itinerary: return "list.bullet.rectangle.fill"
        case .pdf: return "doc.fill"
        case .image: return "photo.fill"
        case .other: return "paperclip"
        }
    }
    
    var color: Color {
        switch self {
        case .boardingPass: return .blue
        case .hotelReservation: return .purple
        case .carRental: return .orange
        case .insurance: return .green
        case .passport: return .red
        case .visa: return .indigo
        case .ticket: return .teal
        case .receipt: return .yellow
        case .itinerary: return .pink
        case .pdf: return .gray
        case .image: return .mint
        case .other: return .secondary
        }
    }
}

// MARK: - Document Model
public class Document: ObservableObject, Identifiable, Codable {
    @Published public var id: UUID
    @Published var name: String
    @Published var type: DocumentType
    @Published var data: Data?
    @Published var url: String?
    @Published var notes: String
    @Published var uploadedAt: Date
    @Published var fileSize: Int64
    @Published var mimeType: String
    
    // Computed properties
    var fileSizeString: String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useMB, .useKB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: fileSize)
    }
    
    var fileExtension: String {
        if let url = URL(string: name) {
            return url.pathExtension.uppercased()
        }
        return "FILE"
    }
    
    var canPreview: Bool {
        return type == .pdf || type == .image
    }
    
    // MARK: - Initialization
    init(id: UUID = UUID(),
         name: String,
         type: DocumentType,
         data: Data? = nil,
         url: String? = nil,
         notes: String = "",
         mimeType: String = "application/octet-stream") {
        self.id = id
        self.name = name
        self.type = type
        self.data = data
        self.url = url
        self.notes = notes
        self.uploadedAt = Date()
        self.fileSize = Int64(data?.count ?? 0)
        self.mimeType = mimeType
    }
    
    // MARK: - Codable
    enum CodingKeys: String, CodingKey {
        case id, name, type, data, url, notes
        case uploadedAt, fileSize, mimeType
    }
    
    required public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        type = try container.decode(DocumentType.self, forKey: .type)
        data = try container.decodeIfPresent(Data.self, forKey: .data)
        url = try container.decodeIfPresent(String.self, forKey: .url)
        notes = try container.decode(String.self, forKey: .notes)
        uploadedAt = try container.decode(Date.self, forKey: .uploadedAt)
        fileSize = try container.decode(Int64.self, forKey: .fileSize)
        mimeType = try container.decode(String.self, forKey: .mimeType)
    }
    
    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        try container.encode(type, forKey: .type)
        try container.encodeIfPresent(data, forKey: .data)
        try container.encodeIfPresent(url, forKey: .url)
        try container.encode(notes, forKey: .notes)
        try container.encode(uploadedAt, forKey: .uploadedAt)
        try container.encode(fileSize, forKey: .fileSize)
        try container.encode(mimeType, forKey: .mimeType)
    }
    
    // MARK: - Methods
    func updateData(_ newData: Data) {
        self.data = newData
        self.fileSize = Int64(newData.count)
    }
}

// MARK: - Sample Data
extension Document {
    static var sampleBoardingPass: Document {
        Document(
            name: "Boarding Pass - NH105.pdf",
            type: .boardingPass,
            notes: "LAX to NRT flight"
        )
    }
    
    static var sampleHotelReservation: Document {
        Document(
            name: "Park Hyatt Tokyo Reservation.pdf",
            type: .hotelReservation,
            notes: "Confirmation number: HTL456"
        )
    }
}
