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
    
    @Environment(CoffeeModel.self) var model
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dismiss) private var dismiss
    
    let db = Firestore.firestore()
    
    @State private var name: String = ""
    @State private var email: String = ""
    @State private var password: String = ""
    @State private var password2: String = ""
    @State private var errorMessage: String = ""
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Register")
                .font(.screenHeading)
                .foregroundStyle(colorScheme == .dark ? .white : .black)
                .padding(.bottom, 30)
            
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        Spacer()
                        Image("Logo")
                        Spacer()
                    }
                    .padding(.bottom, 30)
                    
                    Text("Name:")
                        .font(.smallHeading)
                        .foregroundStyle(colorScheme == .dark ? .white : .black)
                        .padding(.bottom, 5)
                    
                    TextField("Required", text: $name)
                        .font(.mainText)
                        .padding(10)
                        .overlay(
                            RoundedRectangle(cornerRadius: 20)
                                .stroke(Color("Gray Text Box"))
                        )
                        .onChange(of: name) { oldValue, newValue in
                            name = TextHelper.limitChars(name, limit: 30)
                        }
                        .padding(.bottom, 15)
                    
                    Text("Email:")
                        .font(.smallHeading)
                        .foregroundStyle(colorScheme == .dark ? .white : .black)
                        .padding(.bottom, 5)
                    
                    TextField("Required", text: $email)
                        .font(.mainText)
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
                        .font(.mainText)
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
                        .padding(.bottom, 15)
                    
                    HStack {
                        Spacer()
                        Button("Sign Up") {
                            registerUser()
                            model.name = name
                        }
                        .buttonStyle(.borderedProminent)
                        .buttonBorderShape(.roundedRectangle(radius: 20))
                        .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||  email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || password.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || password2.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        
                        Spacer()
                    }
                    
                }
            }
        }
        .padding(.horizontal, 30)
        .padding(.top, 30)
    }
    
    func registerUser() {
        guard password == password2 else {
            errorMessage = "Passwords do not match"
            return
        }
        
        guard password.count >= 8 else {
            errorMessage = "Password must be at least 8 characters long"
            return
        }
        
        guard password.count <= 60 else {
            errorMessage = "Password should be shorter than 60 characters"
            return
        }
        
        guard stringContainsNumber(password) else {
            errorMessage = "Password should have at lease one number"
            return
        }
        
        guard containsCapitalLetter(password) else {
            errorMessage = "Password should have at lease one uppercase letter"
            return
        }
        
        guard containsLowerLetter(password) else {
            errorMessage = "Password should have at lease one lowercase letter"
            return
        }
        
        Auth.auth().createUser(withEmail: email, password: password) { result, error in
            if error != nil {
                errorMessage = error!.localizedDescription
                if errorMessage == "An internal error has occurred, print and inspect the error details for more information." {
                    errorMessage = "Please try again."
                }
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
                
                let changeRequest = Auth.auth().currentUser!.createProfileChangeRequest()
                
                changeRequest.displayName = name
                changeRequest.commitChanges { error in
                    if error != nil {
                        print("Error updaing display name in document: \(error!.localizedDescription)")
                    }
                }
                
                dismiss()
            }
            
        }
        
        
        
    }
    
    func stringContainsNumber(_ input: String) -> Bool {
        for char in input {
            if char.isNumber {
                return true
            }
        }
        return false
    }
    
    func containsCapitalLetter(_ input: String) -> Bool {
        for char in input {
            if char.isUppercase {
                return true
            }
        }
        return false
    }
    
    func containsLowerLetter(_ input: String) -> Bool {
        for char in input {
            if char.isLowercase {
                return true
            }
        }
        return false
    }
}

#Preview {
    RegisterView()
}
