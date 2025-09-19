//
//  TripDetailView.swift
//  Travo
//
//  Created on 2025
//

import SwiftUI
import MapKit

struct TripDetailView: View {
    @ObservedObject var trip: Trip
    @ObservedObject var viewModel: TripViewModel
    @Environment(\.dismiss) private var dismiss
    
    @State private var selectedTab = 0
    @State private var showingAddActivity = false
    @State private var showingAddExpense = false
    @State private var showingAddDocument = false
    @State private var showingEditTrip = false
    @State private var showingEmailImport = false
    @State private var selectedActivity: Activity?
    @State private var mapRegion = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 35.6762, longitude: 139.6503),
        span: MKCoordinateSpan(latitudeDelta: 0.1, longitudeDelta: 0.1)
    )
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    // Header
                    TripHeaderView(trip: trip)
                    
                    // Tab Selection
                    Picker("View", selection: $selectedTab) {
                        Text("Itinerary").tag(0)
                        Text("Map").tag(1)
                        Text("Expenses").tag(2)
                        Text("Documents").tag(3)
                    }
                    .pickerStyle(SegmentedPickerStyle())
                    .padding()
                    
                    // Tab Content
                    switch selectedTab {
                    case 0:
                        ItineraryView(trip: trip, selectedActivity: $selectedActivity)
                    case 1:
                        MapTabView(trip: trip, region: $mapRegion)
                    case 2:
                        ExpensesTabView(trip: trip)
                    case 3:
                        DocumentsTabView(trip: trip)
                    default:
                        EmptyView()
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button {
                            showingAddActivity = true
                        } label: {
                            Label("Add Activity", systemImage: "plus.circle")
                        }
                        
                        Button {
                            showingEmailImport = true
                        } label: {
                            Label("Import from Email", systemImage: "envelope")
                        }
                        
                        Button {
                            showingAddExpense = true
                        } label: {
                            Label("Add Expense", systemImage: "creditcard")
                        }
                        
                        Button {
                            showingAddDocument = true
                        } label: {
                            Label("Add Document", systemImage: "doc.badge.plus")
                        }
                        
                        Divider()
                        
                        Button {
                            showingEditTrip = true
                        } label: {
                            Label("Edit Trip", systemImage: "pencil")
                        }
                        
                        Button(role: .destructive) {
                            viewModel.deleteTrip(trip)
                            dismiss()
                        } label: {
                            Label("Delete Trip", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
            .sheet(isPresented: $showingAddActivity) {
                AddActivityView(trip: trip)
            }
            .sheet(isPresented: $showingEmailImport) {
                EmailImportView(trip: trip)
            }
            .sheet(item: $selectedActivity) { activity in
                ActivityDetailView(activity: activity, trip: trip)
            }
        }
    }
}

// MARK: - Trip Header View
struct TripHeaderView: View {
    @ObservedObject var trip: Trip
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Cover Image
            if let imageData = trip.coverImageData,
               let uiImage = UIImage(data: imageData) {
                Image(uiImage: uiImage)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(height: 200)
                    .clipped()
            } else {
                LinearGradient(
                    colors: [Color.blue, Color.purple],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .frame(height: 200)
            }
            
            // Trip Info
            VStack(alignment: .leading, spacing: 8) {
                Text(trip.name)
                    .font(.largeTitle)
                    .fontWeight(.bold)
                
                HStack {
                    Image(systemName: "location.fill")
                        .foregroundColor(.secondary)
                    Text(trip.destination)
                        .foregroundColor(.secondary)
                }
                
                HStack(spacing: 20) {
                    // Date Range
                    Label(formatDateRange(trip.startDate, trip.endDate), systemImage: "calendar")
                        .font(.subheadline)
                    
                    // Duration
                    Label("\(trip.duration) days", systemImage: "clock")
                        .font(.subheadline)
                }
                .foregroundColor(.secondary)
                
                // Quick Stats
                HStack(spacing: 20) {
                    QuickStat(value: "\(trip.activities.count)", label: "Activities")
                    QuickStat(value: trip.currency + " \(Int(trip.totalExpenses))", label: "Expenses")
                    QuickStat(value: "\(trip.documents.count)", label: "Documents")
                }
                .padding(.top, 8)
            }
            .padding()
        }
    }
    
    private func formatDateRange(_ start: Date, _ end: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"
        let startStr = formatter.string(from: start)
        let endStr = formatter.string(from: end)
        return "\(startStr) - \(endStr)"
    }
}

