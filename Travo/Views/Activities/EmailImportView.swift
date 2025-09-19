//
//  EmailImportView.swift
//  Travo
//
//  Created on 2025
//

import SwiftUI
import MessageUI

struct EmailImportView: View {
    @ObservedObject var trip: Trip
    @Environment(\.dismiss) private var dismiss
    @StateObject private var emailParser = EmailParserViewModel()
    
    @State private var emailContent = ""
    @State private var selectedBookings: Set<UUID> = []
    @State private var showingMailComposer = false
    @State private var showingPasteAlert = false
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if emailParser.parsedBookings.isEmpty {
                    // Email Input View
                    ScrollView {
                        VStack(spacing: 20) {
                            // Instructions
                            VStack(alignment: .leading, spacing: 12) {
                                Label("Import Travel Bookings", systemImage: "envelope.open")
                                    .font(.headline)
                                
                                Text("Paste your booking confirmation email below, and we'll automatically extract flight, hotel, and other travel details.")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                
                                // Supported Types
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("Supported bookings:")
                                        .font(.caption)
                                        .fontWeight(.medium)
                                    
                                    HStack(spacing: 12) {
                                        ForEach(["✈️ Flights", "🏨 Hotels", "🚗 Car Rentals", "🍽 Restaurants"], id: \.self) { type in
                                            Text(type)
                                                .font(.caption)
                                                .padding(.horizontal, 8)
                                                .padding(.vertical, 4)
                                                .background(Color(.systemGray6))
                                                .cornerRadius(6)
                                        }
                                    }
                                }
                            }
                            .padding()
                            .background(Color(.systemGray6))
                            .cornerRadius(12)
                            
                            // Email Text Input
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text("Email Content")
                                        .font(.headline)
                                    
                                    Spacer()
                                    
                                    Button {
                                        if let pasteboardContent = UIPasteboard.general.string {
                                            emailContent = pasteboardContent
                                        } else {
                                            showingPasteAlert = true
                                        }
                                    } label: {
                                        Label("Paste", systemImage: "doc.on.clipboard")
                                            .font(.caption)
                                    }
                                    .buttonStyle(.bordered)
                                }
                                
                                TextEditor(text: $emailContent)
                                    .frame(minHeight: 300)
                                    .padding(8)
                                    .background(Color(.systemBackground))
                                    .cornerRadius(8)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8)
                                            .stroke(Color(.systemGray4), lineWidth: 1)
                                    )
                                    .overlay(alignment: .topLeading) {
                                        if emailContent.isEmpty {
                                            Text("Paste your booking confirmation email here...")
                                                .foregroundColor(.secondary)
                                                .padding(12)
                                                .allowsHitTesting(false)
                                        }
                                    }
                            }
                            
                            // Parse Button
                            Button {
                                Task {
                                    await parseEmail()
                                }
                            } label: {
                                if emailParser.isProcessing {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle())
                                        .frame(maxWidth: .infinity)
                                } else {
                                    Label("Parse Email", systemImage: "text.magnifyingglass")
                                        .frame(maxWidth: .infinity)
                                }
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.large)
                            .disabled(emailContent.isEmpty || emailParser.isProcessing)
                            
                            // Alternative Methods
                            VStack(spacing: 12) {
                                Text("Or forward your booking emails to:")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                
                                HStack {
                                    Text("import@travo.app")
                                        .font(.subheadline)
                                        .fontWeight(.medium)
                                        .foregroundColor(.accentColor)
                                    
                                    Button {
                                        UIPasteboard.general.string = "import@travo.app"
                                    } label: {
                                        Image(systemName: "doc.on.doc")
                                            .font(.caption)
                                    }
                                }
                                .padding(8)
                                .background(Color(.systemGray6))
                                .cornerRadius(8)
                            }
                        }
                        .padding()
                    }
                } else {
                    // Parsed Bookings View
                    VStack(spacing: 0) {
                        // Results Header
                        VStack(alignment: .leading, spacing: 8) {
                            Label("\(emailParser.parsedBookings.count) booking(s) found", systemImage: "checkmark.circle.fill")
                                .font(.headline)
                                .foregroundColor(.green)
                            
                            Text("Select the bookings you want to add to your trip")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                        .background(Color(.systemGray6))
                        
                        // Bookings List
                        ScrollView {
                            LazyVStack(spacing: 12) {
                                ForEach(Array(emailParser.parsedBookings.enumerated()), id: \.offset) { index, booking in
                                    ParsedBookingRow(
                                        booking: booking,
                                        isSelected: selectedBookings.contains(UUID()) // Simplified for demo
                                    ) {
                                        // Toggle selection
                                    }
                                    .padding(.horizontal)
                                }
                            }
                            .padding(.vertical)
                        }
                        
                        // Action Buttons
                        HStack(spacing: 12) {
                            Button {
                                // Reset and try again
                                emailParser.parsedBookings = []
                                selectedBookings = []
                                emailContent = ""
                            } label: {
                                Text("Parse Another")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.bordered)
                            
                            Button {
                                addSelectedBookings()
                            } label: {
                                Label("Add to Trip", systemImage: "plus.circle.fill")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.borderedProminent)
                            .disabled(selectedBookings.isEmpty)
                        }
                        .padding()
                    }
                }
            }
            .navigationTitle("Import from Email")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            .alert("No Clipboard Content", isPresented: $showingPasteAlert) {
                Button("OK") { }
            } message: {
                Text("There's nothing to paste from your clipboard")
            }
            .alert("Error", isPresented: .constant(emailParser.errorMessage != nil)) {
                Button("OK") {
                    emailParser.errorMessage = nil
                }
            } message: {
                Text(emailParser.errorMessage ?? "An error occurred")
            }
            .alert("Success", isPresented: .constant(emailParser.successMessage != nil)) {
                Button("OK") {
                    emailParser.successMessage = nil
                }
            } message: {
                Text(emailParser.successMessage ?? "")
            }
        }
    }
    
    // MARK: - Methods
    private func parseEmail() async {
        await emailParser.parseEmail(emailContent)
        
        // Auto-select all parsed bookings
        if !emailParser.parsedBookings.isEmpty {
            selectedBookings = Set(emailParser.parsedBookings.map { _ in UUID() })
        }
    }
    
    private func addSelectedBookings() {
        // Convert parsed bookings to activities and add to trip
        for booking in emailParser.parsedBookings {
            let activity = emailParser.convertToActivity(booking)
            trip.addActivity(activity)
        }
        
        dismiss()
    }
}

