//
//  AddActivityView.swift
//  Travo
//
//  Created on 2025
//

import SwiftUI
import MapKit

struct AddActivityView: View {
    @ObservedObject var trip: Trip
    @Environment(\.dismiss) private var dismiss
    
    @State private var activityType: ActivityType = .custom
    @State private var title = ""
    @State private var location = ""
    @State private var startDate = Date()
    @State private var startTime = Date()
    @State private var hasEndTime = false
    @State private var endDate = Date()
    @State private var endTime = Date()
    @State private var notes = ""
    @State private var address = ""
    @State private var phoneNumber = ""
    @State private var website = ""
    @State private var confirmationNumber = ""
    @State private var price: String = ""
    @State private var currency = "USD"
    
    // Flight-specific
    @State private var flightNumber = ""
    @State private var airline = ""
    @State private var departureAirport = ""
    @State private var arrivalAirport = ""
    @State private var gate = ""
    @State private var seat = ""
    
    // Hotel-specific
    @State private var hotelName = ""
    @State private var roomNumber = ""
    
    // Restaurant-specific
    @State private var numberOfGuests = "2"
    @State private var cuisine = ""
    
    @State private var showingAlert = false
    @State private var alertMessage = ""
    
    var body: some View {
        NavigationStack {
            Form {
                // Activity Type Section
                Section("Activity Type") {
                    Picker("Type", selection: $activityType) {
                        ForEach(ActivityType.allCases, id: \.self) { type in
                            Label(type.rawValue, systemImage: type.icon)
                                .tag(type)
                        }
                    }
                    .pickerStyle(.menu)
                }
                
                // Basic Information Section
                Section("Basic Information") {
                    TextField("Title", text: $title)
                    
                    TextField("Location", text: $location)
                        .textContentType(.location)
                    
                    TextField("Address", text: $address)
                        .textContentType(.fullStreetAddress)
                }
                
                // Date & Time Section
                Section("Date & Time") {
                    DatePicker("Date", selection: $startDate, displayedComponents: .date)
                    
                    DatePicker("Start Time", selection: $startTime, displayedComponents: .hourAndMinute)
                    
                    Toggle("Has End Time", isOn: $hasEndTime)
                    
                    if hasEndTime {
                        DatePicker("End Date", selection: $endDate, in: startDate..., displayedComponents: .date)
                        DatePicker("End Time", selection: $endTime, displayedComponents: .hourAndMinute)
                    }
                }
                
                // Type-Specific Fields
                switch activityType {
                case .flight:
                    flightSection
                case .hotel:
                    hotelSection
                case .restaurant:
                    restaurantSection
                case .car:
                    carRentalSection
                default:
                    EmptyView()
                }
                
                // Additional Information Section
                Section("Additional Information") {
                    TextField("Confirmation Number", text: $confirmationNumber)
                    
                    HStack {
                        TextField("Price", text: $price)
                            .keyboardType(.decimalPad)
                        
                        Picker("Currency", selection: $currency) {
                            Text("USD").tag("USD")
                            Text("EUR").tag("EUR")
                            Text("GBP").tag("GBP")
                            Text("JPY").tag("JPY")
                            Text("CNY").tag("CNY")
                        }
                        .pickerStyle(.menu)
                    }
                    
                    TextField("Phone Number", text: $phoneNumber)
                        .textContentType(.telephoneNumber)
                        .keyboardType(.phonePad)
                    
                    TextField("Website", text: $website)
                        .textContentType(.URL)
                        .keyboardType(.URL)
                        .autocapitalization(.none)
                }
                
                // Notes Section
                Section("Notes") {
                    TextEditor(text: $notes)
                        .frame(minHeight: 80)
                }
            }
            .navigationTitle("Add Activity")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Add") {
                        addActivity()
                    }
                    .fontWeight(.semibold)
                    .disabled(title.isEmpty)
                }
            }
            .alert("Error", isPresented: $showingAlert) {
                Button("OK") { }
            } message: {
                Text(alertMessage)
            }
        }
    }
    
    // MARK: - Type-Specific Sections
    private var flightSection: some View {
        Section("Flight Details") {
            TextField("Flight Number", text: $flightNumber)
                .textContentType(.flightNumber)
            
            TextField("Airline", text: $airline)
            
            HStack {
                TextField("From", text: $departureAirport)
                    .textContentType(.flightNumber)
                
                Image(systemName: "airplane")
                    .foregroundColor(.secondary)
                
                TextField("To", text: $arrivalAirport)
                    .textContentType(.flightNumber)
            }
            
            TextField("Gate", text: $gate)
            
            TextField("Seat", text: $seat)
        }
    }
    
    private var hotelSection: some View {
        Section("Hotel Details") {
            TextField("Hotel Name", text: $hotelName)
            
            TextField("Room Number", text: $roomNumber)
        }
    }
    
    private var restaurantSection: some View {
        Section("Restaurant Details") {
            TextField("Number of Guests", text: $numberOfGuests)
                .keyboardType(.numberPad)
            
            TextField("Cuisine Type", text: $cuisine)
        }
    }
    
    private var carRentalSection: some View {
        Section("Car Rental Details") {
            TextField("Rental Company", text: $hotelName) // Reusing hotelName field
            
            TextField("Confirmation Number", text: $confirmationNumber)
        }
    }
    
    // MARK: - Methods
    private func addActivity() {
        guard !title.isEmpty else {
            alertMessage = "Please enter a title for the activity"
            showingAlert = true
            return
        }
        
        // Combine date and time
        let calendar = Calendar.current
        let startDateTime = combineDateTime(date: startDate, time: startTime)
        var endDateTime: Date? = nil
        
        if hasEndTime {
            endDateTime = combineDateTime(date: endDate, time: endTime)
            
            if let end = endDateTime, end <= startDateTime {
                alertMessage = "End time must be after start time"
                showingAlert = true
                return
            }
        }
        
        // Create activity
        let activity = Activity(
            type: activityType,
            title: title,
            location: location,
            startTime: startDateTime,
            endTime: endDateTime,
            notes: notes,
            address: address,
            phoneNumber: phoneNumber,
            website: website,
            confirmationNumber: confirmationNumber,
            price: Double(price),
            currency: currency
        )
        
        // Set type-specific properties
        switch activityType {
        case .flight:
            activity.flightNumber = flightNumber
            activity.airline = airline
            activity.departureAirport = departureAirport
            activity.arrivalAirport = arrivalAirport
            activity.gate = gate
            activity.seat = seat
            
            // Update location if airports are provided
            if !departureAirport.isEmpty && !arrivalAirport.isEmpty {
                activity.location = "\(departureAirport) → \(arrivalAirport)"
            }
            
        case .hotel:
            activity.hotelName = hotelName
            activity.roomNumber = roomNumber
            activity.checkInTime = startDateTime
            activity.checkOutTime = endDateTime
            
        case .restaurant:
            activity.reservationTime = startDateTime
            activity.numberOfGuests = Int(numberOfGuests)
            activity.cuisine = cuisine
            
        default:
            break
        }
        
        // Add to trip
        trip.addActivity(activity)
        dismiss()
    }
    
    private func combineDateTime(date: Date, time: Date) -> Date {
        let calendar = Calendar.current
        let dateComponents = calendar.dateComponents([.year, .month, .day], from: date)
        let timeComponents = calendar.dateComponents([.hour, .minute], from: time)
        
        var combined = DateComponents()
        combined.year = dateComponents.year
        combined.month = dateComponents.month
        combined.day = dateComponents.day
        combined.hour = timeComponents.hour
        combined.minute = timeComponents.minute
        
        return calendar.date(from: combined) ?? date
    }
}

