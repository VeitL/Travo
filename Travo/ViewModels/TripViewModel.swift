//
//  TripViewModel.swift
//  Travo
//
//  Created on 2025
//

import Foundation
import SwiftUI
import Combine

// MARK: - Trip Manager
@MainActor
class TripViewModel: ObservableObject {
    @Published var trips: [Trip] = []
    @Published var selectedTrip: Trip?
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    @Published var searchText: String = ""
    @Published var sortOption: SortOption = .startDate
    @Published var filterOption: FilterOption = .all
    
    private var cancellables = Set<AnyCancellable>()
    private let userDefaults = UserDefaults.standard
    private let tripsKey = "SavedTrips"
    
    // MARK: - Sort Options
    enum SortOption: String, CaseIterable {
        case startDate = "Start Date"
        case name = "Name"
        case destination = "Destination"
        case duration = "Duration"
        
        var icon: String {
            switch self {
            case .startDate: return "calendar"
            case .name: return "textformat"
            case .destination: return "location"
            case .duration: return "clock"
            }
        }
    }
    
    // MARK: - Filter Options
    enum FilterOption: String, CaseIterable {
        case all = "All Trips"
        case upcoming = "Upcoming"
        case active = "Active"
        case past = "Past"
        
        var icon: String {
            switch self {
            case .all: return "tray.full"
            case .upcoming: return "calendar.badge.plus"
            case .active: return "airplane.departure"
            case .past: return "clock.arrow.circlepath"
            }
        }
    }
    
    // MARK: - Computed Properties
    var filteredTrips: [Trip] {
        var filtered = trips
        
        // Apply filter
        switch filterOption {
        case .all:
            break
        case .upcoming:
            filtered = filtered.filter { !$0.isPast && !$0.isActive }
        case .active:
            filtered = filtered.filter { $0.isActive }
        case .past:
            filtered = filtered.filter { $0.isPast }
        }
        
        // Apply search
        if !searchText.isEmpty {
            filtered = filtered.filter {
                $0.name.localizedCaseInsensitiveContains(searchText) ||
                $0.destination.localizedCaseInsensitiveContains(searchText)
            }
        }
        
        // Apply sort
        switch sortOption {
        case .startDate:
            filtered.sort { $0.startDate < $1.startDate }
        case .name:
            filtered.sort { $0.name < $1.name }
        case .destination:
            filtered.sort { $0.destination < $1.destination }
        case .duration:
            filtered.sort { $0.duration < $1.duration }
        }
        
        return filtered
    }
    
    var upcomingTrips: [Trip] {
        trips.filter { !$0.isPast && !$0.isActive }
            .sorted { $0.startDate < $1.startDate }
            .prefix(3)
            .map { $0 }
    }
    
    var activeTrip: Trip? {
        trips.first { $0.isActive }
    }
    
    var statistics: TripStatistics {
        TripStatistics(trips: trips)
    }
    
    // MARK: - Initialization
    init() {
        loadTrips()
        setupAutoSave()
    }
    
    // MARK: - Setup
    private func setupAutoSave() {
        // Auto-save when trips change
        $trips
            .debounce(for: .seconds(0.5), scheduler: RunLoop.main)
            .sink { [weak self] _ in
                self?.saveTrips()
            }
            .store(in: &cancellables)
    }
    
    // MARK: - CRUD Operations
    func addTrip(_ trip: Trip) {
        trips.append(trip)
    }
    
    func updateTrip(_ trip: Trip) {
        if let index = trips.firstIndex(where: { $0.id == trip.id }) {
            trips[index] = trip
        }
    }
    
    func deleteTrip(_ trip: Trip) {
        trips.removeAll { $0.id == trip.id }
    }
    
    func deleteTrips(at offsets: IndexSet) {
        trips.remove(atOffsets: offsets)
    }
    
    func duplicateTrip(_ trip: Trip) {
        var newTrip = trip
        newTrip.id = UUID()
        newTrip.name = "\(trip.name) (Copy)"
        newTrip.createdAt = Date()
        newTrip.updatedAt = Date()
        // Clear time-sensitive data
        newTrip.activities = []
        newTrip.documents = []
        newTrip.expenses = []
        addTrip(newTrip)
    }
    
    // MARK: - Persistence
    private func saveTrips() {
        do {
            let encoder = JSONEncoder()
            let encoded = try encoder.encode(trips)
            userDefaults.set(encoded, forKey: tripsKey)
        } catch {
            errorMessage = "Failed to save trips: \(error.localizedDescription)"
        }
    }
    
    private func loadTrips() {
        guard let data = userDefaults.data(forKey: tripsKey) else {
            // Load sample data for first launch
            loadSampleData()
            return
        }
        
        do {
            let decoder = JSONDecoder()
            trips = try decoder.decode([Trip].self, from: data)
        } catch {
            errorMessage = "Failed to load trips: \(error.localizedDescription)"
            loadSampleData()
        }
    }
    
    private func loadSampleData() {
        // Create a sample trip for demonstration
        let sampleTrip = Trip.sampleTrip
        
        // Add sample activities
        sampleTrip.activities = [
            Activity.sampleFlight,
            Activity.sampleHotel
        ]
        
        // Add sample expenses
        sampleTrip.expenses = [
            Expense.sampleFlightExpense
        ]
        
        trips = [sampleTrip]
    }
    
    // MARK: - Import/Export
    func exportTrip(_ trip: Trip) -> URL? {
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = .prettyPrinted
            let data = try encoder.encode(trip)
            
            let fileName = "\(trip.name.replacingOccurrences(of: " ", with: "_"))_\(Date().ISO8601Format()).json"
            let url = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
            try data.write(to: url)
            
            return url
        } catch {
            errorMessage = "Failed to export trip: \(error.localizedDescription)"
            return nil
        }
    }
    
    func importTrip(from url: URL) {
        do {
            let data = try Data(contentsOf: url)
            let decoder = JSONDecoder()
            let trip = try decoder.decode(Trip.self, from: data)
            addTrip(trip)
        } catch {
            errorMessage = "Failed to import trip: \(error.localizedDescription)"
        }
    }
}

// MARK: - Trip Statistics
struct TripStatistics {
    let totalTrips: Int
    let totalDays: Int
    let visitedCountries: Set<String>
    let totalExpenses: Double
    let upcomingTrips: Int
    let pastTrips: Int
    
    init(trips: [Trip]) {
        self.totalTrips = trips.count
        self.totalDays = trips.reduce(0) { $0 + $1.duration }
        
        // Extract countries from destinations (simplified)
        self.visitedCountries = Set(trips.map { trip in
            // Extract country from destination string
            let components = trip.destination.components(separatedBy: ", ")
            return components.last ?? trip.destination
        })
        
        self.totalExpenses = trips.reduce(0) { total, trip in
            total + trip.totalExpenses
        }
        
        self.upcomingTrips = trips.filter { !$0.isPast && !$0.isActive }.count
        self.pastTrips = trips.filter { $0.isPast }.count
    }
}
