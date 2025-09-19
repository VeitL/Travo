//
//  AITravelAssistant.swift
//  Travo
//
//  Created on 2025
//  AI-Powered Travel Assistant with Smart Suggestions
//

import Foundation
import CoreML
import NaturalLanguage
import CoreLocation

// MARK: - AI Travel Assistant
@MainActor
class AITravelAssistant: ObservableObject {
    @Published var suggestions: [TravelSuggestion] = []
    @Published var insights: [TravelInsight] = []
    @Published var isAnalyzing = false
    @Published var chatMessages: [ChatMessage] = []
    
    private let sentimentAnalyzer = NLTagger(tagSchemes: [.sentimentScore])
    private let languageRecognizer = NLLanguageRecognizer()
    
    // MARK: - Smart Suggestions
    func generateSuggestions(for trip: Trip) async {
        isAnalyzing = true
        var newSuggestions: [TravelSuggestion] = []
        
        // Analyze trip pattern
        let tripAnalysis = analyzeTrip(trip)
        
        // Generate activity suggestions
        if trip.activities.isEmpty {
            newSuggestions.append(TravelSuggestion(
                type: .activity,
                title: "Add Your Flight",
                description: "Start by adding your flight details to build your itinerary",
                priority: .high,
                action: .addActivity(type: .flight)
            ))
        }
        
        // Check for missing hotel bookings
        if !hasHotelBooking(in: trip) && trip.duration > 1 {
            newSuggestions.append(TravelSuggestion(
                type: .accommodation,
                title: "Book Accommodation",
                description: "You'll need a place to stay for \(trip.duration) nights",
                priority: .high,
                action: .addActivity(type: .hotel)
            ))
        }
        
        // Suggest activities based on destination
        let destinationActivities = await suggestDestinationActivities(for: trip.destination)
        newSuggestions.append(contentsOf: destinationActivities)
        
        // Weather-based suggestions
        if let weatherSuggestions = await generateWeatherSuggestions(for: trip) {
            newSuggestions.append(contentsOf: weatherSuggestions)
        }
        
        // Packing suggestions
        let packingSuggestions = generatePackingSuggestions(for: trip)
        newSuggestions.append(contentsOf: packingSuggestions)
        
        // Budget suggestions
        if trip.expenses.isEmpty {
            newSuggestions.append(TravelSuggestion(
                type: .budget,
                title: "Set a Budget",
                description: "Track your expenses to stay within budget",
                priority: .medium,
                action: .setBudget
            ))
        }
        
        // Document reminders
        let documentSuggestions = generateDocumentReminders(for: trip)
        newSuggestions.append(contentsOf: documentSuggestions)
        
        await MainActor.run {
            self.suggestions = newSuggestions.sorted { $0.priority.rawValue > $1.priority.rawValue }
            self.isAnalyzing = false
        }
    }
    
    // MARK: - Travel Insights
    func generateInsights(for trips: [Trip]) {
        var newInsights: [TravelInsight] = []
        
        // Travel frequency
        let travelFrequency = calculateTravelFrequency(trips)
        newInsights.append(TravelInsight(
            type: .statistic,
            title: "Travel Frequency",
            value: "\(travelFrequency.tripsPerYear) trips/year",
            description: "You travel \(travelFrequency.description)",
            trend: travelFrequency.trend
        ))
        
        // Favorite destinations
        if let favoriteDestination = findFavoriteDestination(from: trips) {
            newInsights.append(TravelInsight(
                type: .pattern,
                title: "Favorite Destination",
                value: favoriteDestination.destination,
                description: "You've visited \(favoriteDestination.count) times",
                trend: .stable
            ))
        }
        
        // Average trip duration
        let avgDuration = calculateAverageTripDuration(trips)
        newInsights.append(TravelInsight(
            type: .statistic,
            title: "Average Trip Length",
            value: "\(avgDuration) days",
            description: "Your typical trip duration",
            trend: .stable
        ))
        
        // Spending patterns
        let spendingPattern = analyzeSpendingPattern(from: trips)
        newInsights.append(TravelInsight(
            type: .budget,
            title: "Average Spending",
            value: "$\(spendingPattern.average)",
            description: spendingPattern.description,
            trend: spendingPattern.trend
        ))
        
        // Travel style
        let travelStyle = detectTravelStyle(from: trips)
        newInsights.append(TravelInsight(
            type: .pattern,
            title: "Travel Style",
            value: travelStyle.name,
            description: travelStyle.description,
            trend: .stable
        ))
        
        self.insights = newInsights
    }
    