// MARK: - Quick Stat
struct QuickStat: View {
    let value: String
    let label: String
    
    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.headline)
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(Color(.systemGray6))
        .cornerRadius(8)
    }
}

// MARK: - Itinerary View
struct ItineraryView: View {
    @ObservedObject var trip: Trip
    @Binding var selectedActivity: Activity?
    
    var groupedActivities: [(Date, [Activity])] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: trip.activities.sorted { $0.startTime < $1.startTime }) { activity in
            calendar.startOfDay(for: activity.startTime)
        }
        return grouped.sorted { $0.key < $1.key }.map { ($0.key, $0.value) }
    }
    
    var body: some View {
        LazyVStack(alignment: .leading, spacing: 20) {
            if trip.activities.isEmpty {
                EmptyItineraryView()
                    .padding()
            } else {
                ForEach(groupedActivities, id: \.0) { date, activities in
                    VStack(alignment: .leading, spacing: 12) {
                        // Date Header
                        HStack {
                            Text(formatDate(date))
                                .font(.headline)
                            
                            Text(relativeDateString(date))
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2)
                                .background(Color(.systemGray6))
                                .cornerRadius(4)
                        }
                        .padding(.horizontal)
                        
                        // Activities for this day
                        ForEach(activities) { activity in
                            ActivityRow(activity: activity)
                                .padding(.horizontal)
                                .onTapGesture {
                                    selectedActivity = activity
                                }
                        }
                    }
                }
            }
        }
        .padding(.vertical)
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, MMM d"
        return formatter.string(from: date)
    }
    
    private func relativeDateString(_ date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) {
            return "Today"
        } else if calendar.isDateInTomorrow(date) {
            return "Tomorrow"
        } else if calendar.isDateInYesterday(date) {
            return "Yesterday"
        } else {
            let days = calendar.dateComponents([.day], from: Date(), to: date).day ?? 0
            if days > 0 {
                return "In \(days) days"
            } else {
                return "\(-days) days ago"
            }
        }
    }
}

// MARK: - Activity Row
struct ActivityRow: View {
    @ObservedObject var activity: Activity
    
    var body: some View {
        HStack(spacing: 12) {
            // Time
            VStack {
                Text(formatTime(activity.startTime))
                    .font(.caption)
                    .fontWeight(.medium)
                if let endTime = activity.endTime {
                    Text(formatTime(endTime))
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            .frame(width: 50)
            
            // Activity Icon
            ZStack {
                Circle()
                    .fill(activity.type.color.opacity(0.2))
                    .frame(width: 40, height: 40)
                
                Image(systemName: activity.type.icon)
                    .foregroundColor(activity.type.color)
            }
            
            // Activity Details
            VStack(alignment: .leading, spacing: 4) {
                Text(activity.title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                if !activity.location.isEmpty {
                    HStack(spacing: 4) {
                        Image(systemName: "location")
                            .font(.caption2)
                        Text(activity.location)
                            .font(.caption)
                    }
                    .foregroundColor(.secondary)
                }
                
                if !activity.confirmationNumber.isEmpty {
                    Text("Conf: \(activity.confirmationNumber)")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            // Chevron
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.05), radius: 2, x: 0, y: 1)
    }
    
    private func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }
}

// MARK: - Empty Itinerary View
struct EmptyItineraryView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "calendar.badge.plus")
                .font(.system(size: 50))
                .foregroundColor(.secondary)
            
            Text("No Activities Yet")
                .font(.headline)
            
            Text("Add activities to build your itinerary")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }
}

// MARK: - Map Tab View
struct MapTabView: View {
    @ObservedObject var trip: Trip
    @Binding var region: MKCoordinateRegion
    
    var body: some View {
        VStack {
            if trip.activities.isEmpty {
                EmptyMapView()
            } else {
                Text("Map view would show activity locations here")
                    .foregroundColor(.secondary)
                    .padding()
                // In production, integrate with MapKit to show activity pins
            }
        }
        .frame(minHeight: 400)
    }
}

