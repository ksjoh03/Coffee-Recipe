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
                
                if userData.currentExtractionMode == nil || userData.currentExtractionMode == "espresso" {
                    do {
                        try await docRef.updateData(["currentExtractionMode": "espresso"])
                    }
                    catch {
                        print("Error occured while retrieving data: \(error.localizedDescription)")
                    }
                    return (data: userData.espresso ?? Coffee(), method: "espresso")
                }
                
                else if userData.currentExtractionMode == "drip" {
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
                try await db.collection("users").document(id).updateData(["\(currentExtractionMode).currentRoastery" : roasteryAsDictionary(roastery)])
            }
            catch {
                print("Error occured while updating data: \(error.localizedDescription)")
            }
        }
    }
    
    static func updateExtractionMode(_ mode: String, id: String) async {
        Task {
            do {
                try await db.collection("users").document(id).updateData(["currentExtractionMode" : "\(mode)"])
            }
            catch {
                print("Error occured while updating data: \(error.localizedDescription)")
            }
        }
    }
    
    static func addGrinder(_ grinder: String, id: String, mode currentExtractionMode: String) async {
        Task {
            do {
                try await db.collection("users").document(id).updateData(["\(currentExtractionMode).grinders" : FieldValue.arrayUnion([grinder])])
                try await db.collection("users").document(id).updateData(["\(currentExtractionMode).currentGrinder" : grinder])
            }
            catch {
                print("Error occured while updating data: \(error.localizedDescription)")
            }
        }
    }
    
    static func updateCurrentGrinder(_ grinder: String, id: String, mode currentExtractionMode: String) async {
        Task {
            do {
                try await db.collection("users").document(id).updateData(["\(currentExtractionMode).currentGrinder" : grinder])
            }
            catch {
                print("Error occured while updating data: \(error.localizedDescription)")
            }
        }
    }
    
    static func editGrinder(oldGrinder: String, newGrinder: String, id: String, mode currentExtractionMode: String) async {
        Task {
            do {
                try await db.collection("users").document(id).updateData(["\(currentExtractionMode).grinders" : FieldValue.arrayRemove([oldGrinder])])
                try await db.collection("users").document(id).updateData(["\(currentExtractionMode).grinders" : FieldValue.arrayUnion([newGrinder])])
            }
            catch {
                print("Error occured while updating data: \(error.localizedDescription)")
            }
        }
    }
    
    static func deleteGrinder(_ grinder: String, id: String, mode currentExtractionMode: String) async {
        Task {
            do {
                try await db.collection("users").document(id).updateData(["\(currentExtractionMode).grinders" : FieldValue.arrayRemove([grinder])])
            }
            catch {
                print("Error occured while updating data: \(error.localizedDescription)")
            }
        }
    }
    
    static func addTool(_ tool: String, id: String, mode currentExtractionMode: String) async {
        Task {
            do {
                try await db.collection("users").document(id).updateData(["\(currentExtractionMode).tools" : FieldValue.arrayUnion([tool])])
                try await db.collection("users").document(id).updateData(["\(currentExtractionMode).currentTool" : tool])
            }
            catch {
                print("Error occured while updating data: \(error.localizedDescription)")
            }
        }
    }
    
    static func updateCurrentTool(_ tool: String, id: String, mode currentExtractionMode: String) async {
        Task {
            do {
                try await db.collection("users").document(id).updateData(["\(currentExtractionMode).currentTool" : tool])
            }
            catch {
                print("Error occured while updating data: \(error.localizedDescription)")
            }
        }
    }
    
    static func editTool(oldTool: String, newTool: String, id: String, mode currentExtractionMode: String) async {
        Task {
            do {
                try await db.collection("users").document(id).updateData(["\(currentExtractionMode).tools" : FieldValue.arrayRemove([oldTool])])
                try await db.collection("users").document(id).updateData(["\(currentExtractionMode).tools" : FieldValue.arrayUnion([newTool])])
                
            }
            catch {
                print("Error occured while updating data: \(error.localizedDescription)")
            }
        }
    }
    
    static func deleteTool(_ tool: String, id: String, mode currentExtractionMode: String) async {
        Task {
            do {
                try await db.collection("users").document(id).updateData(["\(currentExtractionMode).tools" : FieldValue.arrayRemove([tool])])
            }
            catch {
                print("Error occured while updating data: \(error.localizedDescription)")
            }
        }
    }
    
    static func addRoastery(_ roasteryName: String, id: String, mode currentExtractionMode: String) async {
        Task {
            do {
                try await db.collection("users").document(id).updateData(["\(currentExtractionMode).roasteries" : FieldValue.arrayUnion([roasteryAsDictionary(Roastery(name: roasteryName))])])
                try await db.collection("users").document(id).updateData(["\(currentExtractionMode).currentRoastery" : roasteryAsDictionary(Roastery(name: roasteryName))])
            }
            catch {
                print("Error occured while updating data: \(error.localizedDescription)")
            }
        }
    }
    
    static func editRoastery(oldRoastery: Roastery, newRoastery: Roastery, id: String, mode currentExtractionMode: String) async {
        Task {
            do {
                try await db.collection("users").document(id).updateData(["\(currentExtractionMode).roasteries" : FieldValue.arrayRemove([roasteryAsDictionary(oldRoastery)])])
                try await db.collection("users").document(id).updateData(["\(currentExtractionMode).roasteries" : FieldValue.arrayUnion([roasteryAsDictionary(newRoastery)])])
            }
            catch {
                print("Error occured while updating data: \(error.localizedDescription)")
            }
        }
    }
    
    static func deleteRoastery(_ roastery: Roastery, id: String, mode currentExtractionMode: String) async {
        Task {
            do {
                try await db.collection("users").document(id).updateData(["\(currentExtractionMode).roasteries" : FieldValue.arrayRemove([roasteryAsDictionary(roastery)])])
            }
            catch {
                print("Error occured while updating data: \(error.localizedDescription)")
            }
        }
    }
    
    static func editBeanAndRecipe(oldRoastery: Roastery, newRoastery: Roastery, id: String, mode currentExtractionMode: String) async {
        Task {
            do {
                try await db.collection("users").document(id).updateData(["\(currentExtractionMode).currentRoastery" : roasteryAsDictionary(newRoastery)])
                try await db.collection("users").document(id).updateData(["\(currentExtractionMode).roasteries" : FieldValue.arrayRemove([roasteryAsDictionary(oldRoastery)])])
                try await db.collection("users").document(id).updateData(["\(currentExtractionMode).roasteries" : FieldValue.arrayUnion([roasteryAsDictionary(newRoastery)])])
            }
            catch {
                print("Error occured while updating data: \(error.localizedDescription)")
            }
        }
    }
    
    static func deleteDocument(id: String) async {
        Task {
            do {
                try await db.collection("users").document(id).delete()
                print("Document successfully removed!")
            } catch {
                print("Error removing document: \(error.localizedDescription)")
            }
        }
    }
    
    static func roasteryAsDictionary(_ object: Roastery) throws -> [String: Any] {
        let data = try JSONEncoder().encode(object)
        guard let dictionary = try JSONSerialization.jsonObject(with: data, options: .allowFragments) as? [String: Any] else {
            throw NSError() // Handle error appropriately
        }
        return dictionary
    }
}