    // MARK: - Chat Assistant
    func processMessage(_ message: String, for trip: Trip?) async {
        let userMessage = ChatMessage(
            id: UUID(),
            content: message,
            isUser: true,
            timestamp: Date()
        )
        chatMessages.append(userMessage)
        
        // Process with NLP
        let intent = detectIntent(from: message)
        let response = await generateResponse(for: intent, trip: trip, message: message)
        
        let assistantMessage = ChatMessage(
            id: UUID(),
            content: response,
            isUser: false,
            timestamp: Date()
        )
        chatMessages.append(assistantMessage)
    }
    
    private func detectIntent(from message: String) -> ChatIntent {
        let lowercased = message.lowercased()
        
        if lowercased.contains("weather") {
            return .weather
        } else if lowercased.contains("suggest") || lowercased.contains("recommend") {
            return .recommendation
        } else if lowercased.contains("pack") || lowercased.contains("bring") {
            return .packing
        } else if lowercased.contains("budget") || lowercased.contains("cost") || lowercased.contains("expensive") {
            return .budget
        } else if lowercased.contains("document") || lowercased.contains("passport") || lowercased.contains("visa") {
            return .documents
        } else if lowercased.contains("flight") || lowercased.contains("delay") {
            return .flightStatus
        } else if lowercased.contains("where") || lowercased.contains("what") || lowercased.contains("when") {
            return .question
        } else {
            return .general
        }
    }
    
    private func generateResponse(for intent: ChatIntent, trip: Trip?, message: String) async -> String {
        switch intent {
        case .weather:
            return await getWeatherResponse(for: trip)
        case .recommendation:
            return getRecommendationResponse(for: trip)
        case .packing:
            return getPackingResponse(for: trip)
        case .budget:
            return getBudgetResponse(for: trip)
        case .documents:
            return getDocumentResponse(for: trip)
        case .flightStatus:
            return await getFlightStatusResponse(for: trip)
        case .question:
            return getQuestionResponse(for: message, trip: trip)
        case .general:
            return getGeneralResponse()
        }
    }
    
    // MARK: - Helper Methods
    private func analyzeTrip(_ trip: Trip) -> TripAnalysis {
        return TripAnalysis(
            hasFlights: trip.activities.contains { $0.type == .flight },
            hasAccommodation: trip.activities.contains { $0.type == .hotel },
            hasActivities: trip.activities.contains { ![.flight, .hotel].contains($0.type) },
            daysCovered: Set(trip.activities.map { Calendar.current.startOfDay(for: $0.startTime) }).count,
            totalDays: trip.duration
        )
    }
    
    private func hasHotelBooking(in trip: Trip) -> Bool {
        return trip.activities.contains { $0.type == .hotel }
    }
    
    private func suggestDestinationActivities(for destination: String) async -> [TravelSuggestion] {
        // In production, this would call an API or use a local database
        let popularActivities = getPopularActivities(for: destination)
        
        return popularActivities.map { activity in
            TravelSuggestion(
                type: .activity,
                title: activity.name,
                description: activity.description,
                priority: .medium,
                action: .explore(url: activity.url)
            )
        }
    }
    
    private func generateWeatherSuggestions(for trip: Trip) async -> [TravelSuggestion]? {
        // Mock weather data - in production, use real weather API
        let weatherForecast = MockWeatherForecast(
            temperature: 25,
            condition: "Partly Cloudy",
            rainChance: 30
        )
        
        var suggestions: [TravelSuggestion] = []
        
        if weatherForecast.rainChance > 50 {
            suggestions.append(TravelSuggestion(
                type: .weather,
                title: "Pack an Umbrella",
                description: "\(weatherForecast.rainChance)% chance of rain during your trip",
                priority: .medium,
                action: .addToPackingList(item: "Umbrella")
            ))
        }
        
        if weatherForecast.temperature > 30 {
            suggestions.append(TravelSuggestion(
                type: .weather,
                title: "Hot Weather Expected",
                description: "Pack sunscreen and light clothing",
                priority: .medium,
                action: .addToPackingList(item: "Sunscreen")
            ))
        } else if weatherForecast.temperature < 10 {
            suggestions.append(TravelSuggestion(
                type: .weather,
                title: "Cold Weather Expected",
                description: "Pack warm clothes and layers",
                priority: .medium,
                action: .addToPackingList(item: "Warm jacket")
            ))
        }
        
        return suggestions
    }
    
