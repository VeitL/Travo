//
//  GmailService.swift
//  Travo
//
//  Created on 2025
//

import Foundation
import AuthenticationServices
import CryptoKit

// MARK: - Gmail Service
@MainActor
class GmailService: NSObject, ObservableObject {
    @Published var isAuthenticated = false
    @Published var userEmail: String?
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var emails: [GmailMessage] = []
    @Published var processedEmails: Set<String> = []
    
    private let clientId = "YOUR_GOOGLE_CLIENT_ID.apps.googleusercontent.com"
    private let redirectURI = "com.yourcompany.travo://oauth"
    private let scope = "https://www.googleapis.com/auth/gmail.readonly"
    
    private var accessToken: String? {
        get { KeychainHelper.get("gmail_access_token") }
        set { 
            if let value = newValue {
                KeychainHelper.save(value, for: "gmail_access_token")
            } else {
                KeychainHelper.delete("gmail_access_token")
            }
        }
    }
    
    private var refreshToken: String? {
        get { KeychainHelper.get("gmail_refresh_token") }
        set {
            if let value = newValue {
                KeychainHelper.save(value, for: "gmail_refresh_token")
            } else {
                KeychainHelper.delete("gmail_refresh_token")
            }
        }
    }
    
    override init() {
        super.init()
        checkAuthenticationStatus()
        loadProcessedEmails()
    }
    
    // MARK: - Authentication
    func authenticate() async {
        isLoading = true
        errorMessage = nil
        
        // Create OAuth URL
        let authURL = createAuthURL()
        
        // Open in ASWebAuthenticationSession
        await performAuthentication(with: authURL)
    }
    
    private func createAuthURL() -> URL {
        var components = URLComponents(string: "https://accounts.google.com/o/oauth2/v2/auth")!
        
        let codeVerifier = generateCodeVerifier()
        let codeChallenge = generateCodeChallenge(from: codeVerifier)
        
        // Store code verifier for later use
        KeychainHelper.save(codeVerifier, for: "gmail_code_verifier")
        
        components.queryItems = [
            URLQueryItem(name: "client_id", value: clientId),
            URLQueryItem(name: "redirect_uri", value: redirectURI),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "scope", value: scope),
            URLQueryItem(name: "code_challenge", value: codeChallenge),
            URLQueryItem(name: "code_challenge_method", value: "S256"),
            URLQueryItem(name: "access_type", value: "offline"),
            URLQueryItem(name: "prompt", value: "consent")
        ]
        
