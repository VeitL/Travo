//
//  NotificationService.swift
//  Travo
//
//  Created on 2025
//

import Foundation
import UserNotifications
import SwiftUI
import Combine

// MARK: - Notification Service
class NotificationService: NSObject, ObservableObject {
    @Published var authorizationStatus: UNAuthorizationStatus = .notDetermined
    @Published var pendingNotifications: [UNNotificationRequest] = []
    
    private let notificationCenter = UNUserNotificationCenter.current()
    
    override init() {
        super.init()
        notificationCenter.delegate = self
        checkAuthorizationStatus()
    }
    
    // MARK: - Authorization
    func requestAuthorization() async -> Bool {
        do {
            let granted = try await notificationCenter.requestAuthorization(
                options: [.alert, .badge, .sound]
            )
            await checkAuthorizationStatus()
            return granted
        } catch {
            print("Failed to request notification authorization: \(error)")
            return false
        }
    }
    
    @MainActor
    private func checkAuthorizationStatus() {
        notificationCenter.getNotificationSettings { settings in
            Task { @MainActor in
                self.authorizationStatus = settings.authorizationStatus
            }
        }
    }
    
    // MARK: - Schedule Notifications
    func scheduleTripReminder(for trip: Trip, daysBefore: Int = 1) {
        let content = UNMutableNotificationContent()
        content.title = "Trip Reminder"
        content.body = "Your trip to \(trip.destination) starts in \(daysBefore) day(s)!"
        content.sound = .default
        content.categoryIdentifier = "TRIP_REMINDER"
        content.userInfo = ["tripId": trip.id.uuidString]
        
        // Calculate trigger date
        let triggerDate = Calendar.current.date(
            byAdding: .day,
            value: -daysBefore,
            to: trip.startDate
        ) ?? trip.startDate
        
        let dateComponents = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute],
            from: triggerDate
        )
        
        let trigger = UNCalendarNotificationTrigger(
            dateMatching: dateComponents,
            repeats: false
        )
        
        let request = UNNotificationRequest(
            identifier: "trip_reminder_\(trip.id.uuidString)",
            content: content,
            trigger: trigger
        )
        
        notificationCenter.add(request) { error in
            if let error = error {
                print("Failed to schedule trip reminder: \(error)")
            }
        }
    }
    
    func scheduleActivityReminder(for activity: Activity, in trip: Trip, minutesBefore: Int = 30) {
        let content = UNMutableNotificationContent()
        content.title = activity.title
        content.body = "Starting in \(minutesBefore) minutes"
        content.sound = .default
        content.categoryIdentifier = "ACTIVITY_REMINDER"
        content.userInfo = [
            "tripId": trip.id.uuidString,
            "activityId": activity.id.uuidString
        ]
        
        // Add location info if available
        if !activity.location.isEmpty {
            content.subtitle = activity.location
        }
        
        // Calculate trigger time
        let triggerDate = activity.startTime.addingTimeInterval(
            -TimeInterval(minutesBefore * 60)
        )
        
        let dateComponents = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute],
            from: triggerDate
        )
        
        let trigger = UNCalendarNotificationTrigger(
            dateMatching: dateComponents,
            repeats: false
        )
        
        let request = UNNotificationRequest(
            identifier: "activity_reminder_\(activity.id.uuidString)",
            content: content,
            trigger: trigger
        )
        
        notificationCenter.add(request) { error in
            if let error = error {
                print("Failed to schedule activity reminder: \(error)")
            }
        }
    }
    
    func scheduleFlightCheckInReminder(for activity: Activity, in trip: Trip) {
        guard activity.type == .flight else { return }
        
        let content = UNMutableNotificationContent()
        content.title = "Check-in Available"
        content.body = "Check-in is now open for your flight \(activity.flightNumber ?? "")"
        content.sound = .default
        content.categoryIdentifier = "FLIGHT_CHECKIN"
        content.userInfo = [
            "tripId": trip.id.uuidString,
            "activityId": activity.id.uuidString
        ]
        
        // Schedule 24 hours before flight
        let triggerDate = activity.startTime.addingTimeInterval(-86400)
        
        let dateComponents = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute],
            from: triggerDate
        )
        
        let trigger = UNCalendarNotificationTrigger(
            dateMatching: dateComponents,
            repeats: false
        )
        
        let request = UNNotificationRequest(
            identifier: "checkin_reminder_\(activity.id.uuidString)",
            content: content,
            trigger: trigger
        )
        
        notificationCenter.add(request) { error in
            if let error = error {
                print("Failed to schedule check-in reminder: \(error)")
            }
        }
    }
    
    // MARK: - Cancel Notifications
    func cancelNotification(withIdentifier identifier: String) {
        notificationCenter.removePendingNotificationRequests(withIdentifiers: [identifier])
    }
    
    func cancelAllNotifications(for trip: Trip) {
        var identifiers = [
            "trip_reminder_\(trip.id.uuidString)"
        ]
        
        for activity in trip.activities {
            identifiers.append("activity_reminder_\(activity.id.uuidString)")
            if activity.type == .flight {
                identifiers.append("checkin_reminder_\(activity.id.uuidString)")
            }
        }
        
        notificationCenter.removePendingNotificationRequests(withIdentifiers: identifiers)
    }
    
    func cancelAllNotifications() {
        notificationCenter.removeAllPendingNotificationRequests()
    }
    
    // MARK: - Get Pending Notifications
    func getPendingNotifications() async {
        let requests = await notificationCenter.pendingNotificationRequests()
        await MainActor.run {
            self.pendingNotifications = requests
        }
    }
    
    // MARK: - Setup Categories
    func setupNotificationCategories() {
        // Trip reminder actions
        let viewTripAction = UNNotificationAction(
            identifier: "VIEW_TRIP",
            title: "View Trip",
            options: .foreground
        )
        
        let dismissAction = UNNotificationAction(
            identifier: "DISMISS",
            title: "Dismiss",
            options: .destructive
        )
        
        let tripCategory = UNNotificationCategory(
            identifier: "TRIP_REMINDER",
            actions: [viewTripAction, dismissAction],
            intentIdentifiers: [],
            options: []
        )
        
        // Activity reminder actions
        let viewActivityAction = UNNotificationAction(
            identifier: "VIEW_ACTIVITY",
            title: "View Details",
            options: .foreground
        )
        
        let getDirectionsAction = UNNotificationAction(
            identifier: "GET_DIRECTIONS",
            title: "Get Directions",
            options: .foreground
        )
        
        let activityCategory = UNNotificationCategory(
            identifier: "ACTIVITY_REMINDER",
            actions: [viewActivityAction, getDirectionsAction, dismissAction],
            intentIdentifiers: [],
            options: []
        )
        
        // Flight check-in actions
        let checkInAction = UNNotificationAction(
            identifier: "CHECK_IN",
            title: "Check In",
            options: .foreground
        )
        
        let flightCategory = UNNotificationCategory(
            identifier: "FLIGHT_CHECKIN",
            actions: [checkInAction, viewActivityAction, dismissAction],
            intentIdentifiers: [],
            options: []
        )
        
        notificationCenter.setNotificationCategories([
            tripCategory,
            activityCategory,
            flightCategory
        ])
    }
}