    private func generatePackingSuggestions(for trip: Trip) -> [TravelSuggestion] {
        var suggestions: [TravelSuggestion] = []
        
        // Essential items
        let essentials = [
            "Passport/ID",
            "Travel insurance",
            "Phone charger",
            "Medications",
            "Travel adapter"
        ]
        
        suggestions.append(TravelSuggestion(
            type: .packing,
            title: "Packing Essentials",
            description: "Don't forget these important items",
            priority: .high,
            action: .showPackingList(items: essentials)
        ))
        
        // Activity-based suggestions
        if trip.activities.contains(where: { $0.type == .flight }) {
            suggestions.append(TravelSuggestion(
                type: .packing,
                title: "Flight Essentials",
                description: "Neck pillow, headphones, snacks",
                priority: .medium,
                action: .addToPackingList(item: "Neck pillow")
            ))
        }
        
        return suggestions
    }
    
    private func generateDocumentReminders(for trip: Trip) -> [TravelSuggestion] {
        var suggestions: [TravelSuggestion] = []
        
        // Check for international travel
        if isInternationalTrip(trip) {
            suggestions.append(TravelSuggestion(
                type: .documents,
                title: "Check Passport Validity",
                description: "Ensure your passport is valid for at least 6 months",
                priority: .high,
                action: .checkDocument(type: "Passport")
            ))
            
            suggestions.append(TravelSuggestion(
                type: .documents,
                title: "Visa Requirements",
                description: "Check if you need a visa for \(trip.destination)",
                priority: .high,
                action: .checkVisa(destination: trip.destination)
            ))
        }
        
        return suggestions
    }
    
    private func isInternationalTrip(_ trip: Trip) -> Bool {
        // Simple check - in production, use proper country detection
        let internationalKeywords = ["International", "Airport", "Abroad"]
        return internationalKeywords.contains { trip.destination.contains($0) }
    }
    
    // MARK: - Analytics Methods
    private func calculateTravelFrequency(_ trips: [Trip]) -> (tripsPerYear: Int, description: String, trend: TrendDirection) {
        let currentYear = Calendar.current.component(.year, from: Date())
        let thisYearTrips = trips.filter { Calendar.current.component(.year, from: $0.startDate) == currentYear }.count
        let lastYearTrips = trips.filter { Calendar.current.component(.year, from: $0.startDate) == currentYear - 1 }.count
        
        let trend: TrendDirection = thisYearTrips > lastYearTrips ? .up : (thisYearTrips < lastYearTrips ? .down : .stable)
        let description = thisYearTrips > 6 ? "frequently" : (thisYearTrips > 3 ? "regularly" : "occasionally")
        
        return (thisYearTrips, description, trend)
    }
    
    private func findFavoriteDestination(from trips: [Trip]) -> (destination: String, count: Int)? {
        var destinationCounts: [String: Int] = [:]
        
        for trip in trips {
            destinationCounts[trip.destination, default: 0] += 1
        }
        
        return destinationCounts.max(by: { $0.value < $1.value }).map { ($0.key, $0.value) }
    }
    
    private func calculateAverageTripDuration(_ trips: [Trip]) -> Int {
        guard !trips.isEmpty else { return 0 }
        let totalDays = trips.reduce(0) { $0 + $1.duration }
        return totalDays / trips.count
    }
    
    private func analyzeSpendingPattern(from trips: [Trip]) -> (average: Int, description: String, trend: TrendDirection) {
        guard !trips.isEmpty else { return (0, "No spending data", .stable) }
        
        let totalSpending = trips.reduce(0.0) { $0 + $1.totalExpenses }
        let average = Int(totalSpending / Double(trips.count))
        
        let description = average > 5000 ? "Luxury traveler" : (average > 2000 ? "Comfortable spender" : "Budget conscious")
        
        return (average, description, .stable)
    }
    
    private func detectTravelStyle(from trips: [Trip]) -> (name: String, description: String) {
        // Analyze trip patterns
        let avgDuration = calculateAverageTripDuration(trips)
        let soloTrips = trips.filter { $0.collaboratorEmails.isEmpty }.count
        let groupTrips = trips.count - soloTrips
        
        if avgDuration <= 3 {
            return ("Weekend Explorer", "You prefer short getaways")
        } else if avgDuration > 14 {
            return ("Extended Traveler", "You enjoy long, immersive trips")
        } else if soloTrips > groupTrips {
            return ("Solo Adventurer", "You love traveling independently")
        } else {
            return ("Social Explorer", "You enjoy traveling with others")
        }
    }
    
