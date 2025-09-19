//
//  WalletIntegration.swift
//  Travo
//
//  Created on 2025
//  Apple Wallet Integration for Boarding Passes
//

import Foundation
import PassKit
import UIKit

// MARK: - Wallet Service
class WalletService: NSObject, ObservableObject {
    @Published var isWalletAvailable = PKPassLibrary.isPassLibraryAvailable()
    @Published var passes: [PKPass] = []
    
    private let passLibrary = PKPassLibrary()
    
    override init() {
        super.init()
        loadExistingPasses()
    }
    
    // MARK: - Create Boarding Pass
    func createBoardingPass(for activity: Activity, trip: Trip) -> PKPass? {
        guard activity.type == .flight,
              let flightNumber = activity.flightNumber,
              let confirmationNumber = activity.confirmationNumber else {
            return nil
        }
        
        // Create pass JSON structure
        let passData = BoardingPassData(
            passTypeIdentifier: "pass.com.travo.boarding",
            teamIdentifier: "YOUR_TEAM_ID",
            serialNumber: UUID().uuidString,
            description: "Boarding Pass",
            organizationName: activity.airline ?? "Airline",
            logoText: activity.airline ?? "FLIGHT",
            foregroundColor: "rgb(255, 255, 255)",
            backgroundColor: "rgb(0, 122, 255)",
            labelColor: "rgb(255, 255, 255)",
            
            // Barcode
            barcodes: [
                Barcode(
                    format: .qr,
                    message: confirmationNumber,
                    messageEncoding: "iso-8859-1"
                )
            ],
            
            // Header Fields
            headerFields: [
                PassField(
                    key: "gate",
                    label: "GATE",
                    value: activity.gate ?? "--"
                ),
                PassField(
                    key: "seat",
                    label: "SEAT", 
                    value: activity.seat ?? "--"
                )
            ],
            
            // Primary Fields
            primaryFields: [
                PassField(
                    key: "origin",
                    label: activity.departureAirport ?? "FROM",
                    value: activity.departureAirport ?? "--"
                ),
                PassField(
                    key: "destination",
                    label: activity.arrivalAirport ?? "TO",
                    value: activity.arrivalAirport ?? "--"
                )
            ],
            
            // Secondary Fields
            secondaryFields: [
                PassField(
                    key: "passenger",
                    label: "PASSENGER",
                    value: getUserName()
                ),
                PassField(
                    key: "flight",
                    label: "FLIGHT",
                    value: flightNumber
                )
            ],
            
            // Auxiliary Fields
            auxiliaryFields: [
                PassField(
                    key: "departure",
                    label: "DEPARTURE",
                    value: formatTime(activity.startTime),
                    dateStyle: .short,
                    timeStyle: .short
                ),
                PassField(
                    key: "confirmation",
                    label: "CONFIRMATION",
                    value: confirmationNumber
                )
            ],
            
            // Back Fields
            backFields: [
                PassField(
                    key: "tripName",
                    label: "Trip",
                    value: trip.name
                ),
                PassField(
                    key: "notes",
                    label: "Notes",
                    value: activity.notes.isEmpty ? "Have a safe flight!" : activity.notes
                )
            ],
            
            // Relevance
            relevantDate: activity.startTime
        )
        
        // Convert to PKPass
        return createPass(from: passData)
    }
    
    // MARK: - Add to Wallet
    func addToWallet(_ pass: PKPass, completion: @escaping (Bool) -> Void) {
        guard PKPassLibrary.isPassLibraryAvailable() else {
            completion(false)
            return
        }
        
        if passLibrary.containsPass(pass) {
            // Pass already exists
            completion(true)
        } else {
            // Present add pass view controller
            if let addPassVC = PKAddPassesViewController(pass: pass) {
                if let rootVC = UIApplication.shared.windows.first?.rootViewController {
                    rootVC.present(addPassVC, animated: true) {
                        completion(true)
                    }
                }
            } else {
                completion(false)
            }
        }
    }
    