// MARK: - UNUserNotificationCenterDelegate
extension NotificationService: UNUserNotificationCenterDelegate {
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        // Show notification even when app is in foreground
        completionHandler([.banner, .badge, .sound])
    }
    
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let userInfo = response.notification.request.content.userInfo
        let actionIdentifier = response.actionIdentifier
        
        switch actionIdentifier {
        case "VIEW_TRIP", "VIEW_ACTIVITY":
            // Handle view actions
            if let tripId = userInfo["tripId"] as? String {
                // Navigate to trip or activity
                NotificationCenter.default.post(
                    name: .navigateToTrip,
                    object: nil,
                    userInfo: ["tripId": tripId]
                )
            }
            
        case "GET_DIRECTIONS":
            // Handle get directions action
            if let activityId = userInfo["activityId"] as? String {
                NotificationCenter.default.post(
                    name: .getDirections,
                    object: nil,
                    userInfo: ["activityId": activityId]
                )
            }
            
        case "CHECK_IN":
            // Handle flight check-in
            if let activityId = userInfo["activityId"] as? String {
                NotificationCenter.default.post(
                    name: .checkInFlight,
                    object: nil,
                    userInfo: ["activityId": activityId]
                )
            }
            
        default:
            break
        }
        
        completionHandler()
    }
}

// MARK: - Notification Names
extension Notification.Name {
    static let navigateToTrip = Notification.Name("navigateToTrip")
    static let getDirections = Notification.Name("getDirections")
    static let checkInFlight = Notification.Name("checkInFlight")
}

// MARK: - Notification Settings View
struct NotificationSettingsView: View {
    @StateObject private var notificationService = NotificationService()
    @State private var tripReminders = true
    @State private var activityReminders = true
    @State private var flightAlerts = true
    @State private var reminderTime = 30 // minutes before activity
    
    var body: some View {
        Form {
            Section("Permissions") {
                HStack {
                    Text("Notification Status")
                    Spacer()
                    Text(statusText)
                        .foregroundColor(statusColor)
                }
                
                if notificationService.authorizationStatus == .notDetermined {
                    Button("Enable Notifications") {
                        Task {
                            await notificationService.requestAuthorization()
                        }
                    }
                }
            }
            
            Section("Reminder Types") {
                Toggle("Trip Reminders", isOn: $tripReminders)
                Toggle("Activity Reminders", isOn: $activityReminders)
                Toggle("Flight Alerts", isOn: $flightAlerts)
            }
            
            Section("Timing") {
                Picker("Activity Reminder", selection: $reminderTime) {
                    Text("15 minutes before").tag(15)
                    Text("30 minutes before").tag(30)
                    Text("1 hour before").tag(60)
                    Text("2 hours before").tag(120)
                }
            }
            
            Section {
                Button("Test Notification") {
                    sendTestNotification()
                }
            }
        }
        .navigationTitle("Notifications")
    }
    
    private var statusText: String {
        switch notificationService.authorizationStatus {
        case .authorized: return "Enabled"
        case .denied: return "Denied"
        case .notDetermined: return "Not Set"
        case .provisional: return "Provisional"
        case .ephemeral: return "Ephemeral"
        @unknown default: return "Unknown"
        }
    }
    
    private var statusColor: Color {
        switch notificationService.authorizationStatus {
        case .authorized: return .green
        case .denied: return .red
        default: return .secondary
        }
    }
    
    private func sendTestNotification() {
        let content = UNMutableNotificationContent()
        content.title = "Test Notification"
        content.body = "This is a test notification from Travo"
        content.sound = .default
        
        let trigger = UNTimeIntervalNotificationTrigger(
            timeInterval: 5,
            repeats: false
        )
        
        let request = UNNotificationRequest(
            identifier: "test_notification",
            content: content,
            trigger: trigger
        )
        
        UNUserNotificationCenter.current().add(request)
    }
}
