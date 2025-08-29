//
//  AccountView.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/28/25.
//

import SwiftUI

struct AccountView: View {
    
    @Environment(CoffeeModel.self) private var model
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dismiss) private var dismiss
    
    @State private var showDelete = false
    @State private var showChangeName = false
    @State private var showChangeEmail = false
    @State private var showChangePassword = false
    
    var body: some View {
        
        VStack(alignment: .leading, spacing: 0) {
            Divider()
                .padding(.bottom, 20)
            
            Button {
                showChangeName = true
            } label: {
                HStack {
                    Text("Change name")
                        .font(.smallHeading)
                        .foregroundStyle(colorScheme == .dark ? .white : .black)
                    Spacer()
                    Image("Drill-in")
                }
                .padding(.bottom, 20)
            }
            
            
            Divider()
                .padding(.bottom, 20)
            
            Button {
                //showChangeEmail = true
            } label: {
                HStack {
                    Text("Change email")
                        .font(.smallHeading)
                        .foregroundStyle(colorScheme == .dark ? .white : .black)
                    Spacer()
                    Image("Drill-in")
                }
                .padding(.bottom, 20)
            }
            
            
            Divider()
                .padding(.bottom, 20)
            
            Button {
                showChangePassword = true
            } label: {
                HStack {
                    Text("Change password")
                        .font(.smallHeading)
                        .foregroundStyle(colorScheme == .dark ? .white : .black)
                    Spacer()
                    Image("Drill-in")
                }
                .padding(.bottom, 20)
            }
            
            
            Divider()
                .padding(.bottom, 20)
            
            Button {
                showDelete = true
            } label: {
                HStack {
                    Text("Delete account")
                        .font(.smallHeading)
                        .foregroundStyle(.red)
                    
                    Spacer()
                }
            }
            
            Spacer()
        }
        .padding(30)
        .sheet(isPresented: $showDelete) {
            DeleteAccountView()
        }
        .sheet(isPresented: $showChangeName) {
            ChangeNameView()
        }
        .sheet(isPresented: $showChangeEmail) {
            ChangeEmailView()
        }
        .sheet(isPresented: $showChangePassword) {
            ChangePasswordView()
        }
    }
}

#Preview {
    AccountView()
}
