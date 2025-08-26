//
//  RegisterView.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/19/25.
//

import SwiftUI
import FirebaseAuth
import FirebaseFirestore

struct RegisterView: View {
    
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dismiss) private var dismiss
    
    let db = Firestore.firestore()
    
    @State private var email: String = ""
    @State private var password: String = ""
    @State private var password2: String = ""
    @State private var errorMessage: String = ""
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Register")
                .font(.screenHeading)
                .foregroundStyle(colorScheme == .dark ? .white : .black)
            
            Spacer()
            
            HStack {
                Spacer()
                Image("Logo")
                Spacer()
            }
            
            Spacer()
            
            Text(errorMessage)
                .foregroundStyle(.red)
                .multilineTextAlignment(.leading)
                .padding(.bottom, 15)
            
            Text("Email:")
                .font(.smallHeading)
                .foregroundStyle(colorScheme == .dark ? .white : .black)
                .padding(.bottom, 5)
            
            TextField("Required", text: $email)
                .font(.featuredText)
                .padding(10)
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(Color("Gray Text Box"))
                )
                .onChange(of: email) { oldValue, newValue in
                   email = TextHelper.limitChars(email, limit: 60)
                }
                .padding(.bottom, 15)
            
            
            Text("Password:")
                .font(.smallHeading)
                .foregroundStyle(colorScheme == .dark ? .white : .black)
                .padding(.bottom, 5)
            
            SecureField("Required", text: $password)
                .font(.featuredText)
                .padding(10)
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(Color("Gray Text Box"))
                )
                .onChange(of: password) { oldValue, newValue in
                   password = TextHelper.limitChars(password, limit: 60)
                }
                .padding(.bottom, 15)
            
            Text("Confirm Password:")
                .font(.smallHeading)
                .foregroundStyle(colorScheme == .dark ? .white : .black)
                .padding(.bottom, 5)
            
            SecureField("Required", text: $password2)
                .font(.featuredText)
                .padding(10)
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(Color("Gray Text Box"))
                )
                .onChange(of: password2) { oldValue, newValue in
                   password2 = TextHelper.limitChars(password2, limit: 60)
                }
                .padding(.bottom, 10)
            
            HStack {
                Spacer()
                Button("Sign Up") {
                    registerUser()
                }
                .buttonStyle(.borderedProminent)
                .disabled(email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || password.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || password2.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                
                Spacer()
            }
            
            
            Spacer()
            Spacer()
            Spacer()
            Spacer()
        }
        .padding(.horizontal, 30)
        .padding(.top, 30)
    }
    
    func registerUser() {
        guard password == password2 else {
            errorMessage = "Passwords do not match"
            return
        }
        
        Auth.auth().createUser(withEmail: email, password: password) { result, error in
            if error != nil {
                errorMessage = error!.localizedDescription
            }
            else {
                // User is created
                Task {
                    do {
                        try await db.collection("users").document(Auth.auth().currentUser!.uid).setData(["espresso" : [
                            "grinders": [],
                            "tools": [],
                            "roasteries": []
                        ], "drip" : [
                            "grinders": [],
                            "tools": [],
                            "roasteries": []
                        ]])
                        print("Document successfully written!")
                    } catch {
                        print("Error writing document: \(error)")
                    }
                }
                
                dismiss()
            }
        }
    }
}

#Preview {
    RegisterView()
}