    // MARK: - Create Hotel Key Pass
    func createHotelKeyPass(for activity: Activity, trip: Trip) -> PKPass? {
        guard activity.type == .hotel,
              let hotelName = activity.hotelName,
              let confirmationNumber = activity.confirmationNumber else {
            return nil
        }
        
        let passData = HotelKeyPassData(
            passTypeIdentifier: "pass.com.travo.hotelkey",
            teamIdentifier: "YOUR_TEAM_ID",
            serialNumber: UUID().uuidString,
            description: "Hotel Room Key",
            organizationName: hotelName,
            logoText: "HOTEL",
            foregroundColor: "rgb(255, 255, 255)",
            backgroundColor: "rgb(128, 0, 128)",
            
            barcodes: [
                Barcode(
                    format: .pdf417,
                    message: confirmationNumber,
                    messageEncoding: "iso-8859-1"
                )
            ],
            
            primaryFields: [
                PassField(
                    key: "room",
                    label: "ROOM",
                    value: activity.roomNumber ?? "TBA"
                )
            ],
            
            secondaryFields: [
                PassField(
                    key: "guest",
                    label: "GUEST",
                    value: getUserName()
                ),
                PassField(
                    key: "nights",
                    label: "NIGHTS",
                    value: "\(calculateNights(from: activity.checkInTime, to: activity.checkOutTime))"
                )
            ],
            
            auxiliaryFields: [
                PassField(
                    key: "checkin",
                    label: "CHECK-IN",
                    value: formatDate(activity.checkInTime ?? activity.startTime)
                ),
                PassField(
                    key: "checkout",
                    label: "CHECK-OUT",
                    value: formatDate(activity.checkOutTime ?? activity.endTime ?? activity.startTime)
                )
            ],
            
            backFields: [
                PassField(
                    key: "confirmation",
                    label: "Confirmation",
                    value: confirmationNumber
                ),
                PassField(
                    key: "address",
                    label: "Address",
                    value: activity.address
                )
            ],
            
            locations: [
                Location(
                    latitude: activity.coordinate?.latitude ?? 0,
                    longitude: activity.coordinate?.longitude ?? 0,
                    relevantText: "Welcome to \(hotelName)"
                )
            ],
            
            relevantDate: activity.checkInTime ?? activity.startTime
        )
        
        return createPass(from: passData)
    }
    
    // MARK: - Helper Methods
    private func createPass(from data: Codable) -> PKPass? {
        do {
            let jsonData = try JSONEncoder().encode(data)
            
            // In production, you would:
            // 1. Send this JSON to your server
            // 2. Server signs it with your Pass Type ID certificate
            // 3. Server creates .pkpass file
            // 4. Return signed pass to app
            
            // For now, return nil (implement server-side signing)
            return nil
        } catch {
            print("Failed to create pass: \(error)")
            return nil
        }
    }
    
    private func loadExistingPasses() {
        passes = passLibrary.passes()
    }
    
    private func getUserName() -> String {
        // Get from user profile or settings
        return UserDefaults.standard.string(forKey: "userName") ?? "Traveler"
    }
    
    private func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }
    
    private func formatDate(_ date: Date?) -> String {
        guard let date = date else { return "--" }
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"
        return formatter.string(from: date)
    }
    
    private func calculateNights(from checkIn: Date?, to checkOut: Date?) -> Int {
        guard let checkIn = checkIn, let checkOut = checkOut else { return 1 }
        let days = Calendar.current.dateComponents([.day], from: checkIn, to: checkOut).day ?? 1
        return max(1, days)
    }
}

// MARK: - Pass Data Models
struct BoardingPassData: Codable {
    let formatVersion = 1
    let passTypeIdentifier: String
    let teamIdentifier: String
    let serialNumber: String
    let description: String
    let organizationName: String
    let logoText: String
    let foregroundColor: String
    let backgroundColor: String
    let labelColor: String?
    let barcodes: [Barcode]
    let headerFields: [PassField]?
    let primaryFields: [PassField]
    let secondaryFields: [PassField]?
    let auxiliaryFields: [PassField]?
    let backFields: [PassField]?
    let relevantDate: Date?
}

struct HotelKeyPassData: Codable {
    let formatVersion = 1
    let passTypeIdentifier: String
    let teamIdentifier: String
    let serialNumber: String
    let description: String
    let organizationName: String
    let logoText: String
    let foregroundColor: String
    let backgroundColor: String
    let barcodes: [Barcode]
    let primaryFields: [PassField]
    let secondaryFields: [PassField]?
    let auxiliaryFields: [PassField]?
    let backFields: [PassField]?
    let locations: [Location]?
    let relevantDate: Date?
}

struct Barcode: Codable {
    let format: BarcodeFormat
    let message: String
    let messageEncoding: String
    
    enum BarcodeFormat: String, Codable {
        case qr = "PKBarcodeFormatQR"
        case pdf417 = "PKBarcodeFormatPDF417"
        case aztec = "PKBarcodeFormatAztec"
        case code128 = "PKBarcodeFormatCode128"
    }
}

struct PassField: Codable {
    let key: String
    let label: String
    let value: String
    let dateStyle: DateStyle?
    let timeStyle: TimeStyle?
    
    enum DateStyle: String, Codable {
        case none = "PKDateStyleNone"
        case short = "PKDateStyleShort"
        case medium = "PKDateStyleMedium"
        case long = "PKDateStyleLong"
        case full = "PKDateStyleFull"
    }
    
    enum TimeStyle: String, Codable {
        case none = "PKDateStyleNone"
        case short = "PKDateStyleShort"
        case medium = "PKDateStyleMedium"
        case long = "PKDateStyleLong"
        case full = "PKDateStyleFull"
    }
    
