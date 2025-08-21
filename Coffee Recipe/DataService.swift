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
    
    static func getData() async -> UserData {
        
        let docRef = db.collection("users").document(Auth.auth().currentUser!.uid)
        
        do {
            let userData = try await docRef.getDocument(as: UserData.self)
            
            return userData
            
        }
        catch {
            print("Error occured while retrieving data: \(error.localizedDescription)")
        }
        return UserData()
    }
}
