//
//  ChangeEmailView.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/28/25.
//

import SwiftUI
import FirebaseAuth

struct ChangeEmailView: View {
    @Environment(CoffeeModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) var colorScheme
    
    @State private var email = ""
    @State private var password = ""
    @State private var errorMessage = ""
    
    var body: some View {
        VStack(alignment: .leading) {
            Text("Please enter your new email address and password again to confirm the change.")
                .font(.bigHeading)
                .foregroundStyle(colorScheme == .dark ? .white : .black)
                .padding(.bottom, 20)
            
            TextField("New Email", text: $email)
                .font(.mainText)
                .padding(10)
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(Color("Gray Text Box"))
                )
                .onChange(of: email) { oldValue, newValue in
                    email = TextHelper.limitChars(email, limit: 60)
                }
            
            SecureField("Password", text: $password)
                .font(.mainText)
                .padding(10)
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(Color("Gray Text Box"))
                )
                .onChange(of: password) { oldValue, newValue in
                    password = TextHelper.limitChars(password, limit: 60)
                }
            
            Text(errorMessage)
                .foregroundStyle(.red)
                .multilineTextAlignment(.leading)
                .padding(.bottom, 10)
            
            Spacer()
            HStack {
                Spacer()
                Button("Change email address") {
                    if email == model.userEmail {
                        dismiss()
                    }
                    else {
                        let user = Auth.auth().currentUser!
                        
                        Auth.auth().signIn(withEmail: model.userEmail, password: password) { authResult, error in
                            if let error = error {
                                // Sign-in failed; the password was incorrect.
                                // This is the check that was missing in the previous example.
                                print("Password check failed: \(error.localizedDescription)")
                                errorMessage = "Password entered is incorrect."
                            }
                            else {
                                // 2. A new session has been established. Now we can proceed.
                                print("Password confirmed. Reauthenticating user...")
                                
                                // 3. Create the credential using the same email/password combination
                                let credential = EmailAuthProvider.credential(withEmail: model.userEmail, password: password)
                                
                                // 4. Reauthenticate the user with the new credential.
                                // This will now pass, as the user has a fresh session.
                                user.reauthenticate(with: credential) { _, error in
                                    if let error = error {
                                        print("Reautenication failed: \(error.localizedDescription )")
                                        errorMessage = "Please try again."
                                    }
                                }
                                user.sendEmailVerification(beforeUpdatingEmail: email) { error in
                                    if error != nil {
                                        print(error!.localizedDescription)
                                        errorMessage = "Please enter correct formatted email and try again"
                                    }
                                }
                                
                                model.userEmail = email
                                dismiss()
                            }
                        }
                    }
                }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.roundedRectangle(radius: 20))
                .disabled(email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .padding(.bottom)
                
                Spacer()
            }
        }
        .padding(.horizontal, 30)
        .padding(.top, 30)
    }
}

#Preview {
    ChangeEmailView()
}