    // MARK: - Chat Response Generators
    private func getWeatherResponse(for trip: Trip?) async -> String {
        guard let trip = trip else {
            return "Please select a trip to check the weather forecast."
        }
        
        return "The weather in \(trip.destination) is expected to be pleasant during your trip. Temperatures will range from 20-25°C with partly cloudy skies. Don't forget to pack sunscreen!"
    }
    
    private func getRecommendationResponse(for trip: Trip?) -> String {
        guard let trip = trip else {
            return "I'd be happy to make recommendations! Please select a trip first."
        }
        
        return "Based on your trip to \(trip.destination), I recommend visiting the local markets in the morning, trying the famous local cuisine for lunch, and watching the sunset from a scenic viewpoint. Would you like specific recommendations for any of these?"
    }
    
    private func getPackingResponse(for trip: Trip?) -> String {
        guard let trip = trip else {
            return "I can help with packing! How long is your trip and what's the destination?"
        }
        
        return "For your \(trip.duration)-day trip to \(trip.destination), here's what you should pack:\n\n• \(trip.duration + 1) sets of clothes\n• Toiletries\n• Phone charger & adapter\n• Passport/ID\n• Any medications\n• Comfortable walking shoes\n• Camera\n\nWould you like a more detailed list?"
    }
    
    private func getBudgetResponse(for trip: Trip?) -> String {
        guard let trip = trip else {
            return "I can help you plan your budget. What's your destination and trip duration?"
        }
        
        if trip.totalExpenses > 0 {
            return "You've spent \(trip.currency) \(Int(trip.totalExpenses)) so far on this trip. Your biggest expense category is flights. Consider setting a daily budget to track spending better."
        } else {
            return "You haven't tracked any expenses yet. I recommend setting a budget of about $100-150 per day for \(trip.destination), depending on your travel style."
        }
    }
    
    private func getDocumentResponse(for trip: Trip?) -> String {
        guard let trip = trip else {
            return "I can help you with travel documents. Where are you planning to travel?"
        }
        
        return "For your trip to \(trip.destination), make sure you have:\n\n• Valid passport (check expiry date)\n• Travel insurance documents\n• Hotel confirmations\n• Flight tickets\n• Emergency contact information\n\nWould you like me to create a document checklist for you?"
    }
    
    private func getFlightStatusResponse(for trip: Trip?) async -> String {
        guard let trip = trip,
              let flight = trip.activities.first(where: { $0.type == .flight }) else {
            return "I don't see any flight bookings in your trip. Would you like to add one?"
        }
        
        return "Your flight \(flight.flightNumber ?? "to \(flight.arrivalAirport ?? trip.destination)") is currently on time. Departure is scheduled for \(flight.startTime.formatted()). I'll notify you of any changes."
    }
    
    private func getQuestionResponse(for message: String, trip: Trip?) -> String {
        let lowercased = message.lowercased()
        
        if lowercased.contains("where") {
            if let trip = trip {
                return "You're traveling to \(trip.destination). It's a wonderful destination!"
            }
            return "Where would you like to go? I can help you plan your trip."
        } else if lowercased.contains("when") {
            if let trip = trip {
                return "Your trip is scheduled from \(trip.startDate.formatted()) to \(trip.endDate.formatted())."
            }
            return "When are you planning to travel?"
        } else if lowercased.contains("what") {
            return "I can help you with trip planning, packing lists, weather forecasts, budget tracking, and activity recommendations. What would you like to know?"
        }
        
        return "I'm here to help with your travel planning! Ask me anything about your trip."
    }
    
    private func getGeneralResponse() -> String {
        let responses = [
            "I'm here to help make your trip amazing! What would you like to know?",
            "Feel free to ask me about weather, packing, activities, or anything else related to your trip!",
            "How can I assist you with your travel plans today?",
            "I'm your AI travel assistant. Ask me anything!"
        ]
        return responses.randomElement() ?? responses[0]
    }
    
    private func getPopularActivities(for destination: String) -> [PopularActivity] {
        // Mock data - in production, use real API or database
        return [
            PopularActivity(
                name: "City Walking Tour",
                description: "Explore the historic downtown area",
                url: "https://example.com/tour"
            ),
            PopularActivity(
                name: "Local Food Market",
                description: "Taste authentic local cuisine",
                url: "https://example.com/market"
            ),
            PopularActivity(
                name: "Museum Visit",
                description: "Discover art and history",
                url: "https://example.com/museum"
            )
        ]
    }
}

