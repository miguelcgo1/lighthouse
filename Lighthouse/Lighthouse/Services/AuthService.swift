import Foundation
import AuthenticationServices

final class AuthService: NSObject, ObservableObject {
    static let shared = AuthService()
    
    @Published var isSignedIn: Bool = false
    @Published var userID: String?
    @Published var userName: String?
    @Published var userEmail: String?
    
    private let userIDKey = "com.lighthour.userID"
    private let userNameKey = "com.lighthour.userName"
    private let userEmailKey = "com.lighthour.userEmail"
    
    override init() {
        super.init()
        loadStoredCredentials()
    }
    
    private func loadStoredCredentials() {
        if let userID = UserDefaults.standard.string(forKey: userIDKey) {
            self.userID = userID
            self.userName = UserDefaults.standard.string(forKey: userNameKey)
            self.userEmail = UserDefaults.standard.string(forKey: userEmailKey)
            self.isSignedIn = true
        }
    }
    
    func handleSignInResult(_ result: Result<ASAuthorization, Error>) {
        switch result {
        case .success(let authorization):
            if let credential = authorization.credential as? ASAuthorizationAppleIDCredential {
                let userID = credential.user
                let fullName = [credential.fullName?.givenName, credential.fullName?.familyName]
                    .compactMap { $0 }
                    .joined(separator: " ")
                let email = credential.email
                
                UserDefaults.standard.set(userID, forKey: userIDKey)
                if !fullName.isEmpty {
                    UserDefaults.standard.set(fullName, forKey: userNameKey)
                }
                if let email = email {
                    UserDefaults.standard.set(email, forKey: userEmailKey)
                }
                
                DispatchQueue.main.async {
                    self.userID = userID
                    if !fullName.isEmpty { self.userName = fullName }
                    if let email = email { self.userEmail = email }
                    self.isSignedIn = true
                }
            }
        case .failure(let error):
            print("Sign in failed: \(error.localizedDescription)")
        }
    }
    
    func signOut() {
        UserDefaults.standard.removeObject(forKey: userIDKey)
        UserDefaults.standard.removeObject(forKey: userNameKey)
        UserDefaults.standard.removeObject(forKey: userEmailKey)
        
        userID = nil
        userName = nil
        userEmail = nil
        isSignedIn = false
    }
}
