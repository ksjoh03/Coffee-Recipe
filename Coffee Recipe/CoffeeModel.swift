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
    var userEmail = ""
    var name = ""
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
            currentRoastery = roastery
            data.currentRoastery = roastery
        }
    }
    
    func updateExtractionMode() {
        Task {
            await DataService.updateExtractionMode(currentExtractionMode, id: userId)
            getData()
        }
    }
    
    func addGrinder(_ grinder: String) {
        Task {
            await DataService.addGrinder(grinder, id: userId, mode: currentExtractionMode)
            data.currentGrinder = grinder
            data.grinders.append(grinder)
        }
    }
    
    func updateCurrentGrinder(_ grinder: String) {
        Task {
            await DataService.updateCurrentGrinder(grinder, id: userId, mode: currentExtractionMode)
            data.currentGrinder = grinder
        }
    }
    
    func editGrinder(oldGrinder: String, newGrinder: String) {
        var newData = Coffee()
        newData.roasteries = data.roasteries
        newData.currentRoastery = data.currentRoastery
        newData.currentGrinder = data.currentGrinder
        newData.currentTool = data.currentTool
        newData.grinders = data.grinders
        newData.tools = data.tools
        
        
        for (roasteryIndex, roastery) in newData.roasteries.enumerated() {
            for (beanIndex, bean) in roastery.beans.enumerated() {
                for (recipeIndex, recipe) in bean.recipes.enumerated() {
                    if recipe.grinder == oldGrinder {
                        newData.roasteries[roasteryIndex].beans[beanIndex].recipes[recipeIndex].grinder = newGrinder
                    }
                }
            }
            
            if let currentRoasteryToChange = newData.currentRoastery {
                if currentRoasteryToChange.name == roastery.name {
                    newData.currentRoastery = newData.roasteries[roasteryIndex]
                }
            }
        }
        
        if let index = newData.grinders.firstIndex(of: oldGrinder) {
            newData.grinders.remove(at: index)
        }
        
        newData.grinders.append(newGrinder)
        
        if newData.currentGrinder == oldGrinder {
            newData.currentGrinder = newGrinder
        }
        
        Task {
            await DataService.editData(data: newData, id: userId, mode: currentExtractionMode)
            
            data = newData
            currentRoastery = newData.currentRoastery
        }
    }
    
    func deleteGrinder(_ grinder: String) {
        Task {
            await DataService.deleteGrinder(grinder, id: userId, mode: currentExtractionMode)
            if let index = data.grinders.firstIndex(of: grinder) {
                data.grinders.remove(at: index)
            }
        }
    }
    
    func duplicateGrinder(_ grinderName: String) -> Bool {
        for grinder in data.grinders {
            if grinder == grinderName {
                return true
            }
        }
        return false
    }
    
    func addTool(_ tool: String) {
        Task {
            await DataService.addTool(tool, id: userId, mode: currentExtractionMode)
            data.currentTool = tool
            data.tools.append(tool)
        }
    }
    
    func updateCurrentTool(_ tool: String) {
        Task {
            await DataService.updateCurrentTool(tool, id: userId, mode: currentExtractionMode)
            data.currentTool = tool
        }
    }
    
    func editTool(oldTool: String, newTool: String) {
        var newData = Coffee()
        newData.roasteries = data.roasteries
        newData.currentRoastery = data.currentRoastery
        newData.currentGrinder = data.currentGrinder
        newData.currentTool = data.currentTool
        newData.grinders = data.grinders
        newData.tools = data.tools
        
        
        for (roasteryIndex, roastery) in newData.roasteries.enumerated() {
            for (beanIndex, bean) in roastery.beans.enumerated() {
                for (recipeIndex, recipe) in bean.recipes.enumerated() {
                    if recipe.tool == oldTool {
                        newData.roasteries[roasteryIndex].beans[beanIndex].recipes[recipeIndex].tool = newTool
                    }
                }
            }
            
            if let currentRoasteryToChange = newData.currentRoastery {
                if currentRoasteryToChange.name == roastery.name {
                    newData.currentRoastery = newData.roasteries[roasteryIndex]
                }
            }
        }
        
        if let index = newData.tools.firstIndex(of: oldTool) {
            newData.tools.remove(at: index)
        }
        
        newData.tools.append(newTool)
        
        if newData.currentTool == oldTool {
            newData.currentTool = newTool
        }
        
        Task {
            await DataService.editData(data: newData, id: userId, mode: currentExtractionMode)
            
            data = newData
            currentRoastery = newData.currentRoastery
        }
    }
    
    func deleteTool(_ tool: String) {
        Task {
            await DataService.deleteTool(tool, id: userId, mode: currentExtractionMode)
            if let index = data.tools.firstIndex(of: tool) {
                data.tools.remove(at: index)
            }
        }
    }
    
    func duplicateTool(_ toolName: String) -> Bool {
        for tool in data.tools {
            if tool == toolName {
                return true
            }
        }
        return false
    }
    
    func addRoastery(_ roasteryName: String) {
        Task {
            await DataService.addRoastery(roasteryName, id: userId, mode: currentExtractionMode)
        }
        
        currentRoastery = Roastery(name: roasteryName)
        data.currentRoastery = Roastery(name: roasteryName)
        data.roasteries.append(Roastery(name: roasteryName))
    }
    
    func editRoastery(oldRoastery: Roastery, newRoastery: Roastery) {
        Task {
            await DataService.editRoastery(oldRoastery: oldRoastery, newRoastery: newRoastery, id: userId, mode: currentExtractionMode)
            if let index = data.roasteries.firstIndex(of: oldRoastery) {
                data.roasteries.remove(at: index)
            }
            
            data.roasteries.append(newRoastery)
            if data.currentRoastery!.name == oldRoastery.name {
                updateCurrentRoastery(newRoastery)
            }
        }
    }
    
    func deleteRoastery(_ roastery: Roastery) {
        Task {
            await DataService.deleteRoastery(roastery, id: userId, mode: currentExtractionMode)
            if let index = data.roasteries.firstIndex(of: roastery) {
                data.roasteries.remove(at: index)
            }
        }
    }
    
    func duplicateRoastery(_ roasteryName: String) -> Bool {
        for roastery in data.roasteries {
            if roastery.name == roasteryName {
                return true
            }
        }
        return false
    }
    
    func addBean(_ beanName: String, _ colorName: String) {
        var oldRoastery = Roastery(name: currentRoastery!.name)
        var newRoastery = Roastery(name: currentRoastery!.name)
        oldRoastery.beans = currentRoastery!.beans
        newRoastery.beans = currentRoastery!.beans + [Bean(name: beanName, color: colorName)]
        
        Task {
            await DataService.editBeanAndRecipe(oldRoastery: oldRoastery, newRoastery: newRoastery, id: userId, mode: currentExtractionMode)
            currentRoastery!.beans.append(Bean(name: beanName, color: colorName))
            data.currentRoastery!.beans.append(Bean(name: beanName, color: colorName))
            
            for (index, roastery) in data.roasteries.enumerated() {
                if roastery.name == currentRoastery!.name {
                    data.roasteries[index].beans.append(Bean(name: beanName, color: colorName))
                    break
                }
            }
        }
    }
    
    func editBean(oldBean: Bean, newBean: Bean) {
        var oldRoastery = Roastery(name: currentRoastery!.name)
        var newRoastery = Roastery(name: currentRoastery!.name)
        oldRoastery.beans = currentRoastery!.beans
        newRoastery.beans = currentRoastery!.beans
        
        for (index, bean) in newRoastery.beans.enumerated() {
            if bean.name == oldBean.name {
                newRoastery.beans.remove(at: index)
                break
            }
        }
        
        newRoastery.beans.append(newBean)
        
        Task {
            await DataService.editBeanAndRecipe(oldRoastery: oldRoastery, newRoastery: newRoastery, id: userId, mode: currentExtractionMode)
            for (index, roastery) in data.roasteries.enumerated() {
                if roastery.name == currentRoastery!.name {
                    data.roasteries.remove(at: index)
                    break
                }
            }

            data.roasteries.append(newRoastery)
            
            currentRoastery = newRoastery
            data.currentRoastery = newRoastery
        }
    }
    
    func deleteBean(_ bean: Bean) {
        var oldRoastery = Roastery(name: currentRoastery!.name)
        var newRoastery = Roastery(name: currentRoastery!.name)
        oldRoastery.beans = currentRoastery!.beans
        newRoastery.beans = currentRoastery!.beans
        
        for (index, beanName) in newRoastery.beans.enumerated() {
            if beanName.name == bean.name {
                newRoastery.beans.remove(at: index)
                break
                
            }
        }
        
        
        Task {
            await DataService.editBeanAndRecipe(oldRoastery: oldRoastery, newRoastery: newRoastery, id: userId, mode: currentExtractionMode)
            for (index, roastery) in data.roasteries.enumerated() {
                if roastery.name == currentRoastery!.name {
                    data.roasteries.remove(at: index)
                    break
                }
            }
            
            data.roasteries.append(newRoastery)
            
            currentRoastery = newRoastery
            data.currentRoastery = newRoastery
        }
    }
    
    func duplicateBean(_ beanName: String) -> Bool {
        for bean in data.currentRoastery!.beans {
            if bean.name == beanName {
                return true
            }
        }
        return false
    }
    
    func addRecipe(_ recipe: Recipe, bean: String) {
        var oldRoastery = Roastery(name: currentRoastery!.name)
        var newRoastery = Roastery(name: currentRoastery!.name)
        var location = -1
        
        oldRoastery.beans = currentRoastery!.beans
        newRoastery.beans = currentRoastery!.beans
        
        for (index, beanObject) in newRoastery.beans.enumerated() {
            if beanObject.name == bean {
                newRoastery.beans[index].recipes.append(recipe)
                location = index
                break
            }
        }
        
        Task {
            await DataService.editBeanAndRecipe(oldRoastery: oldRoastery, newRoastery: newRoastery, id: userId, mode: currentExtractionMode)
            currentRoastery!.beans[location].recipes.append(recipe)
            data.currentRoastery!.beans[location].recipes.append(recipe)
            
            for (index, roastery) in data.roasteries.enumerated() {
                if roastery.name == currentRoastery!.name {
                    data.roasteries[index].beans[location].recipes.append(recipe)
                    break
                }
            }
            
            displayRecipe = recipe
        }
    }
    
    func editRecipe(oldRecipe: Recipe, newRecipe: Recipe, bean: String) {
        var oldRoastery = Roastery(name: currentRoastery!.name)
        var newRoastery = Roastery(name: currentRoastery!.name)
        var location = -1
        
        oldRoastery.beans = currentRoastery!.beans
        newRoastery.beans = currentRoastery!.beans
        
        for (index, beanObject) in newRoastery.beans.enumerated() {
            if beanObject.name == bean {
                location = index
                break
            }
        }
        
        for (index, recipe) in newRoastery.beans[location].recipes.enumerated() {
            if recipe.grinder.lowercased() == oldRecipe.grinder.lowercased() && recipe.tool.lowercased() == oldRecipe.tool.lowercased() {
                newRoastery.beans[location].recipes.remove(at: index)
                break
            }
        }
        
        newRoastery.beans[location].recipes.append(newRecipe)
        
        Task {
            await DataService.editBeanAndRecipe(oldRoastery: oldRoastery, newRoastery: newRoastery, id: userId, mode: currentExtractionMode)
            for (index, roastery) in data.roasteries.enumerated() {
                if roastery.name == currentRoastery!.name {
                    data.roasteries.remove(at: index)
                    break
                }
            }

            data.roasteries.append(newRoastery)
            
            currentRoastery = newRoastery
            data.currentRoastery = newRoastery
            
            selectedBean = newRoastery.beans[location]
            displayRecipe = newRecipe
        }
    }
    
    func deleteDocument() {
        Task {
            await DataService.deleteDocument(id: userId)
        }
    }
}
