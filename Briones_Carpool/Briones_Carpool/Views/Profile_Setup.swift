import SwiftUI
import UIKit




struct AlertMessage: Identifiable {
    var id: String { message }
    let message: String
}

struct MultiStepProfileSetupView: View {
    @EnvironmentObject var supabaseService: SupabaseService

    @State private var step = 1
    var onFinish: () -> Void

    @State private var fullName = ""
    @State private var phoneNumber = ""
    @State private var isDriver: Bool = false
    @State private var isRider: Bool = true
    @State private var driverLicense: String = ""
    @State private var profileImage: UIImage? = nil
    @State private var driverLicenseImage: UIImage? = nil

    @State private var isLoading = false
    @State private var errorMessage: AlertMessage?

    let darkRed = Color(red: 128 / 255, green: 0, blue: 0)

    var body: some View {
        NavigationStack {
            VStack {
                // Sign Out Button (temporary for testing)
                HStack {
                    Spacer()
                    Button(action: {
                        Task {
                            try? await supabaseService.signOut()
                        }
                    }) {
                        HStack(spacing: 4) {
                            Image(systemName: "rectangle.portrait.and.arrow.right")
                            Text("Sign Out")
                        }
                        .font(.caption)
                        .foregroundColor(.red)
                        .padding(8)
                    }
                }
                .padding(.horizontal)
                
                Group {
                    switch step {
                    case 1:
                        PersonalInfoView(fullName: $fullName, phoneNumber: $phoneNumber) {
                            step = 2
                        }
                case 2:
                    UserTypeView(
                        isDriver: $isDriver,
                        isRider: $isRider,
                        driverLicense: $driverLicense,
                        driverLicenseImage: $driverLicenseImage,
                        onNext: { step = 3 },
                        onBack: { step = 1 }
                    )
                case 3:
                    ProfilePictureView(
                        profileImage: $profileImage,
                        driverLicenseImage: $driverLicenseImage,
                        fullName: $fullName,
                        phoneNumber: $phoneNumber,
                        isDriver: $isDriver,
                        driverLicense: $driverLicense,
                        onBack: { step = 2 },
                        onFinish: saveProfile
                    )
                    default:
                        Text("Unknown step")
                    }
                }
            }
            .disabled(isLoading)
            .overlay {
                if isLoading {
                    ProgressView("Saving...")
                        .progressViewStyle(CircularProgressViewStyle(tint: darkRed))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color.black.opacity(0.4))
                }
            }
            .alert(item: $errorMessage) { alertMsg in
                Alert(title: Text("Error"), message: Text(alertMsg.message), dismissButton: .default(Text("OK")))
            }
        }
        .navigationBarBackButtonHidden(true)
    }

    func saveProfile() {
        Task {
            isLoading = true
            errorMessage = nil
            do {
                guard let user = supabaseService.currentUser else {
                    throw NSError(domain: "Auth", code: -1, userInfo: [NSLocalizedDescriptionKey: "User not logged in"])
                }

                var profileImageUrl: String? = nil
                var licenseImageUrl: String? = nil

                print("📤 Uploading images first...")

                // Upload profile image if exists (non-blocking)
                if let profileImage = profileImage,
                   let imageData = profileImage.jpegData(compressionQuality: 0.7) {
                    do {
                        let imagePath = "\(user.id)/profile.jpg"
                        profileImageUrl = try await supabaseService.uploadImage(imageData, bucket: "profiles", path: imagePath)
                        print("✅ Profile image uploaded")
                    } catch {
                        print("⚠️ Profile image upload failed (continuing anyway): \(error)")
                    }
                }

                // Upload license image if exists and user is driver (non-blocking)
                if isDriver,
                   let licenseImage = driverLicenseImage,
                   let imageData = licenseImage.jpegData(compressionQuality: 0.7) {
                    do {
                        let imagePath = "\(user.id)/license.jpg"
                        licenseImageUrl = try await supabaseService.uploadImage(imageData, bucket: "profiles", path: imagePath)
                        print("✅ License image uploaded")
                    } catch {
                        print("⚠️ License image upload failed (continuing anyway): \(error)")
                    }
                }
                
                // Save profile with license image URL (determines driver status)
                try await supabaseService.saveProfile(
                    fullName: fullName,
                    phoneNumber: phoneNumber,
                    isDriver: isDriver,
                    isRider: isRider,
                    driverLicense: isDriver ? driverLicense : nil,
                    licenseImageUrl: licenseImageUrl
                )
                
                print("✅ Profile saved with driver status")

                // Update profile image URL if uploaded successfully
                if let profileImageUrl = profileImageUrl {
                    do {
                        try await supabaseService.updateProfileImages(
                            profileImageUrl: profileImageUrl,
                            licenseImageUrl: nil
                        )
                        print("✅ Profile image URL updated")
                    } catch {
                        print("⚠️ Failed to update profile image URL (continuing anyway): \(error)")
                    }
                }

                await MainActor.run {
                    print("Profile saved successfully.")
                    isLoading = false
                    onFinish()
                }
            } catch {
                await MainActor.run {
                    isLoading = false
                    errorMessage = AlertMessage(message: error.localizedDescription)
                    print("Error saving profile:", error)
                }
            }
        }
    }
}