        return components.url!
    }
    
    @MainActor
    private func performAuthentication(with url: URL) async {
        let session = ASWebAuthenticationSession(
            url: url,
            callbackURLScheme: "com.yourcompany.travo"
        ) { [weak self] callbackURL, error in
            Task { @MainActor in
                if let error = error {
                    self?.errorMessage = "Authentication failed: \(error.localizedDescription)"
                    self?.isLoading = false
                    return
                }
                
                if let callbackURL = callbackURL,
                   let code = self?.extractAuthCode(from: callbackURL) {
                    await self?.exchangeCodeForToken(code)
                }
            }
        }
        
        session.presentationContextProvider = self
        session.prefersEphemeralWebBrowserSession = false
        session.start()
    }
    
    private func extractAuthCode(from url: URL) -> String? {
        URLComponents(url: url, resolvingAgainstBaseURL: false)?
            .queryItems?
            .first(where: { $0.name == "code" })?
            .value
    }
    
    private func exchangeCodeForToken(_ code: String) async {
        guard let codeVerifier = KeychainHelper.get("gmail_code_verifier") else {
            errorMessage = "Code verifier not found"
            isLoading = false
            return
        }
        
        let tokenURL = URL(string: "https://oauth2.googleapis.com/token")!
        var request = URLRequest(url: tokenURL)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        
        let parameters = [
            "client_id": clientId,
            "code": code,
            "code_verifier": codeVerifier,
            "grant_type": "authorization_code",
            "redirect_uri": redirectURI
        ]
        
        let body = parameters
            .map { "\($0.key)=\($0.value.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")" }
            .joined(separator: "&")
        
        request.httpBody = body.data(using: .utf8)
        
        do {
            let (data, _) = try await URLSession.shared.data(for: request)
            let tokenResponse = try JSONDecoder().decode(TokenResponse.self, from: data)
            
            self.accessToken = tokenResponse.access_token
            self.refreshToken = tokenResponse.refresh_token
            self.isAuthenticated = true
            
            await fetchUserProfile()
            
            KeychainHelper.delete("gmail_code_verifier")
            isLoading = false
        } catch {
            errorMessage = "Failed to exchange code for token: \(error.localizedDescription)"
            isLoading = false
        }
    }
    
    private func refreshAccessToken() async throws {
        guard let refreshToken = refreshToken else {
            throw GmailError.noRefreshToken
        }
        
        let tokenURL = URL(string: "https://oauth2.googleapis.com/token")!
        var request = URLRequest(url: tokenURL)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        
        let parameters = [
            "client_id": clientId,
            "refresh_token": refreshToken,
            "grant_type": "refresh_token"
        ]
        
        let body = parameters
            .map { "\($0.key)=\($0.value.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")" }
            .joined(separator: "&")
        
        request.httpBody = body.data(using: .utf8)
        
        let (data, _) = try await URLSession.shared.data(for: request)
        let tokenResponse = try JSONDecoder().decode(TokenResponse.self, from: data)
        
        self.accessToken = tokenResponse.access_token
    }
    
    // MARK: - User Profile
    private func fetchUserProfile() async {
        guard let accessToken = accessToken else { return }
        
        let profileURL = URL(string: "https://www.googleapis.com/oauth2/v1/userinfo")!
        var request = URLRequest(url: profileURL)
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        
        do {
            let (data, _) = try await URLSession.shared.data(for: request)
            let profile = try JSONDecoder().decode(UserProfile.self, from: data)
            self.userEmail = profile.email
        } catch {
            print("Failed to fetch user profile: \(error)")
        }
    }
    
    // MARK: - Fetch Emails
    func fetchTravelEmails(from date: Date? = nil) async {
        isLoading = true
        errorMessage = nil
        
        do {
            // Refresh token if needed
            if accessToken == nil && refreshToken != nil {
                try await refreshAccessToken()
            }
            
            guard let accessToken = accessToken else {
                throw GmailError.notAuthenticated
            }
            
            // Build query for travel-related emails
            var query = buildTravelQuery()
            if let date = date {
                let dateString = date.formatted(as: "yyyy/MM/dd")
                query += " after:\(dateString)"
            }
            
            // Fetch messages
            let messages = try await searchMessages(query: query, accessToken: accessToken)
            
            // Fetch full message details including attachments
            var fullMessages: [GmailMessage] = []
            for message in messages {
                if let fullMessage = try await fetchMessage(id: message.id, accessToken: accessToken) {
                    fullMessages.append(fullMessage)
                }
            }
            
            self.emails = fullMessages
            isLoading = false
            
            // Process new emails automatically
            await processNewEmails()
            
        } catch {
            errorMessage = "Failed to fetch emails: \(error.localizedDescription)"
            isLoading = false
        }
    }
    
    private func buildTravelQuery() -> String {
        let keywords = [
            "flight confirmation",
            "booking confirmation",
            "e-ticket",
            "itinerary",
            "reservation",
            "check-in",
            "boarding pass"
        ]
        
        let senders = [
            "airlines",
            "booking.com",
            "expedia",
            "hotels.com",
            "airbnb",
            "kayak",
            "priceline",
            "tripadvisor"
        ]
        
        let keywordQuery = keywords.map { "\"\($0)\"" }.joined(separator: " OR ")
        let senderQuery = senders.map { "from:\($0)" }.joined(separator: " OR ")
        
        return "(\(keywordQuery)) OR (\(senderQuery)) has:attachment"
    }
    
    private func searchMessages(query: String, accessToken: String) async throws -> [GmailMessage] {
        var components = URLComponents(string: "https://www.googleapis.com/gmail/v1/users/me/messages")!
        components.queryItems = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "maxResults", value: "50")
        ]
        
        var request = URLRequest(url: components.url!)
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        
        let (data, _) = try await URLSession.shared.data(for: request)
        let response = try JSONDecoder().decode(MessageListResponse.self, from: data)
        
        return response.messages ?? []
    }
    
    private func fetchMessage(id: String, accessToken: String) async throws -> GmailMessage? {
        let url = URL(string: "https://www.googleapis.com/gmail/v1/users/me/messages/\(id)")!
        var request = URLRequest(url: url)
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        
        let (data, _) = try await URLSession.shared.data(for: request)
        return try JSONDecoder().decode(GmailMessage.self, from: data)
    }
    
    // MARK: - Fetch Attachment
    func fetchAttachment(messageId: String, attachmentId: String) async throws -> Data {
        guard let accessToken = accessToken else {
            throw GmailError.notAuthenticated
        }
        
        let url = URL(string: "https://www.googleapis.com/gmail/v1/users/me/messages/\(messageId)/attachments/\(attachmentId)")!
        var request = URLRequest(url: url)
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        
        let (data, _) = try await URLSession.shared.data(for: request)
        let attachment = try JSONDecoder().decode(AttachmentResponse.self, from: data)
        
        // Decode base64 data
        guard let attachmentData = Data(base64Encoded: attachment.data.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")) else {
            throw GmailError.invalidAttachmentData
        }
        
        return attachmentData
    }
    
    // MARK: - Process Emails
    private func processNewEmails() async {
        for email in emails {
            guard !processedEmails.contains(email.id) else { continue }
            
            // Process email body
            if let body = email.getBody() {
                await processEmailContent(body, from: email)
            }
            
            // Process attachments
            for attachment in email.getAttachments() {
                if attachment.mimeType == "application/pdf" {
                    do {
                        let data = try await fetchAttachment(
                            messageId: email.id,
                            attachmentId: attachment.attachmentId ?? ""
                        )
                        await processPDFAttachment(data, filename: attachment.filename, from: email)
                    } catch {
                        print("Failed to process attachment: \(error)")
                    }
                }
            }
            
            markEmailAsProcessed(email.id)
        }
    }
    
    private func processEmailContent(_ content: String, from email: GmailMessage) async {
        // This will be handled by EmailParserViewModel
        NotificationCenter.default.post(
            name: .newTravelEmailFound,
            object: nil,
            userInfo: [
                "content": content,
                "subject": email.getSubject() ?? "",
                "date": email.getDate() ?? Date(),
                "id": email.id
            ]
        )
    }
    
    private func processPDFAttachment(_ data: Data, filename: String, from email: GmailMessage) async {
        // Extract text from PDF and process
        if let text = PDFParser.extractText(from: data) {
            await processEmailContent(text, from: email)
        }
        
        // Also save the PDF as a document
        NotificationCenter.default.post(
            name: .newTravelDocumentFound,
            object: nil,
            userInfo: [
                "data": data,
                "filename": filename,
                "emailId": email.id,
                "subject": email.getSubject() ?? ""
            ]
        )
    }
    
    // MARK: - Helper Methods
    private func checkAuthenticationStatus() {
        isAuthenticated = accessToken != nil && refreshToken != nil
        if isAuthenticated {
            Task {
                await fetchUserProfile()
            }
        }
    }
    
    private func generateCodeVerifier() -> String {
        let data = Data((0..<32).map { _ in UInt8.random(in: 0...255) })
        return data.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
    
    private func generateCodeChallenge(from verifier: String) -> String {
        let data = verifier.data(using: .ascii)!
        let hash = SHA256.hash(data: data)
        return Data(hash).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
    
    private func loadProcessedEmails() {
        if let data = UserDefaults.standard.data(forKey: "ProcessedGmailEmails"),
           let emails = try? JSONDecoder().decode(Set<String>.self, from: data) {
            processedEmails = emails
        }
    }
    
    private func markEmailAsProcessed(_ emailId: String) {
        processedEmails.insert(emailId)
        if let data = try? JSONEncoder().encode(processedEmails) {
            UserDefaults.standard.set(data, forKey: "ProcessedGmailEmails")
        }
    }
    
    func signOut() {
        accessToken = nil
        refreshToken = nil
        userEmail = nil
        isAuthenticated = false
        emails = []
    }
}

// MARK: - ASWebAuthenticationPresentationContextProviding
extension GmailService: ASWebAuthenticationPresentationContextProviding {
    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let window = windowScene.windows.first else {
            return UIWindow()
        }
        return window
    }
}

