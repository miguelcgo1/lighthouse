import SwiftUI
import AuthenticationServices

struct SignInView: View {
    @ObservedObject var authService = AuthService.shared
    
    var body: some View {
        VStack(spacing: 32) {
            Spacer()
            
            VStack(spacing: 8) {
                Text("Lighthouse")
                    .font(.system(size: 32, weight: .light))
                
                Text("Track where your time goes")
                    .font(.system(size: 15))
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            SignInWithAppleButton(.signIn) { request in
                request.requestedScopes = [.fullName, .email]
            } onCompletion: { result in
                authService.handleSignInResult(result)
            }
            .signInWithAppleButtonStyle(.black)
            .frame(height: 50)
            .cornerRadius(8)
            .padding(.horizontal, 40)
            
            Spacer()
                .frame(height: 60)
        }
        .background(Color(.systemBackground))
    }
}

#Preview {
    SignInView()
}
