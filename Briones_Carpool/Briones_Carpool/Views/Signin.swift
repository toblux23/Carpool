import SwiftUI

enum AuthScreen { case signup, signin }

struct AuthContainerView: View {
    @EnvironmentObject var supabaseService: SupabaseService
    @State private var screen: AuthScreen = .signin
    @State private var isSigningUp = false

    var body: some View {
        if !supabaseService.isAuthenticated {
            VStack {
                if screen == .signin {
                    SigninView(
                        onSwitch: { self.screen = .signup },
                        onSignedIn: {
                        }
                    )
                } else {
                    SignupView(
                        onSwitch: { self.screen = .signin },
                        onSignedUp: {
                            isSigningUp = true
                        }
                    )
                }
            }
        } else if isSigningUp || !supabaseService.isProfileCompleted {
            MultiStepProfileSetupView(onFinish: {
                // Profile completion is handled by SupabaseService
                isSigningUp = false
            })
        } else {
            MainContainerView()
        }
    }
}


struct SigninView: View {
    @EnvironmentObject var supabaseService: SupabaseService
    var onSwitch: () -> Void
    var onSignedIn: () -> Void
    @State private var isAuthenticated = false
    @State private var email = ""
    @State private var password = ""
    @State private var signInError = ""
    @State private var isLoading = false
    @State private var showErrorAlert = false
    
    var body: some View {
        VStack(spacing: 32) {
            Spacer()
            VStack(spacing: 16) {
                HStack(spacing: 8) {
                    Image(systemName: "car.fill")
                        .resizable()
                        .frame(width: 44, height: 32)
                        .foregroundColor(.blue)
                    HStack(spacing: 0) {
                        Text("U")
                            .font(.headline)
                            .foregroundColor(.black)
                        Text("RIDE")
                            .font(.headline)
                            .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                    }
                }
                .padding(.top, 80)
                .padding(.bottom, 32)
                TextField("Email", text: $email)
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(16)
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.clear, lineWidth: 1))
                    .font(.body)
                    .autocapitalization(.none)
                
                SecureField("Password", text: $password)
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(16)
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.clear, lineWidth: 1))
                    .font(.body)
                
            }
            .padding(.horizontal, 32)
            .padding(.top, 60)

            Button(action: {
                Task {
                    isLoading = true
                    signInError = ""
                    
                    do {
                        try await supabaseService.signIn(email: email, password: password)
                        await MainActor.run {
                            onSignedIn()
                            isLoading = false
                            print("Successful Signin")
                        }
                    } catch {
                        await MainActor.run {
                            signInError = error.localizedDescription
                            showErrorAlert = true
                            isLoading = false
                            print("Error signing in: \(error)")
                        }
                    }
                }
            }) {
                HStack {
                    if isLoading {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            .scaleEffect(0.8)
                    }
                    Text(isLoading ? "Signing In..." : "Sign in")
                        .font(.headline)
                        .foregroundColor(.white)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
                .background((!email.isEmpty && !password.isEmpty && !isLoading) ? Color(red: 128/255, green: 0, blue: 0) : Color.gray)
                .cornerRadius(24)
            }
            .disabled(email.isEmpty || password.isEmpty || isLoading)
    
                
            .padding(.horizontal, 32)
            
            Text("- Or sign in with -")
                .foregroundColor(.gray)
                .font(.body)
                .padding(.top, 16)
            
            HStack(spacing: 80) {
                Image("gogol").resizable().frame(width: 36, height: 36)
                Image("microsoft").resizable().frame(width: 36, height: 36)
                Image("yahoo").resizable().frame(width: 36, height: 36)
            }
            .padding(.top, 8)
            HStack(spacing: 2) {
                Text("Don't have an account?")
                    .foregroundColor(.gray)
                Button(action: { onSwitch() }){
                    Text("Sign up")
                        .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                }
            }
            .font(.body)
            .padding(.top, 16)
            Spacer()
        }
        .navigationBarBackButtonHidden(true)
        .alert("Sign In Error", isPresented: $showErrorAlert) {
            Button("OK") { }
        } message: {
            Text(signInError)
        }
    }
}

struct SignupView: View {
    @EnvironmentObject var supabaseService: SupabaseService
    var onSwitch: () -> Void
    var onSignedUp: () -> Void
    @State private var isAuthenticated = false
    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var signUpError = ""
    @State private var isLoading = false
    @State private var showErrorAlert = false
    
    // Validation states
    @State private var emailValid = true
    @State private var passwordValid = true
    @State private var passwordsMatch = true
    
    // Validation functions
    private func isValidEmail(_ email: String) -> Bool {
        let emailRegex = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        let emailPred = NSPredicate(format:"SELF MATCHES %@", emailRegex)
        return emailPred.evaluate(with: email)
    }
    
    private func isValidPassword(_ password: String) -> Bool {
        return password.count >= 6
    }
    
    private func validateForm() {
        emailValid = isValidEmail(email)
        passwordValid = isValidPassword(password)
        passwordsMatch = password == confirmPassword
    }
    
