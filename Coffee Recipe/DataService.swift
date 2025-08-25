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
    
    static func updateCurrentRoastery(_ roastery: Roastery, id: String, mode currentExtractionMode: String) async {
        Task {
            do {
                try await db.collection("users").document(id).updateData(["\(currentExtractionMode).currentRoastery" : codableAsDictionary(roastery)])
            }
            catch {
                print("Error occured while updating data: \(error.localizedDescription)")
            }
        }
        
        func codableAsDictionary(_ object: Roastery) throws -> [String: Any] {
            let data = try JSONEncoder().encode(object)
            guard let dictionary = try JSONSerialization.jsonObject(with: data, options: .allowFragments) as? [String: Any] else {
                throw NSError() // Handle error appropriately
            }
            return dictionary
        }
        
    }
}
