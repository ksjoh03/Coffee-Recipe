//
//  Login View.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/18/25.
//

import SwiftUI
import FirebaseAuth

struct LoginView: View {
    
    @Environment(\.colorScheme) var colorScheme
    
    @State private var email: String = ""
    @State private var password: String = ""
    @State private var sheetVisible = false
    @State private var errorMessage = ""
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Login")
                .font(.screenHeading)
                .foregroundStyle(colorScheme == .dark ? .white : .black)
            
            Spacer()
            
            HStack {
                Spacer()
                Image(colorScheme == .dark ? "DarkLogo" : "LightLogo")
                Spacer()
            }
            
            Spacer()
            
            Text(errorMessage)
                .foregroundStyle(.red)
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
                .padding(.bottom, 10)
            
            HStack {
                Spacer()
                Button("Login") {
                    loginUser()
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(Color("Apple Blue"))
                .foregroundStyle(.white)
                .clipShape(Capsule())
                Spacer()
            }
            
            
            Spacer()
            Spacer()
            Spacer()
            Spacer()
            
            HStack {
                Spacer()
                Button("Don't have an account?") {
                    sheetVisible = true
                }
                Spacer()
            }
            .padding(.bottom, 20)
            
        }
        .padding(.horizontal, 30)
        .sheet(isPresented: $sheetVisible) {
            RegisterView()
        }
    }
    
    func loginUser() {
        Task {
            do {
                Auth.auth().signIn(withEmail: email, password: password) { result, error in
                    if error != nil {
                        errorMessage = error!.localizedDescription
                        print(errorMessage)
                        if errorMessage == "The supplied auth credential is malformed or has expired." {
                            errorMessage = "This login information does not exist."
                        }
                    }
                    else {
                        // User is signed in
                    }
                }
            }
        }
    }
}

#Preview {
    LoginView()
}
