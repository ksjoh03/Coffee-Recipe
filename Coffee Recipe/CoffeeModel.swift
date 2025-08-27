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
        data.currentRoastery = roastery
    }
    
    func updateExtractionMode() {
        Task {
            await DataService.updateExtractionMode(currentExtractionMode, id: userId)
        }
        
        getData()
    }
    
    func addGrinder(_ grinder: String) {
        Task {
            await DataService.addGrinder(grinder, id: userId, mode: currentExtractionMode)
        }
        
        data.currentGrinder = grinder
        data.grinders.append(grinder)
    }
    
    func updateCurrentGrinder(_ grinder: String) {
        Task {
            await DataService.updateCurrentGrinder(grinder, id: userId, mode: currentExtractionMode)
        }
        
        data.currentGrinder = grinder
    }
    
    func editGrinder(oldGrinder: String, newGrinder: String) {
        Task {
            await DataService.editGrinder(oldGrinder: oldGrinder, newGrinder: newGrinder, id: userId, mode: currentExtractionMode)
        }
        
        if let index = data.grinders.firstIndex(of: oldGrinder) {
            data.grinders.remove(at: index)
        }
        
        data.grinders.append(newGrinder)
        if data.currentGrinder == oldGrinder {
            updateCurrentGrinder(newGrinder)
        }
    }
    
    func deleteGrinder(_ grinder: String) {
        Task {
            await DataService.deleteGrinder(grinder, id: userId, mode: currentExtractionMode)
        }
        
        if let index = data.grinders.firstIndex(of: grinder) {
            data.grinders.remove(at: index)
        }
    }
    
    func addTool(_ tool: String) {
        Task {
            await DataService.addTool(tool, id: userId, mode: currentExtractionMode)
        }
        
        data.currentTool = tool
        data.tools.append(tool)
    }
    
    func updateCurrentTool(_ tool: String) {
        Task {
            await DataService.updateCurrentTool(tool, id: userId, mode: currentExtractionMode)
        }
        
        data.currentTool = tool
    }
    
    func editTool(oldTool: String, newTool: String) {
        Task {
            await DataService.editTool(oldTool: oldTool, newTool: newTool, id: userId, mode: currentExtractionMode)
        }
        
        if let index = data.tools.firstIndex(of: oldTool) {
            data.tools.remove(at: index)
        }
        
        data.tools.append(newTool)
        if data.currentTool == oldTool {
            updateCurrentTool(newTool)
        }
    }
    
    func deleteTool(_ tool: String) {
        Task {
            await DataService.deleteTool(tool, id: userId, mode: currentExtractionMode)
        }
        
        if let index = data.tools.firstIndex(of: tool) {
            data.tools.remove(at: index)
        }
    }
    
    func addRoastery(_ roasteryName: String) {
        Task {
            await DataService.addRoastery(roasteryName, id: userId, mode: currentExtractionMode)
        }
        
        data.currentRoastery = Roastery(name: roasteryName)
        data.roasteries.append(Roastery(name: roasteryName))
    }
    
    func editRoastery(oldRoastery: Roastery, newRoastery: Roastery) {
        Task {
            await DataService.editRoastery(oldRoastery: oldRoastery, newRoastery: newRoastery, id: userId, mode: currentExtractionMode)
        }
        
        if let index = data.roasteries.firstIndex(of: oldRoastery) {
            data.roasteries.remove(at: index)
        }
        
        data.roasteries.append(newRoastery)
        if data.currentRoastery!.name == oldRoastery.name {
            updateCurrentRoastery(newRoastery)
        }
    }
    
    func deleteRoastery(_ roastery: Roastery) {
        Task {
            await DataService.deleteRoastery(roastery, id: userId, mode: currentExtractionMode)
        }
        
        if let index = data.roasteries.firstIndex(of: roastery) {
            data.roasteries.remove(at: index)
        }
    }
}
