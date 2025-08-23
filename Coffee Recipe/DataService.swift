//
//  DataService.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/20/25.
//

import Foundation
import FirebaseFirestore
import FirebaseAuth

struct DataService {
    
    static let db = Firestore.firestore()
    
    static func getData() async -> (data: Coffee, method: String) {
        
        if Auth.auth().currentUser != nil {
            let docRef = db.collection("users").document(Auth.auth().currentUser!.uid)
            
            do {
                let userData = try await docRef.getDocument(as: UserData.self)
                
                if userData.currentBrewMethod == nil || userData.currentBrewMethod == "espresso" {
                    do {
                        try await docRef.updateData(["currentBrewMethod": "espresso"])
                    }
                    catch {
                        print("Error occured while retrieving data: \(error.localizedDescription)")
                    }
                    return (data: userData.espresso ?? Coffee(), method: "espresso")
                }
                
                else if userData.currentBrewMethod == "drip" {
                    return (data: userData.drip ?? Coffee(), method: "drip")
                }
                
            }
            catch {
                print("Error occured while retrieving data: \(error.localizedDescription)")
            }
            return (data: Coffee(), method: "error")
        }
        else {
            return (data: Coffee(), method: "error")
        }
    }
}
