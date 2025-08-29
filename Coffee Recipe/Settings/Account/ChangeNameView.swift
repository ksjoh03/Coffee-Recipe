//
//  ChangeNameView.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/28/25.
//

import SwiftUI
import FirebaseAuth

struct ChangeNameView: View {
    @Environment(CoffeeModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) var colorScheme
    
    @State private var newName = ""
    @State private var errorMessage = ""
    
    var body: some View {
        VStack(alignment: .leading) {
            Text("Please enter your new name")
                .font(.bigHeading)
                .foregroundStyle(colorScheme == .dark ? .white : .black)
                .padding(.bottom, 20)
            
            TextField("New Name", text: $newName)
                .font(.mainText)
                .padding(10)
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(Color("Gray Text Box"))
                )
                .onChange(of: newName) { oldValue, newValue in
                    newName = TextHelper.limitChars(newName, limit: 30)
                }
            
            Text(errorMessage)
                .foregroundStyle(.red)
                .multilineTextAlignment(.leading)
                .padding(.bottom, 10)
            
            Spacer()
            HStack {
                Spacer()
                Button("Change name") {
                    if newName == model.name {
                        dismiss()
                    }
                    else {
                        let changeRequest = Auth.auth().currentUser!.createProfileChangeRequest()
                        
                        changeRequest.displayName = newName
                        changeRequest.commitChanges { error in
                            if error != nil {
                                print("Error updaing display name in document: \(error!.localizedDescription)")
                            }
                        }
                        
                        model.name = newName
                        dismiss()
                    }
                }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.roundedRectangle(radius: 20))
                .disabled(newName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .padding(.bottom)
                
                Spacer()
            }
        }
        .padding(.horizontal, 30)
        .padding(.top, 30)
    }
}

#Preview {
    ChangeNameView()
}