    init(key: String, label: String, value: String, dateStyle: DateStyle? = nil, timeStyle: TimeStyle? = nil) {
        self.key = key
        self.label = label
        self.value = value
        self.dateStyle = dateStyle
        self.timeStyle = timeStyle
    }
}

struct Location: Codable {
    let latitude: Double
    let longitude: Double
    let relevantText: String?
}

// MARK: - Wallet Integration View
struct WalletIntegrationView: View {
    @StateObject private var walletService = WalletService()
    let activity: Activity
    let trip: Trip
    @Environment(\.dismiss) private var dismiss
    @State private var isGenerating = false
    @State private var showingError = false
    @State private var errorMessage = ""
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                // Preview
                PassPreviewView(activity: activity)
                
                // Info
                VStack(alignment: .leading, spacing: 12) {
                    Label("Add to Apple Wallet", systemImage: "wallet.pass")
                        .font(.headline)
                    
                    Text("Keep your boarding pass handy in Apple Wallet. You'll get notifications when it's time to board.")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    if activity.type == .hotel {
                        Text("Your hotel key will be available when you check in.")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(12)
                
                Spacer()
                
                // Add Button
                Button(action: addToWallet) {
                    if isGenerating {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    } else {
                        Label("Add to Wallet", systemImage: "wallet.pass.fill")
                    }
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(!walletService.isWalletAvailable || isGenerating)
            }
            .padding()
            .navigationTitle("Apple Wallet")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .alert("Error", isPresented: $showingError) {
                Button("OK") { }
            } message: {
                Text(errorMessage)
            }
        }
    }
    
    private func addToWallet() {
        isGenerating = true
        
        Task {
            // Create pass based on activity type
            let pass: PKPass?
            if activity.type == .flight {
                pass = walletService.createBoardingPass(for: activity, trip: trip)
            } else if activity.type == .hotel {
                pass = walletService.createHotelKeyPass(for: activity, trip: trip)
            } else {
                pass = nil
            }
            
            if let pass = pass {
                walletService.addToWallet(pass) { success in
                    isGenerating = false
                    if success {
                        dismiss()
                    } else {
                        errorMessage = "Failed to add pass to Wallet"
                        showingError = true
                    }
                }
            } else {
                isGenerating = false
                errorMessage = "This feature requires server setup to sign passes"
                showingError = true
            }
        }
    }
}

// MARK: - Pass Preview View
struct PassPreviewView: View {
    let activity: Activity
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading) {
                    Text(activity.type == .flight ? "BOARDING PASS" : "ROOM KEY")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.8))
                    Text(activity.airline ?? activity.hotelName ?? "")
                        .font(.title3)
                        .bold()
                        .foregroundColor(.white)
                }
                Spacer()
                Image(systemName: activity.type == .flight ? "airplane" : "key.fill")
                    .font(.title)
                    .foregroundColor(.white)
            }
            .padding()
            .background(activity.type == .flight ? Color.blue : Color.purple)
            
            // Content
            VStack(spacing: 16) {
                if activity.type == .flight {
                    // Flight Info
                    HStack {
                        VStack(alignment: .leading) {
                            Text("FROM")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text(activity.departureAirport ?? "--")
                                .font(.title2)
                                .bold()
                        }
                        
                        Spacer()
                        
                        Image(systemName: "airplane")
                            .rotationEffect(.degrees(90))
                        
                        Spacer()
                        
                        VStack(alignment: .trailing) {
                            Text("TO")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text(activity.arrivalAirport ?? "--")
                                .font(.title2)
                                .bold()
                        }
                    }
                    
                    HStack {
                        InfoBlock(label: "FLIGHT", value: activity.flightNumber ?? "--")
                        InfoBlock(label: "GATE", value: activity.gate ?? "--")
                        InfoBlock(label: "SEAT", value: activity.seat ?? "--")
                    }
                } else {
                    // Hotel Info
                    HStack {
                        InfoBlock(label: "ROOM", value: activity.roomNumber ?? "TBA")
                        InfoBlock(label: "CHECK-IN", value: formatDate(activity.checkInTime))
                        InfoBlock(label: "CHECK-OUT", value: formatDate(activity.checkOutTime))
                    }
                }
                
                // Barcode
                ZStack {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.black)
                        .frame(height: 80)
                    
                    Image(systemName: "barcode")
                        .font(.largeTitle)
                        .foregroundColor(.white)
                }
            }
            .padding()
            .background(Color(.systemBackground))
        }
        .cornerRadius(12)
        .shadow(radius: 5)
    }
    
    private func formatDate(_ date: Date?) -> String {
        guard let date = date else { return "--" }
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"
        return formatter.string(from: date)
    }
}

struct InfoBlock: View {
    let label: String
    let value: String
    
    var body: some View {
        VStack {
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
            Text(value)
                .font(.headline)
        }
        .frame(maxWidth: .infinity)
    }
}
