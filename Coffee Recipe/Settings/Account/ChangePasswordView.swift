//
//  ChangePasswordView.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/28/25.
//

import SwiftUI
import FirebaseAuth

struct ChangePasswordView: View {
    @Environment(CoffeeModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) var colorScheme
    
    @State private var originalPassword = ""
    @State private var password = ""
    @State private var password2 = ""
    @State private var errorMessage = ""
    
    var body: some View {
        VStack(alignment: .leading) {
            Text("Please enter your original password and new password")
                .font(.bigHeading)
                .foregroundStyle(colorScheme == .dark ? .white : .black)
                .padding(.bottom, 10)
                
            
            Text("Password must be at least 8 characters long, contain uppercase and lowercase letters, and a number.")
                .font(.mainText)
                .foregroundStyle(colorScheme == .dark ? .white : .black)
                .padding(.bottom, 20)
            
            SecureField("Original Password", text: $originalPassword)
                .font(.mainText)
                .padding(10)
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(Color("Gray Text Box"))
                )
                .onChange(of: originalPassword) { oldValue, newValue in
                    originalPassword = TextHelper.limitChars(originalPassword, limit: 60)
                }
            
            SecureField("New Password", text: $password)
                .font(.mainText)
                .padding(10)
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(Color("Gray Text Box"))
                )
                .onChange(of: password) { oldValue, newValue in
                    password = TextHelper.limitChars(password, limit: 60)
                }
            
            SecureField("Confirm New Password", text: $password2)
                .font(.mainText)
                .padding(10)
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(Color("Gray Text Box"))
                )
                .onChange(of: password2) { oldValue, newValue in
                    password2 = TextHelper.limitChars(password2, limit: 60)
                }
                .padding(.bottom, 10)
            
            Text(errorMessage)
                .foregroundStyle(.red)
                .multilineTextAlignment(.leading)
                .padding(.bottom, 10)
            
            Spacer()
            HStack {
                Spacer()
                Button("Change Password") {
                    if password != password2 {
                        errorMessage = "Passwords do not match."
                    }
                    else {
                        let user = Auth.auth().currentUser!
                        
                        Auth.auth().signIn(withEmail: model.userEmail, password: originalPassword) { authResult, error in
                            if let error = error {
                                // Sign-in failed; the password was incorrect.
                                // This is the check that was missing in the previous example.
                                print("Password check failed: \(error.localizedDescription)")
                                errorMessage = "Original password entered is incorrect."
                            }
                            else {
                                // 2. A new session has been established. Now we can proceed.
                                print("Password confirmed. Reauthenticating user...")
                                
                                // 3. Create the credential using the same email/password combination
                                let credential = EmailAuthProvider.credential(withEmail: model.userEmail, password: originalPassword)
                                
                                // 4. Reauthenticate the user with the new credential.
                                // This will now pass, as the user has a fresh session.
                                user.reauthenticate(with: credential) { _, error in
                                    if let error = error {
                                        print("Reautenication failed: \(error.localizedDescription )")
                                        errorMessage = "Please try again."
                                    }
                                }
                                
                                user.updatePassword(to: password) { error in
                                    if let error = error {
                                        // An error happened.
                                        print("Error updating password: \(error)")
                                        errorMessage = "Please try again."
                                    }
                                    else {
                                        // Password Updated
                                        print("Password Updated")
                                        dismiss()
                                    }
                                }
                            }
                        }
                    }
                }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.roundedRectangle(radius: 20))
                .disabled(originalPassword.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || password.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || password2.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .padding(.bottom)
                
                Spacer()
            }
        }
        .padding(.horizontal, 30)
        .padding(.top, 30)
    }
}

#Preview {
    ChangePasswordView()
}