// The supporting views remain unchanged as they do not affect the simplified model.


// Supporting views

struct PersonalInfoView: View {
    @Binding var fullName: String
    @Binding var phoneNumber: String
    var onNext: () -> Void

    let darkRed = Color(red: 128/255, green: 0, blue: 0)
    @FocusState private var focusedField: Field?
    @State private var phoneNumberValid = true
    @State private var fullNameValid = true

    enum Field {
        case fullNameField
        case phoneField
    }
    
    private func isValidPhoneNumber(_ phone: String) -> Bool {
        let phoneRegex = "^[+]?[0-9]{10,15}$"
        let phonePred = NSPredicate(format: "SELF MATCHES %@", phoneRegex)
        return phonePred.evaluate(with: phone.replacingOccurrences(of: " ", with: "").replacingOccurrences(of: "-", with: ""))
    }
    
    private func isValidFullName(_ name: String) -> Bool {
        return name.trimmingCharacters(in: .whitespacesAndNewlines).count >= 2
    }

    var body: some View {
        Form {
            Section(header: Text("Full Name").foregroundColor(darkRed)) {
                VStack(alignment: .leading, spacing: 4) {
                    TextField("Your full name", text: $fullName)
                        .focused($focusedField, equals: .fullNameField)
                        .submitLabel(.next)
                        .onSubmit {
                            focusedField = .phoneField
                        }
                        .onChange(of: fullName) { _ in
                            fullNameValid = fullName.isEmpty || isValidFullName(fullName)
                        }
                    
                    if !fullNameValid {
                        Text("Please enter your full name (at least 2 characters)")
                            .font(.caption)
                            .foregroundColor(.red)
                    }
                }
            }
            Section(header: Text("Phone Number").foregroundColor(darkRed)) {
                VStack(alignment: .leading, spacing: 4) {
                    TextField("Your phone number", text: $phoneNumber)
                        .keyboardType(.phonePad)
                        .focused($focusedField, equals: .phoneField)
                        .submitLabel(.done)
                        .onSubmit {
                            focusedField = nil
                        }
                        .onChange(of: phoneNumber) { _ in
                            phoneNumberValid = phoneNumber.isEmpty || isValidPhoneNumber(phoneNumber)
                        }
                    
                    if !phoneNumberValid {
                        Text("Please enter a valid phone number (10-15 digits)")
                            .font(.caption)
                            .foregroundColor(.red)
                    }
                }
            }
            Button(action: {
                focusedField = nil
                guard isValidFullName(fullName) && isValidPhoneNumber(phoneNumber) else {
                    fullNameValid = isValidFullName(fullName)
                    phoneNumberValid = isValidPhoneNumber(phoneNumber)
                    return
                }
                onNext()
            }) {
                Text("Next")
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background((fullNameValid && phoneNumberValid && !fullName.isEmpty && !phoneNumber.isEmpty) ? darkRed : Color.gray)
                    .foregroundColor(.white)
                    .cornerRadius(8)
            }
            .disabled(fullName.isEmpty || phoneNumber.isEmpty || !fullNameValid || !phoneNumberValid)
        }
    }
}

struct UserTypeView: View {
    @Binding var isDriver: Bool
    @Binding var isRider: Bool
    @Binding var driverLicense: String
    @Binding var driverLicenseImage: UIImage?
    var onNext: () -> Void
    var onBack: () -> Void

    let darkRed = Color(red: 128/255, green: 0, blue: 0)
    @State private var showingLicenseImagePicker = false
    @State private var licenseValid = true
    