// MARK: - Activity Detail View
struct ActivityDetailView: View {
    @ObservedObject var activity: Activity
    @ObservedObject var trip: Trip
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Header
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            ZStack {
                                Circle()
                                    .fill(activity.type.color.opacity(0.2))
                                    .frame(width: 60, height: 60)
                                
                                Image(systemName: activity.type.icon)
                                    .font(.title2)
                                    .foregroundColor(activity.type.color)
                            }
                            
                            VStack(alignment: .leading, spacing: 4) {
                                Text(activity.title)
                                    .font(.title2)
                                    .fontWeight(.bold)
                                
                                Text(activity.type.rawValue)
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                            
                            Spacer()
                        }
                        .padding()
                        .background(Color(.systemGray6))
                        .cornerRadius(16)
                    }
                    .padding(.horizontal)
                    
                    // Date & Time
                    DetailSection(title: "Date & Time") {
                        VStack(alignment: .leading, spacing: 8) {
                            Label(formatDateTime(activity.startTime), systemImage: "calendar")
                            
                            if let endTime = activity.endTime {
                                Label("to \(formatDateTime(endTime))", systemImage: "arrow.right")
                                    .foregroundColor(.secondary)
                            }
                            
                            if !activity.durationString.isEmpty {
                                Label("Duration: \(activity.durationString)", systemImage: "clock")
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                    
                    // Location
                    if !activity.location.isEmpty || !activity.address.isEmpty {
                        DetailSection(title: "Location") {
                            VStack(alignment: .leading, spacing: 8) {
                                if !activity.location.isEmpty {
                                    Text(activity.location)
                                }
                                
                                if !activity.address.isEmpty {
                                    Text(activity.address)
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                }
                                
                                // Map Preview would go here
                            }
                        }
                    }
                    
                    // Type-specific details
                    if activity.type == .flight {
                        flightDetails
                    } else if activity.type == .hotel {
                        hotelDetails
                    } else if activity.type == .restaurant {
                        restaurantDetails
                    }
                    
                    // Confirmation & Contact
                    if !activity.confirmationNumber.isEmpty || !activity.phoneNumber.isEmpty || !activity.website.isEmpty {
                        DetailSection(title: "Booking Information") {
                            VStack(alignment: .leading, spacing: 12) {
                                if !activity.confirmationNumber.isEmpty {
                                    HStack {
                                        Text("Confirmation:")
                                            .foregroundColor(.secondary)
                                        Text(activity.confirmationNumber)
                                            .fontWeight(.medium)
                                        Spacer()
                                        Button {
                                            UIPasteboard.general.string = activity.confirmationNumber
                                        } label: {
                                            Image(systemName: "doc.on.doc")
                                                .foregroundColor(.accentColor)
                                        }
                                    }
                                }
                                
                                if !activity.phoneNumber.isEmpty {
                                    HStack {
                                        Text("Phone:")
                                            .foregroundColor(.secondary)
                                        Link(activity.phoneNumber, destination: URL(string: "tel:\(activity.phoneNumber)")!)
                                    }
                                }
                                
                                if !activity.website.isEmpty {
                                    HStack {
                                        Text("Website:")
                                            .foregroundColor(.secondary)
                                        if let url = URL(string: activity.website) {
                                            Link("Open", destination: url)
                                        } else {
                                            Text(activity.website)
                                        }
                                    }
                                }
                            }
                        }
                    }
                    
                    // Price
                    if let price = activity.price, price > 0 {
                        DetailSection(title: "Cost") {
                            HStack {
                                Text("Price:")
                                    .foregroundColor(.secondary)
                                Text("\(activity.currency) \(String(format: "%.2f", price))")
                                    .fontWeight(.semibold)
                            }
                        }
                    }
                    
                    // Notes
                    if !activity.notes.isEmpty {
                        DetailSection(title: "Notes") {
                            Text(activity.notes)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    
                    // Actions
                    VStack(spacing: 12) {
                        Button(role: .destructive) {
                            if let index = trip.activities.firstIndex(where: { $0.id == activity.id }) {
                                trip.activities.remove(at: index)
                                dismiss()
                            }
                        } label: {
                            Label("Delete Activity", systemImage: "trash")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.red)
                    }
                    .padding()
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    // MARK: - Type-specific Detail Sections
    private var flightDetails: some View {
        Group {
            if let flightNumber = activity.flightNumber,
               !flightNumber.isEmpty {
                DetailSection(title: "Flight Information") {
                    VStack(alignment: .leading, spacing: 12) {
                        if let airline = activity.airline, !airline.isEmpty {
                            DetailRow(label: "Airline", value: airline)
                        }
                        
                        DetailRow(label: "Flight", value: flightNumber)
                        
                        if let departure = activity.departureAirport,
                           let arrival = activity.arrivalAirport,
                           !departure.isEmpty && !arrival.isEmpty {
                            DetailRow(label: "Route", value: "\(departure) → \(arrival)")
                        }
                        
                        if let gate = activity.gate, !gate.isEmpty {
                            DetailRow(label: "Gate", value: gate)
                        }
                        
                        if let seat = activity.seat, !seat.isEmpty {
                            DetailRow(label: "Seat", value: seat)
                        }
                    }
                }
            }
        }
    }
    
    private var hotelDetails: some View {
        Group {
            if let hotelName = activity.hotelName, !hotelName.isEmpty {
                DetailSection(title: "Hotel Information") {
                    VStack(alignment: .leading, spacing: 12) {
                        DetailRow(label: "Hotel", value: hotelName)
                        
                        if let roomNumber = activity.roomNumber, !roomNumber.isEmpty {
                            DetailRow(label: "Room", value: roomNumber)
                        }
                        
                        if let checkIn = activity.checkInTime {
                            DetailRow(label: "Check-in", value: formatDateTime(checkIn))
                        }
                        
                        if let checkOut = activity.checkOutTime {
                            DetailRow(label: "Check-out", value: formatDateTime(checkOut))
                        }
                    }
                }
            }
        }
    }
    
    private var restaurantDetails: some View {
        Group {
            if let reservationTime = activity.reservationTime {
                DetailSection(title: "Restaurant Information") {
                    VStack(alignment: .leading, spacing: 12) {
                        DetailRow(label: "Reservation", value: formatDateTime(reservationTime))
                        
                        if let guests = activity.numberOfGuests {
                            DetailRow(label: "Party Size", value: "\(guests) guests")
                        }
                        
                        if let cuisine = activity.cuisine, !cuisine.isEmpty {
                            DetailRow(label: "Cuisine", value: cuisine)
                        }
                    }
                }
            }
        }
    }
    
    private func formatDateTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d, yyyy 'at' h:mm a"
        return formatter.string(from: date)
    }
}

// MARK: - Detail Section
struct DetailSection<Content: View>: View {
    let title: String
    let content: Content
    
    init(title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.headline)
                .padding(.horizontal)
            
            VStack(alignment: .leading, spacing: 8) {
                content
            }
            .padding()
            .background(Color(.systemGray6))
            .cornerRadius(12)
            .padding(.horizontal)
        }
    }
}

// MARK: - Detail Row
struct DetailRow: View {
    let label: String
    let value: String
    
    var body: some View {
        HStack {
            Text(label + ":")
                .foregroundColor(.secondary)
            Text(value)
                .fontWeight(.medium)
            Spacer()
        }
    }
}

// MARK: - Preview
struct AddActivityView_Previews: PreviewProvider {
    static var previews: some View {
        AddActivityView(trip: Trip.sampleTrip)
    }
}