// MARK: - Parsed Booking Row
struct ParsedBookingRow: View {
    let booking: ParsedBooking
    let isSelected: Bool
    let onTap: () -> Void
    
    private var icon: String {
        switch booking.type {
        case .flight: return "airplane"
        case .hotel: return "bed.double.fill"
        case .carRental: return "car.fill"
        case .restaurant: return "fork.knife"
        case .unknown: return "questionmark.circle"
        }
    }
    
    private var color: Color {
        switch booking.type {
        case .flight: return .blue
        case .hotel: return .purple
        case .carRental: return .orange
        case .restaurant: return .red
        case .unknown: return .gray
        }
    }
    
    var body: some View {
        HStack(spacing: 12) {
            // Selection Indicator
            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                .foregroundColor(isSelected ? .accentColor : .secondary)
                .font(.title3)
            
            // Icon
            ZStack {
                Circle()
                    .fill(color.opacity(0.2))
                    .frame(width: 40, height: 40)
                
                Image(systemName: icon)
                    .foregroundColor(color)
            }
            
            // Booking Details
            VStack(alignment: .leading, spacing: 4) {
                Text(booking.title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                if let confirmationNumber = booking.confirmationNumber {
                    Text("Conf: \(confirmationNumber)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                if let startDate = booking.startDate {
                    Text(formatDate(startDate))
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                if let location = booking.location {
                    HStack(spacing: 4) {
                        Image(systemName: "location")
                            .font(.caption2)
                        Text(location)
                            .font(.caption)
                    }
                    .foregroundColor(.secondary)
                }
            }
            
            Spacer()
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(isSelected ? Color.accentColor : Color.clear, lineWidth: 2)
        )
        .onTapGesture {
            onTap()
        }
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d, yyyy 'at' h:mm a"
        return formatter.string(from: date)
    }
}

// MARK: - Sample Email Templates
struct EmailTemplates {
    static let flightConfirmation = """
    Booking Confirmation
    
    Dear Passenger,
    
    Your flight has been confirmed.
    
    Flight Details:
    Flight Number: UA 875
    From: LAX (Los Angeles)
    To: NRT (Tokyo Narita)
    Departure: March 15, 2025 at 11:30 AM
    Arrival: March 16, 2025 at 4:30 PM
    
    Confirmation Number: ABC123
    
    Thank you for choosing United Airlines.
    """
    
    static let hotelConfirmation = """
    Hotel Reservation Confirmation
    
    Confirmation Number: HTL456789
    
    Guest Name: John Doe
    Hotel: Park Hyatt Tokyo
    Address: 3-7-1-2 Nishi Shinjuku, Tokyo
    
    Check-in: March 16, 2025 (3:00 PM)
    Check-out: March 21, 2025 (12:00 PM)
    
    Room Type: Deluxe King
    Number of Guests: 2
    
    Total Amount: $2,500.00
    """
}

// MARK: - Preview
struct EmailImportView_Previews: PreviewProvider {
    static var previews: some View {
        EmailImportView(trip: Trip.sampleTrip)
    }
}