// MARK: - Models
struct TravelSuggestion: Identifiable {
    let id = UUID()
    let type: SuggestionType
    let title: String
    let description: String
    let priority: Priority
    let action: SuggestionAction
    
    enum SuggestionType {
        case activity, accommodation, transport, food, weather, packing, documents, budget
    }
    
    enum Priority: Int {
        case low = 1, medium = 2, high = 3, urgent = 4
    }
    
    enum SuggestionAction {
        case addActivity(type: ActivityType)
        case explore(url: String)
        case setBudget
        case addToPackingList(item: String)
        case showPackingList(items: [String])
        case checkDocument(type: String)
        case checkVisa(destination: String)
    }
}

struct TravelInsight: Identifiable {
    let id = UUID()
    let type: InsightType
    let title: String
    let value: String
    let description: String
    let trend: TrendDirection
    
    enum InsightType {
        case statistic, pattern, budget, recommendation
    }
}

enum TrendDirection {
    case up, down, stable
}

struct ChatMessage: Identifiable {
    let id: UUID
    let content: String
    let isUser: Bool
    let timestamp: Date
}

enum ChatIntent {
    case weather, recommendation, packing, budget, documents, flightStatus, question, general
}

struct TripAnalysis {
    let hasFlights: Bool
    let hasAccommodation: Bool
    let hasActivities: Bool
    let daysCovered: Int
    let totalDays: Int
}

struct MockWeatherForecast {
    let temperature: Int
    let condition: String
    let rainChance: Int
}

struct PopularActivity {
    let name: String
    let description: String
    let url: String
}

// MARK: - AI Assistant View
struct AIAssistantView: View {
    @StateObject private var assistant = AITravelAssistant()
    @ObservedObject var trip: Trip
    @State private var messageText = ""
    @FocusState private var isInputFocused: Bool
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Chat Messages
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 12) {
                            ForEach(assistant.chatMessages) { message in
                                ChatBubble(message: message)
                                    .id(message.id)
                            }
                        }
                        .padding()
                    }
                    .onChange(of: assistant.chatMessages.count) { _ in
                        withAnimation {
                            proxy.scrollTo(assistant.chatMessages.last?.id)
                        }
                    }
                }
                
                Divider()
                
                // Input Field
                HStack(spacing: 12) {
                    TextField("Ask me anything...", text: $messageText)
                        .textFieldStyle(.roundedBorder)
                        .focused($isInputFocused)
                        .onSubmit {
                            sendMessage()
                        }
                    
                    Button(action: sendMessage) {
                        Image(systemName: "paperplane.fill")
                            .foregroundColor(.white)
                            .frame(width: 36, height: 36)
                            .background(Circle().fill(Color.accentColor))
                    }
                    .disabled(messageText.isEmpty)
                }
                .padding()
            }
            .navigationTitle("Travel Assistant")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button {
                            Task {
                                await assistant.generateSuggestions(for: trip)
                            }
                        } label: {
                            Label("Get Suggestions", systemImage: "lightbulb")
                        }
                        
                        Button {
                            showInsights()
                        } label: {
                            Label("Travel Insights", systemImage: "chart.bar")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
        }
        .onAppear {
            startConversation()
        }
    }
    
    private func sendMessage() {
        let message = messageText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !message.isEmpty else { return }
        
        Task {
            await assistant.processMessage(message, for: trip)
        }
        
        messageText = ""
    }
    
    private func startConversation() {
        if assistant.chatMessages.isEmpty {
            let welcomeMessage = ChatMessage(
                id: UUID(),
                content: "Hello! I'm your AI travel assistant. I can help you with:\n\n• Activity recommendations\n• Packing lists\n• Weather forecasts\n• Budget planning\n• Document reminders\n\nWhat would you like to know about your trip to \(trip.destination)?",
                isUser: false,
                timestamp: Date()
            )
            assistant.chatMessages.append(welcomeMessage)
        }
    }
    
    private func showInsights() {
        // Show insights sheet
    }
}

struct ChatBubble: View {
    let message: ChatMessage
    
    var body: some View {
        HStack {
            if message.isUser { Spacer() }
            
            VStack(alignment: message.isUser ? .trailing : .leading, spacing: 4) {
                Text(message.content)
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(message.isUser ? Color.accentColor : Color(.systemGray5))
                    )
                    .foregroundColor(message.isUser ? .white : .primary)
                
                Text(message.timestamp.formatted(date: .omitted, time: .shortened))
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            
            if !message.isUser { Spacer() }
        }
    }
}
