//
//  TripListView.swift
//  Travo
//
//  Created on 2025
//

import SwiftUI

struct TripListView: View {
    @StateObject private var viewModel = TripViewModel()
    @State private var showingCreateTrip = false
    @State private var selectedTrip: Trip?
    @State private var showingSettings = false
    @State private var showingSearch = false
    
    var body: some View {
        NavigationStack {
            ZStack {
                if viewModel.trips.isEmpty {
                    EmptyStateView()
                } else {
                    TripListContent(viewModel: viewModel, selectedTrip: $selectedTrip)
                }
            }
            .navigationTitle("My Trips")
            .searchable(text: $viewModel.searchText, prompt: "Search trips...")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Menu {
                        Picker("Sort by", selection: $viewModel.sortOption) {
                            ForEach(TripViewModel.SortOption.allCases, id: \.self) { option in
                                Label(option.rawValue, systemImage: option.icon)
                                    .tag(option)
                            }
                        }
                        
                        Divider()
                        
                        Picker("Filter", selection: $viewModel.filterOption) {
                            ForEach(TripViewModel.FilterOption.allCases, id: \.self) { option in
                                Label(option.rawValue, systemImage: option.icon)
                                    .tag(option)
                            }
                        }
                    } label: {
                        Image(systemName: "line.3.horizontal.decrease.circle")
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showingCreateTrip = true }) {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingCreateTrip) {
                CreateTripView(viewModel: viewModel)
            }
            .sheet(item: $selectedTrip) { trip in
                TripDetailView(trip: trip, viewModel: viewModel)
            }
            .overlay(alignment: .bottom) {
                if let activeTrip = viewModel.activeTrip {
                    ActiveTripBanner(trip: activeTrip)
                        .onTapGesture {
                            selectedTrip = activeTrip
                        }
                }
            }
        }
    }
}

// MARK: - Trip List Content
struct TripListContent: View {
    @ObservedObject var viewModel: TripViewModel
    @Binding var selectedTrip: Trip?
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Statistics Card
                if viewModel.trips.count > 2 {
                    StatisticsCard(statistics: viewModel.statistics)
                        .padding(.horizontal)
                }
                
                // Upcoming Trips Section
                if !viewModel.upcomingTrips.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Upcoming Adventures")
                            .font(.headline)
                            .padding(.horizontal)
                        
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 16) {
                                ForEach(viewModel.upcomingTrips) { trip in
                                    CompactTripCard(trip: trip)
                                        .onTapGesture {
                                            selectedTrip = trip
                                        }
                                }
                            }
                            .padding(.horizontal)
                        }
                    }
                }
                
                // All Trips Section
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("All Trips")
                            .font(.headline)
                        Spacer()
                        Text("\(viewModel.filteredTrips.count)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.secondary.opacity(0.1))
                            .clipShape(Capsule())
                    }
                    .padding(.horizontal)
                    
                    LazyVStack(spacing: 12) {
                        ForEach(viewModel.filteredTrips) { trip in
                            TripCard(trip: trip)
                                .onTapGesture {
                                    selectedTrip = trip
                                }
                                .contextMenu {
                                    TripContextMenu(trip: trip, viewModel: viewModel)
                                }
                        }
                    }
                    .padding(.horizontal)
                }
            }
            .padding(.vertical)
        }
    }
}

// MARK: - Trip Card
struct TripCard: View {
    let trip: Trip
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Cover Image or Gradient
            ZStack(alignment: .bottomLeading) {
                if let imageData = trip.coverImageData,
                   let uiImage = UIImage(data: imageData) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(height: 180)
                        .clipped()
                } else {
                    LinearGradient(
                        colors: [Color.blue, Color.purple],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .frame(height: 180)
                }
                
                // Overlay with trip name
                LinearGradient(
                    colors: [Color.clear, Color.black.opacity(0.7)],
                    startPoint: .center,
                    endPoint: .bottom
                )
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(trip.name)
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                    
                    HStack {
                        Image(systemName: "location.fill")
                            .font(.caption)
                        Text(trip.destination)
                            .font(.subheadline)
                    }
                    .foregroundColor(.white.opacity(0.9))
                }
                .padding()
            }
            .cornerRadius(16)
            
            // Trip Details
            VStack(alignment: .leading, spacing: 8) {
                // Date Range
                HStack {
                    Image(systemName: "calendar")
                        .foregroundColor(.secondary)
                        .font(.caption)
                    Text(formatDateRange(trip.startDate, trip.endDate))
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    Spacer()
                    
                    // Trip Status Badge
                    TripStatusBadge(trip: trip)
                }
                
                // Trip Stats
                HStack(spacing: 16) {
                    TripStatItem(
                        icon: "clock",
                        value: "\(trip.duration) days"
                    )
                    
                    if !trip.activities.isEmpty {
                        TripStatItem(
                            icon: "mappin.circle",
                            value: "\(trip.activities.count) activities"
                        )
                    }
                    
                    if !trip.expenses.isEmpty {
                        TripStatItem(
                            icon: "creditcard",
                            value: trip.expenses.first?.currency ?? "USD" + " \(Int(trip.totalExpenses))"
                        )
                    }
                }
                .font(.caption)
            }
            .padding(.horizontal, 4)
        }
        .background(Color(.systemBackground))
        .cornerRadius(20)
        .shadow(color: Color.black.opacity(0.1), radius: 10, x: 0, y: 5)
    }
    
    private func formatDateRange(_ start: Date, _ end: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"
        let startStr = formatter.string(from: start)
        
        if Calendar.current.isDate(start, equalTo: end, toGranularity: .year) {
            let endStr = formatter.string(from: end)
            let yearFormatter = DateFormatter()
            yearFormatter.dateFormat = "yyyy"
            return "\(startStr) - \(endStr), \(yearFormatter.string(from: start))"
        } else {
            formatter.dateFormat = "MMM d, yyyy"
            return "\(formatter.string(from: start)) - \(formatter.string(from: end))"
        }
    }
}