// MARK: - Models
struct TokenResponse: Codable {
    let access_token: String
    let refresh_token: String?
    let expires_in: Int
    let token_type: String
}

struct UserProfile: Codable {
    let email: String
    let name: String?
    let picture: String?
}

struct MessageListResponse: Codable {
    let messages: [GmailMessage]?
    let nextPageToken: String?
}

struct GmailMessage: Codable, Identifiable {
    let id: String
    let threadId: String?
    let labelIds: [String]?
    let payload: MessagePayload?
    
    func getSubject() -> String? {
        payload?.headers?.first(where: { $0.name == "Subject" })?.value
    }
    
    func getFrom() -> String? {
        payload?.headers?.first(where: { $0.name == "From" })?.value
    }
    
    func getDate() -> Date? {
        guard let dateString = payload?.headers?.first(where: { $0.name == "Date" })?.value else {
            return nil
        }
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE, d MMM yyyy HH:mm:ss Z"
        return formatter.date(from: dateString)
    }
    
    func getBody() -> String? {
        return payload?.getBody()
    }
    
    func getAttachments() -> [MessagePart] {
        return payload?.getAttachments() ?? []
    }
}

struct MessagePayload: Codable {
    let headers: [MessageHeader]?
    let body: MessageBody?
    let parts: [MessagePart]?
    
