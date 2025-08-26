//
//  CoffeeModel.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/25/25.
//

import Foundation
import SwiftUI

@Observable
class CoffeeModel: NSObject {
    
    var userId = ""
    var data = Coffee()
    var currentRoastery: Roastery?
    var currentExtractionMode = ""
    var selectedBean: Bean?
    var displayRecipe: Recipe?
    
    func getData() {
        Task {
            (data, currentExtractionMode) = await DataService.getData()
            currentRoastery = data.currentRoastery
        }
    }
    
    func updateCurrentRoastery(_ roastery: Roastery) {
        Task {
            await DataService.updateCurrentRoastery(roastery, id: userId, mode: currentExtractionMode)
        }
        
        currentRoastery = roastery
    }
    
    func updateExtractionMode() {
        Task {
            await DataService.updateExtractionMode(currentExtractionMode, id: userId)
        }
    }
}
