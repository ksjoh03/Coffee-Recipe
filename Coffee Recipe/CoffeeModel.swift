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
    
    func addGrinder(_ grinder: String) {
        Task {
            await DataService.addGrinder(grinder, id: userId, mode: currentExtractionMode)
        }
    }
    
    func updateCurrentGrinder(_ grinder: String) {
        Task {
            await DataService.updateCurrentGrinder(grinder, id: userId, mode: currentExtractionMode)
        }
        
        data.currentGrinder = grinder
    }
    
    func addTool(_ tool: String) {
        Task {
            await DataService.addTool(tool, id: userId, mode: currentExtractionMode)
        }
    }
    
    func updateCurrentTool(_ tool: String) {
        Task {
            await DataService.updateCurrentTool(tool, id: userId, mode: currentExtractionMode)
        }
        
        data.currentTool = tool
    }
}