// MARK: - Compact Trip Card
struct CompactTripCard: View {
    let trip: Trip
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Cover Image
            ZStack(alignment: .topTrailing) {
                if let imageData = trip.coverImageData,
                   let uiImage = UIImage(data: imageData) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: 160, height: 120)
                        .clipped()
                } else {
                    LinearGradient(
                        colors: [Color.blue.opacity(0.6), Color.purple.opacity(0.6)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .frame(width: 160, height: 120)
                }
                
                // Days until badge
                if let daysUntil = trip.daysUntilTrip {
                    Text("\(daysUntil)d")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.black.opacity(0.6))
                        .clipShape(Capsule())
                        .padding(8)
                }
            }
            .cornerRadius(12)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(trip.name)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .lineLimit(1)
                
                Text(trip.destination)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                
                Text(formatDate(trip.startDate))
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            .frame(width: 160, alignment: .leading)
        }
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d, yyyy"
        return formatter.string(from: date)
    }
}

// MARK: - Trip Status Badge
struct TripStatusBadge: View {
    let trip: Trip
    
    var body: some View {
        Group {
            if trip.isActive {
                Label("Active", systemImage: "airplane.departure")
                    .font(.caption)
                    .foregroundColor(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.green)
                    .clipShape(Capsule())
            } else if trip.isPast {
                Label("Past", systemImage: "clock.arrow.circlepath")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.secondary.opacity(0.2))
                    .clipShape(Capsule())
            } else if let daysUntil = trip.daysUntilTrip, daysUntil <= 7 {
                Label("\(daysUntil) days", systemImage: "calendar.badge.clock")
                    .font(.caption)
                    .foregroundColor(.orange)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.orange.opacity(0.2))
                    .clipShape(Capsule())
            }
        }
    }
}

// MARK: - Trip Stat Item
struct TripStatItem: View {
    let icon: String
    let value: String
    
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .foregroundColor(.secondary)
            Text(value)
                .foregroundColor(.primary)
        }
    }
}

// MARK: - Active Trip Banner
struct ActiveTripBanner: View {
    let trip: Trip
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Currently in")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.8))
                Text(trip.destination)
                    .font(.headline)
                    .foregroundColor(.white)
            }
            
            Spacer()
            
            Image(systemName: "airplane")
                .font(.title2)
                .foregroundColor(.white)
        }
        .padding()
        .background(
            LinearGradient(
                colors: [Color.green, Color.teal],
                startPoint: .leading,
                endPoint: .trailing
            )
        )
        .cornerRadius(16)
        .padding()
        .shadow(radius: 10)
    }
}

// MARK: - Statistics Card
struct StatisticsCard: View {
    let statistics: TripStatistics
    
    var body: some View {
        VStack(spacing: 16) {
            Text("Travel Statistics")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            HStack(spacing: 20) {
                StatItem(
                    title: "Countries",
                    value: "\(statistics.visitedCountries.count)",
                    icon: "globe"
                )
                
                StatItem(
                    title: "Total Days",
                    value: "\(statistics.totalDays)",
                    icon: "calendar"
                )
                
                StatItem(
                    title: "Trips",
                    value: "\(statistics.totalTrips)",
                    icon: "airplane"
                )
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(16)
    }
    
    struct StatItem: View {
        let title: String
        let value: String
        let icon: String
        
        var body: some View {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(.accentColor)
                
                Text(value)
                    .font(.title3)
                    .fontWeight(.bold)
                
                Text(title)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity)
        }
    }
}

// MARK: - Trip Context Menu
struct TripContextMenu: View {
    let trip: Trip
    let viewModel: TripViewModel
    
    var body: some View {
        Group {
            Button {
                viewModel.duplicateTrip(trip)
            } label: {
                Label("Duplicate", systemImage: "doc.on.doc")
            }
            
            Button {
                if let url = viewModel.exportTrip(trip) {
                    // Share the exported file
                    let activityController = UIActivityViewController(
                        activityItems: [url],
                        applicationActivities: nil
                    )
                    
                    if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
                       let rootViewController = windowScene.windows.first?.rootViewController {
                        rootViewController.present(activityController, animated: true)
                    }
                }
            } label: {
                Label("Export", systemImage: "square.and.arrow.up")
            }
            
            Divider()
            
            Button(role: .destructive) {
                viewModel.deleteTrip(trip)
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
    }
}

// MARK: - Empty State View
struct EmptyStateView: View {
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "airplane.circle")
                .font(.system(size: 80))
                .foregroundColor(.secondary)
            
            Text("No Trips Yet")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("Start planning your next adventure")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
    }
}

// MARK: - Preview
struct TripListView_Previews: PreviewProvider {
    static var previews: some View {
        TripListView()
    }
}
