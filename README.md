# Travo - iOS Travel Planning App

## Overview
Travo is a comprehensive travel planning iOS app inspired by Tripsy, designed to help users manage their trips, itineraries, and travel documents efficiently. The app provides powerful features for organizing travel information, parsing booking emails, tracking expenses, and collaborating with travel companions.

## Features

### Core Features (Implemented)
- ✅ **Trip Management**: Create and organize multiple trips with cover images
- ✅ **Activity Planning**: Add various types of activities (flights, hotels, restaurants, etc.)
- ✅ **Email Parsing**: Import booking details from confirmation emails
- ✅ **Expense Tracking**: Track spending in multiple currencies
- ✅ **Document Storage**: Store boarding passes, confirmations, and travel documents
- ✅ **Smart Itinerary**: Day-by-day activity scheduling with time management
- ✅ **Trip Statistics**: View travel insights and statistics
- ✅ **Data Persistence**: Local storage using UserDefaults (ready for Core Data)

### Upcoming Features
- 🔄 Map Integration with activity pins
- 🔄 Weather forecasts for destinations
- 🔄 Real-time flight status updates
- 🔄 Calendar synchronization
- 🔄 Trip sharing and collaboration
- 🔄 CloudKit sync
- 🔄 Home screen widgets
- 🔄 Push notifications

## Project Structure

```
Travo/
├── Models/                   # Data models
│   ├── Trip.swift           # Main trip model
│   ├── Activity.swift       # Activity/booking model
│   ├── Document.swift       # Document model
│   └── Expense.swift        # Expense tracking model
│
├── Views/                    # SwiftUI Views
│   ├── Trips/
│   │   ├── TripListView.swift      # Main trips list
│   │   ├── TripDetailView.swift    # Trip details and itinerary
│   │   └── CreateTripView.swift    # Create new trip
│   │
│   └── Activities/
│       ├── AddActivityView.swift    # Add new activity
│       └── EmailImportView.swift    # Import from email
│
├── ViewModels/              # Business logic
│   ├── TripViewModel.swift         # Trip management
│   └── EmailParserViewModel.swift  # Email parsing logic
│
├── ContentView.swift        # Main content view
└── TravoApp.swift          # App entry point
```

## Getting Started

### Requirements
- iOS 17.0+
- Xcode 15.0+
- Swift 5.9+

### Installation
1. Open the project in Xcode
2. Select your development team in project settings
3. Build and run on simulator or device

### First Launch
The app will create a sample trip on first launch to demonstrate functionality. You can delete this and create your own trips.

## Usage Guide

### Creating a Trip
1. Tap the "+" button in the navigation bar
2. Enter trip details (name, destination, dates)
3. Optionally add a cover image
4. Select currency and timezone
5. Tap "Create"

### Adding Activities
1. Open a trip
2. Tap the menu button (•••) and select "Add Activity"
3. Choose activity type (Flight, Hotel, Restaurant, etc.)
4. Fill in relevant details
5. Tap "Add"

### Importing from Email
1. Open a trip
2. Tap the menu button and select "Import from Email"
3. Paste your booking confirmation email
4. Tap "Parse Email"
5. Review extracted information
6. Select bookings to add
7. Tap "Add to Trip"

### Supported Email Formats
- Flight confirmations (major airlines)
- Hotel reservations (Booking.com, Hotels.com, etc.)
- Car rental confirmations
- Restaurant reservations (OpenTable, etc.)

## Architecture

### MVVM Pattern
The app follows the Model-View-ViewModel (MVVM) architecture:
- **Models**: Define data structures
- **Views**: SwiftUI views for UI
- **ViewModels**: Handle business logic and data management

### Data Persistence
Currently using UserDefaults with JSON encoding. The architecture is ready for Core Data migration when needed.

### Email Parsing Strategy
- Natural Language Processing for unstructured data
- Regular expressions for structured patterns
- Extensible parser for new booking types

## Customization

### Adding New Activity Types
1. Add case to `ActivityType` enum in `Activity.swift`
2. Define icon and color properties
3. Add specific fields if needed
4. Update `AddActivityView` with type-specific sections

### Extending Email Parser
1. Add patterns to `EmailParserViewModel`
2. Create new parsing method for booking type
3. Update `detectBookingType` method
4. Add conversion logic in `convertToActivity`

## Testing

### Manual Testing Checklist
- [ ] Create new trip
- [ ] Add activities manually
- [ ] Import from email
- [ ] Edit trip details
- [ ] Delete activities
- [ ] Track expenses
- [ ] Add documents
- [ ] View statistics

## Future Enhancements

### Phase 1 (Next 2 weeks)
- Implement Core Data for better persistence
- Add MapKit integration
- Weather API integration

### Phase 2 (Next month)
- CloudKit sync
- Trip sharing functionality
- Push notifications
- Calendar integration

### Phase 3 (Future)
- Machine learning for better email parsing
- Social features
- Recommendation engine
- Multi-language support

## Monetization Plan

### Freemium Model
**Free Tier:**
- 3 active trips
- Basic features
- Local storage only

**Pro Subscription ($4.99/month):**
- Unlimited trips
- Cloud sync
- Email forwarding
- Flight alerts
- Collaboration features

## Contributing
This is currently a personal project. Future contribution guidelines will be added when the app is ready for public release.

## License
Copyright © 2025. All rights reserved.

## Contact
For questions or suggestions, please create an issue in the repository.

---

**Note**: This app is in active development. Features and API may change.
# Travo
