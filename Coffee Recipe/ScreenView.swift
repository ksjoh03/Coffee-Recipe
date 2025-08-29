//
//  HomeView.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/19/25.
//

import SwiftUI
import FirebaseAuth

struct ScreenView: View {
    
    @Environment(CoffeeModel.self) private var model
    
    @State private var screen: [String] = []
    @State private var handle: AuthStateDidChangeListenerHandle?
    
    var body: some View {
        NavigationStack(path: $screen) {
            VStack {
                
            }
            .navigationDestination(for: String.self) { s in
                if s == "Content" {
                    MainView()
                        .navigationBarBackButtonHidden(true)
                }
                else if s == "Auth" {
                    LoginView()
                        .navigationBarBackButtonHidden(true)
                }
            }
        }
        .onAppear {
            //Listen for the auth state change
            Auth.auth().currentUser?.reload { error in
                if error == nil {
                    // Reload successful, the currentUser object is now updated.
                    if let updatedEmail = Auth.auth().currentUser?.email {
                        print("Email has been updated to: \(updatedEmail)")
                    }
                } else {
                    // Handle the reload error
                    print("Failed to reload user data.")
                }
            }
            
            handle = Auth.auth().addStateDidChangeListener { auth, user in
                // Check if user is logged in
                if user != nil {
                    // User is signed in.
                    // if so screen = [Content]
                    screen = ["Content"]
                    model.userId = user!.uid
                    model.userEmail = user!.email!
                    if let displayName = user!.displayName {
                        model.name = displayName
                    }
                }
                else {
                    // No user is signed in.
                    // else screen = [Auth]
                    screen = ["Auth"]
                }
            }
        }
        .onDisappear {
            Auth.auth().removeStateDidChangeListener(handle!)
        }
    }
}

#Preview {
    ScreenView()
}