    private func isValidDriverLicense(_ license: String) -> Bool {
        let trimmed = license.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.count >= 5 // Basic validation for license number length
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("Select your role(s)")
                    .font(.title2)
                    .bold()
                    .foregroundColor(darkRed)
                    .padding(.top)

                HStack {
                    Text("Rider")
                        .font(.headline)
                    Spacer()
                    Toggle("", isOn: $isRider)
                        .toggleStyle(SwitchToggleStyle(tint: darkRed))
                }

                HStack {
                    Text("Driver")
                        .font(.headline)
                    Spacer()
                    Toggle("", isOn: $isDriver)
                        .toggleStyle(SwitchToggleStyle(tint: darkRed))
                }

                if isDriver {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Driver License Number")
                            .font(.headline)
                            .foregroundColor(darkRed)
                        VStack(alignment: .leading, spacing: 4) {
                            TextField("Enter license number", text: $driverLicense)
                                .textFieldStyle(RoundedBorderTextFieldStyle())
                                .autocapitalization(.allCharacters)
                                .onChange(of: driverLicense) { _ in
                                    licenseValid = driverLicense.isEmpty || isValidDriverLicense(driverLicense)
                                }
                            
                            if !licenseValid {
                                Text("Please enter a valid license number (at least 5 characters)")
                                    .font(.caption)
                                    .foregroundColor(.red)
                            }
                        }

                        Text("Driver's License Picture")
                            .font(.headline)
                            .foregroundColor(darkRed)

                        Button(action: {
                            showingLicenseImagePicker = true
                        }) {
                            if let licenseImage = driverLicenseImage {
                                Image(uiImage: licenseImage)
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: 200, height: 140)
                                    .cornerRadius(16)
                                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(darkRed, lineWidth: 3))
                            } else {
                                RoundedRectangle(cornerRadius: 16)
                                    .fill(Color(.systemGray5))
                                    .frame(width: 200, height: 140)
                                    .overlay(Text("Tap to add").foregroundColor(.gray))
                            }
                        }
                        .sheet(isPresented: $showingLicenseImagePicker) {
                            ImagePicker(image: $driverLicenseImage)
                        }
                    }
                    .padding(.vertical)
                }

                HStack {
                    Button("Back") {
                        onBack()
                    }
                    .foregroundColor(darkRed)
                    Spacer()
                    Button("Next") {
                        guard isRider || isDriver else { return }
                        if isDriver {
                            licenseValid = isValidDriverLicense(driverLicense)
                            guard licenseValid && !driverLicense.isEmpty && driverLicenseImage != nil else {
                                return
                            }
                        }
                        onNext()
                    }
                    .disabled(!isRider && !isDriver || (isDriver && (driverLicense.isEmpty || !licenseValid || driverLicenseImage == nil)))
                    .padding()
                    .background((isRider || isDriver) && (!isDriver || (licenseValid && !driverLicense.isEmpty && driverLicenseImage != nil)) ? darkRed : Color.gray)
                    .foregroundColor(.white)
                    .cornerRadius(8)
                }
                .padding(.top, 20)
            }
            .padding()
        }
        .frame(maxWidth: .infinity, alignment: .top)
    }
}

struct ProfilePictureView: View {
    @Binding var profileImage: UIImage?
    @Binding var driverLicenseImage: UIImage?
    @Binding var fullName: String
    @Binding var phoneNumber: String
    @Binding var isDriver: Bool
    @Binding var driverLicense: String
    var onBack: () -> Void
    var onFinish: () -> Void

    let darkRed = Color(red: 128/255, green: 0, blue: 0)

    @State private var showingProfileImagePicker = false

    var body: some View {
        ScrollView {
            VStack(spacing: 40) {
                Text("Add pictures")
                    .font(.title2)
                    .bold()
                    .foregroundColor(darkRed)

                VStack(spacing: 20) {
                    Text("Profile Picture")
                        .font(.headline)
                        .foregroundColor(darkRed)

                    Button(action: {
                        showingProfileImagePicker = true
                    }) {
                        if let image = profileImage {
                            Image(uiImage: image)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 140, height: 140)
                                .clipShape(Circle())
                                .overlay(Circle().stroke(darkRed, lineWidth: 3))
                        } else {
                            Circle()
                                .fill(Color(.systemGray5))
                                .frame(width: 140, height: 140)
                                .overlay(Text("Tap to add").foregroundColor(.gray))
                        }
                    }
                    .sheet(isPresented: $showingProfileImagePicker) {
                        ImagePicker(image: $profileImage)
                    }
                }

                HStack {
                    Button("Back") {
                        onBack()
                    }
                    .foregroundColor(darkRed)
                    .padding()

                    Spacer()

                    Button("Finish") {
                        onFinish()
                    }
                    .foregroundColor(.white)
                    .padding()
                    .background(darkRed)
                    .cornerRadius(12)
                    .disabled(
                        fullName.isEmpty
                            || phoneNumber.isEmpty
                            || (isDriver && (driverLicense.isEmpty || driverLicenseImage == nil))
                    )
                }
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .top)
        }
    }
}

struct ImagePicker: UIViewControllerRepresentable {
    @Environment(\.dismiss) private var dismiss
    @Binding var image: UIImage?

    class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let parent: ImagePicker
        init(_ parent: ImagePicker) {
            self.parent = parent
        }
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let uiImage = info[.originalImage] as? UIImage {
                parent.image = uiImage
            }
            parent.dismiss()
        }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}
}

#Preview {
    MultiStepProfileSetupView(onFinish: {
        print("Profile setup finished")
    })
}
