//
//  CreateTripView.swift
//  Travo
//
//  Created on 2025
//

import SwiftUI
import PhotosUI

struct CreateTripView: View {
    @ObservedObject var viewModel: TripViewModel
    @Environment(\.dismiss) private var dismiss
    
    @State private var tripName = ""
    @State private var destination = ""
    @State private var startDate = Date()
    @State private var endDate = Date().addingTimeInterval(7 * 24 * 60 * 60) // 7 days later
    @State private var notes = ""
    @State private var currency = "USD"
    @State private var selectedImage: PhotosPickerItem?
    @State private var coverImageData: Data?
    @State private var showingAlert = false
    @State private var alertMessage = ""
    
    let currencies = ["USD", "EUR", "GBP", "JPY", "CNY", "AUD", "CAD", "CHF", "SEK", "NZD"]
    
    var body: some View {
        NavigationStack {
            Form {
                // Basic Information Section
                Section("Trip Information") {
                    TextField("Trip Name", text: $tripName)
                        .textContentType(.name)
                    
                    TextField("Destination", text: $destination)
                        .textContentType(.location)
                    
                    HStack {
                        Image(systemName: "info.circle")
                            .foregroundColor(.blue)
                            .font(.caption)
                        Text("Enter city and country (e.g., Tokyo, Japan)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                // Dates Section
                Section("Travel Dates") {
                    DatePicker("Start Date", selection: $startDate, displayedComponents: .date)
                        .datePickerStyle(.compact)
                    
                    DatePicker("End Date", selection: $endDate, in: startDate..., displayedComponents: .date)
                        .datePickerStyle(.compact)
                    
                    HStack {
                        Label("\(tripDuration) days", systemImage: "clock")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        
                        Spacer()
                        
                        if daysUntilTrip >= 0 {
                            Label("\(daysUntilTrip) days until trip", systemImage: "calendar")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                
                // Cover Image Section
                Section("Cover Image") {
                    PhotosPicker(selection: $selectedImage, matching: .images) {
                        if let coverImageData,
                           let uiImage = UIImage(data: coverImageData) {
                            Image(uiImage: uiImage)
                                .resizable()
                                .scaledToFill()
                                .frame(height: 200)
                                .clipped()
                                .cornerRadius(12)
                                .overlay(alignment: .bottomTrailing) {
                                    Label("Change", systemImage: "camera.fill")
                                        .font(.caption)
                                        .foregroundColor(.white)
                                        .padding(8)
                                        .background(Color.black.opacity(0.6))
                                        .cornerRadius(8)
                                        .padding(8)
                                }
                        } else {
                            ZStack {
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(Color.secondary.opacity(0.1))
                                    .frame(height: 200)
                                
                                VStack(spacing: 8) {
                                    Image(systemName: "photo.on.rectangle.angled")
                                        .font(.largeTitle)
                                        .foregroundColor(.secondary)
                                    Text("Add Cover Image")
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                    }
                    .onChange(of: selectedImage) { newValue in
                        Task {
                            if let data = try? await newValue?.loadTransferable(type: Data.self) {
                                coverImageData = data
                            }
                        }
                    }
                    
                    if coverImageData != nil {
                        Button(role: .destructive) {
                            coverImageData = nil
                            selectedImage = nil
                        } label: {
                            Label("Remove Image", systemImage: "trash")
                                .foregroundColor(.red)
                        }
                    }
                }
                
                // Settings Section
                Section("Settings") {
                    Picker("Currency", selection: $currency) {
                        ForEach(currencies, id: \.self) { currency in
                            Text(currency).tag(currency)
                        }
                    }
                    
                    NavigationLink {
                        TimeZoneSelectionView(selectedTimeZone: .constant(TimeZone.current))
                    } label: {
                        HStack {
                            Text("Time Zone")
                            Spacer()
                            Text(TimeZone.current.identifier)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                
                // Notes Section
                Section("Notes") {
                    TextEditor(text: $notes)
                        .frame(minHeight: 100)
                        .placeholder(when: notes.isEmpty) {
                            Text("Add any notes, ideas, or reminders for your trip...")
                                .foregroundColor(.secondary)
                        }
                }
            }
            .navigationTitle("New Trip")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Create") {
                        createTrip()
                    }
                    .fontWeight(.semibold)
                    .disabled(tripName.isEmpty || destination.isEmpty)
                }
            }
            .alert("Error", isPresented: $showingAlert) {
                Button("OK") { }
            } message: {
                Text(alertMessage)
            }
        }
    }
    
    // MARK: - Computed Properties
    private var tripDuration: Int {
        Calendar.current.dateComponents([.day], from: startDate, to: endDate).day ?? 0
    }
    
    private var daysUntilTrip: Int {
        Calendar.current.dateComponents([.day], from: Date(), to: startDate).day ?? 0
    }
    
    // MARK: - Methods
    private func createTrip() {
        guard !tripName.isEmpty, !destination.isEmpty else {
            alertMessage = "Please enter a trip name and destination"
            showingAlert = true
            return
        }
        
        guard startDate <= endDate else {
            alertMessage = "End date must be after start date"
            showingAlert = true
            return
        }
        
        let trip = Trip(
            name: tripName,
            destination: destination,
            startDate: startDate,
            endDate: endDate,
            coverImageData: coverImageData,
            notes: notes,
            currency: currency
        )
        
        viewModel.addTrip(trip)
        dismiss()
    }
}

// MARK: - Time Zone Selection View
struct TimeZoneSelectionView: View {
    @Binding var selectedTimeZone: TimeZone
    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""
    
    let timeZones = TimeZone.knownTimeZoneIdentifiers.sorted()
    
    var filteredTimeZones: [String] {
        if searchText.isEmpty {
            return timeZones
        } else {
            return timeZones.filter {
                $0.localizedCaseInsensitiveContains(searchText)
            }
        }
    }
    
    var body: some View {
        List {
            ForEach(filteredTimeZones, id: \.self) { identifier in
                Button {
                    if let tz = TimeZone(identifier: identifier) {
                        selectedTimeZone = tz
                        dismiss()
                    }
                } label: {
                    HStack {
                        Text(formatTimeZone(identifier))
                        Spacer()
                        if selectedTimeZone.identifier == identifier {
                            Image(systemName: "checkmark")
                                .foregroundColor(.accentColor)
                        }
                    }
                }
                .foregroundColor(.primary)
            }
        }
        .searchable(text: $searchText, prompt: "Search time zones")
        .navigationTitle("Select Time Zone")
        .navigationBarTitleDisplayMode(.inline)
    }
    
    private func formatTimeZone(_ identifier: String) -> String {
        let components = identifier.split(separator: "/")
        if components.count >= 2 {
            return components.joined(separator: " / ").replacingOccurrences(of: "_", with: " ")
        }
        return identifier.replacingOccurrences(of: "_", with: " ")
    }
}

// MARK: - View Extension for Placeholder
extension View {
    func placeholder<Content: View>(
        when shouldShow: Bool,
        alignment: Alignment = .leading,
        @ViewBuilder placeholder: () -> Content) -> some View {
        
        ZStack(alignment: alignment) {
            placeholder().opacity(shouldShow ? 1 : 0)
            self
        }
    }
}

// MARK: - Preview
struct CreateTripView_Previews: PreviewProvider {
    static var previews: some View {
        CreateTripView(viewModel: TripViewModel())
    }
}
