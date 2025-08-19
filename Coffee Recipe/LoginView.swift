//
//  Login View.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/18/25.
//

import SwiftUI

struct LoginView: View {
    
    @Environment(\.colorScheme) var colorScheme
    
    @State private var email: String = ""
    @State private var password: String = ""
    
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
            
            HStack(spacing: 0) {
                Text("Email:")
                    .font(.smallHeading)
                    .foregroundStyle(colorScheme == .dark ? .white : .black)
                    .padding(.leading, 34)
                    .padding(.trailing, 5)
                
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
            }
            .padding(.bottom, 10)
            
            HStack(spacing: 0) {
                Text("Password:")
                    .font(.smallHeading)
                    .foregroundStyle(colorScheme == .dark ? .white : .black)
                    .padding(.trailing, 5)
                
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
            }
            .padding(.bottom, 10)
            
            HStack {
                Spacer()
                Button("Login") {
                    // TODO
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
                    // TODO
                }
                Spacer()
            }
            
        }
        .padding(.horizontal, 30)
    }
}

#Preview {
    LoginView()
}