    var isFormValid: Bool {
        return emailValid && passwordValid && passwordsMatch && !email.isEmpty && !password.isEmpty && !confirmPassword.isEmpty
    }
    
    var body: some View {
        VStack(spacing: 32) {
            Spacer()
            VStack(spacing: 16) {
                HStack(spacing: 8) {
                    Image(systemName: "car.fill")
                        .resizable()
                        .frame(width: 44, height: 32)
                        .foregroundColor(.blue)
                    HStack(spacing: 0) {
                        Text("U")
                            .font(.headline)
                            .foregroundColor(.black)
                        Text("RIDE")
                            .font(.headline)
                            .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                    }
                }
                .padding(.top, 80)
                .padding(.bottom, 32)
                // Email Field
                VStack(alignment: .leading, spacing: 4) {
                    TextField("Email", text: $email)
                        .padding()
                        .background(Color(.systemGray6))
                        .cornerRadius(16)
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(emailValid ? Color.clear : Color.red, lineWidth: emailValid ? 1 : 2))
                        .font(.body)
                        .autocapitalization(.none)
                        .keyboardType(.emailAddress)
                        .onChange(of: email) { _ in
                            emailValid = email.isEmpty || isValidEmail(email)
                        }
                    
                    if !emailValid {
                        Text("Please enter a valid email address")
                            .font(.caption)
                            .foregroundColor(.red)
                            .padding(.leading, 4)
                    }
                }

                // Password Field
                VStack(alignment: .leading, spacing: 4) {
                    SecureField("Password", text: $password)
                        .padding()
                        .background(Color(.systemGray6))
                        .cornerRadius(16)
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(passwordValid ? Color.clear : Color.red, lineWidth: passwordValid ? 1 : 2))
                        .font(.body)
                        .onChange(of: password) { _ in
                            passwordValid = password.isEmpty || isValidPassword(password)
                            if !confirmPassword.isEmpty {
                                passwordsMatch = password == confirmPassword
                            }
                        }
                    
                    if !passwordValid && !password.isEmpty {
                        Text("Password must be at least 6 characters")
                            .font(.caption)
                            .foregroundColor(.red)
                            .padding(.leading, 4)
                    }
                }
                
                // Confirm Password Field
                VStack(alignment: .leading, spacing: 4) {
                    SecureField("Confirm Password", text: $confirmPassword)
                        .padding()
                        .background(Color(.systemGray6))
                        .cornerRadius(16)
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(passwordsMatch ? Color.clear : Color.red, lineWidth: passwordsMatch ? 1 : 2))
                        .font(.body)
                        .onChange(of: confirmPassword) { _ in
                            passwordsMatch = confirmPassword.isEmpty || password == confirmPassword
                        }
                    
                    if !passwordsMatch && !confirmPassword.isEmpty {
                        Text("Passwords do not match")
                            .font(.caption)
                            .foregroundColor(.red)
                            .padding(.leading, 4)
                    }
                }
            }
            .padding(.horizontal, 32)
            .padding(.top, 60)

            Button(action: {
                validateForm()
                guard isFormValid else {
                    return
                }
                
                Task {
                    isLoading = true
                    signUpError = ""
                    
                    do {
                        try await supabaseService.signUp(email: email, password: password)
                        await MainActor.run {
                            onSignedUp()
                            isLoading = false
                            print("Sign up successful")
                        }
                    } catch {
                        await MainActor.run {
                            signUpError = error.localizedDescription
                            showErrorAlert = true
                            isLoading = false
                            print("Error signing up: \(error)")
                        }
                    }
                }
            })
            {
                HStack {
                    if isLoading {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            .scaleEffect(0.8)
                    }
                    Text(isLoading ? "Creating Account..." : "Sign up")
                        .font(.headline)
                        .foregroundColor(.white)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
                .background(isFormValid && !isLoading ? Color(red: 128/255, green: 0, blue: 0) : Color.gray)
                .cornerRadius(24)
            }
            .disabled(!isFormValid || isLoading)
            .padding(.horizontal, 32)
            
            Text("- Or sign in with -")
                .foregroundColor(.gray)
                .font(.body)
                .padding(.top, 16)

            HStack(spacing: 80) {
                Image("gogol").resizable().frame(width: 36, height: 36)
                Image("microsoft").resizable().frame(width: 36, height: 36)
                Image("yahoo").resizable().frame(width: 36, height: 36)
            }
            .padding(.top, 8)

            //Signin
            HStack(spacing: 2) {
                Text("Already have an account?")
                    .foregroundColor(.gray)
                Button(action: { onSwitch() }) {
                        Text("Sign in")
                            .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                    
                }
            }
            .font(.body)
            .padding(.top, 16)

            Spacer()
        }
        .navigationBarBackButtonHidden(true)
        .alert("Sign Up Error", isPresented: $showErrorAlert) {
            Button("OK") { }
        } message: {
            Text(signUpError)
        }
    }
}
#Preview {
    AuthContainerView()
        .environmentObject(SupabaseService.shared)
}