    func getBody() -> String? {
        // Check direct body
        if let data = body?.data {
            return decodeBase64(data)
        }
        
        // Check parts for text/plain or text/html
        if let parts = parts {
            for part in parts {
                if part.mimeType == "text/plain" || part.mimeType == "text/html" {
                    if let data = part.body?.data {
                        return decodeBase64(data)
                    }
                }
            }
        }
        
        return nil
    }
    
    func getAttachments() -> [MessagePart] {
        guard let parts = parts else { return [] }
        return parts.filter { $0.filename != nil && !$0.filename!.isEmpty }
    }
    
    private func decodeBase64(_ string: String) -> String? {
        let base64 = string
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        
        guard let data = Data(base64Encoded: base64) else { return nil }
        return String(data: data, encoding: .utf8)
    }
}

struct MessageHeader: Codable {
    let name: String
    let value: String
}

struct MessageBody: Codable {
    let size: Int
    let data: String?
}

struct MessagePart: Codable {
    let partId: String?
    let mimeType: String
    let filename: String?
    let headers: [MessageHeader]?
    let body: MessageBody?
    let parts: [MessagePart]?
    
    var attachmentId: String? {
        body?.attachmentId
    }
}

extension MessageBody {
    let attachmentId: String?
    
    private enum CodingKeys: String, CodingKey {
        case size
        case data
        case attachmentId
    }
}

struct AttachmentResponse: Codable {
    let size: Int
    let data: String
}

// MARK: - Gmail Error
enum GmailError: LocalizedError {
    case notAuthenticated
    case noRefreshToken
    case invalidAttachmentData
    case apiError(String)
    
    var errorDescription: String? {
        switch self {
        case .notAuthenticated:
            return "Not authenticated with Gmail"
        case .noRefreshToken:
            return "No refresh token available"
        case .invalidAttachmentData:
            return "Invalid attachment data"
        case .apiError(let message):
            return "Gmail API error: \(message)"
        }
    }
}

// MARK: - Notifications
extension Notification.Name {
    static let newTravelEmailFound = Notification.Name("newTravelEmailFound")
    static let newTravelDocumentFound = Notification.Name("newTravelDocumentFound")
}