// MARK: - Empty Map View
struct EmptyMapView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "map")
                .font(.system(size: 50))
                .foregroundColor(.secondary)
            
            Text("No Locations Yet")
                .font(.headline)
            
            Text("Add activities with locations to see them on the map")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.vertical, 40)
    }
}

// MARK: - Expenses Tab View
struct ExpensesTabView: View {
    @ObservedObject var trip: Trip
    
    var expenseSummary: ExpenseSummary {
        ExpenseSummary(expenses: trip.expenses, tripDuration: trip.duration, currency: trip.currency)
    }
    
    var body: some View {
        VStack(spacing: 20) {
            if trip.expenses.isEmpty {
                EmptyExpensesView()
            } else {
                // Summary Card
                VStack(spacing: 12) {
                    HStack {
                        Text("Total Spent")
                            .font(.headline)
                        Spacer()
                        Text(expenseSummary.formattedTotal)
                            .font(.title2)
                            .fontWeight(.bold)
                    }
                    
                    HStack {
                        Text("Daily Average")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Spacer()
                        Text(expenseSummary.formattedDailyAverage)
                            .font(.subheadline)
                            .fontWeight(.medium)
                    }
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(12)
                .padding(.horizontal)
                
                // Expense List
                LazyVStack(spacing: 12) {
                    ForEach(trip.expenses) { expense in
                        ExpenseRow(expense: expense)
                            .padding(.horizontal)
                    }
                }
            }
        }
        .padding(.vertical)
    }
}

// MARK: - Expense Row
struct ExpenseRow: View {
    @ObservedObject var expense: Expense
    
    var body: some View {
        HStack {
            // Category Icon
            ZStack {
                Circle()
                    .fill(expense.category.color.opacity(0.2))
                    .frame(width: 40, height: 40)
                
                Image(systemName: expense.category.icon)
                    .foregroundColor(expense.category.color)
            }
            
            // Expense Details
            VStack(alignment: .leading, spacing: 4) {
                Text(expense.description)
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                Text(expense.splitDescription)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            // Amount
            Text(expense.formattedAmount)
                .font(.subheadline)
                .fontWeight(.semibold)
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.05), radius: 2, x: 0, y: 1)
    }
}

// MARK: - Empty Expenses View
struct EmptyExpensesView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "creditcard")
                .font(.system(size: 50))
                .foregroundColor(.secondary)
            
            Text("No Expenses Yet")
                .font(.headline)
            
            Text("Track your spending to stay on budget")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.vertical, 40)
    }
}

// MARK: - Documents Tab View
struct DocumentsTabView: View {
    @ObservedObject var trip: Trip
    
    var body: some View {
        VStack {
            if trip.documents.isEmpty {
                EmptyDocumentsView()
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(trip.documents) { document in
                        DocumentRow(document: document)
                            .padding(.horizontal)
                    }
                }
                .padding(.vertical)
            }
        }
    }
}

// MARK: - Document Row
struct DocumentRow: View {
    @ObservedObject var document: Document
    
    var body: some View {
        HStack {
            // Document Icon
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(document.type.color.opacity(0.2))
                    .frame(width: 40, height: 40)
                
                Image(systemName: document.type.icon)
                    .foregroundColor(document.type.color)
            }
            
            // Document Details
            VStack(alignment: .leading, spacing: 4) {
                Text(document.name)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .lineLimit(1)
                
                HStack(spacing: 8) {
                    Text(document.type.rawValue)
                        .font(.caption)
                    
                    Text("•")
                        .font(.caption)
                    
                    Text(document.fileSizeString)
                        .font(.caption)
                }
                .foregroundColor(.secondary)
            }
            
            Spacer()
            
            // Action Button
            Button {
                // Share or preview document
            } label: {
                Image(systemName: "square.and.arrow.up")
                    .foregroundColor(.accentColor)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.05), radius: 2, x: 0, y: 1)
    }
}

// MARK: - Empty Documents View
struct EmptyDocumentsView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "doc")
                .font(.system(size: 50))
                .foregroundColor(.secondary)
            
            Text("No Documents Yet")
                .font(.headline)
            
            Text("Store boarding passes, confirmations, and more")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.vertical, 40)
    }
}

// MARK: - Preview
struct TripDetailView_Previews: PreviewProvider {
    static var previews: some View {
        TripDetailView(trip: Trip.sampleTrip, viewModel: TripViewModel())
    }
}
