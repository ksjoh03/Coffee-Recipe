//
//  HomeView.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/19/25.
//

import SwiftUI

struct HomeView: View {
    
    @Environment(CoffeeModel.self) private var model
    @Environment(\.colorScheme) private var colorScheme
    
    @State var showRoastery = false
    @State private var grinder: String = ""
    @State private var tool: String = ""
    @State private var newRoastery: Roastery?
    @State private var newBean: Bean?
    
    var body: some View {
        @Bindable var model = model
        
        GeometryReader { proxy in
            VStack(alignment: .leading, spacing: 0) {
                if model.currentRoastery != nil && model.data.grinders.isEmpty == false && model.data.tools.isEmpty == false {
                    VStack(alignment: .leading, spacing: 0) {
                        HStack(alignment: .bottom) {
                            Text(model.currentRoastery!.name)
                                .font(.screenHeading)
                                .foregroundStyle(colorScheme == .dark ? .white : .black)
                                .onTapGesture {
                                    showRoastery = true
                                }
                            
                            Spacer()
                            
                            Button {
                                newBean = Bean(name: "", color: "")
                            } label: {
                                Image("Plus")
                                    .padding(.bottom, 8)
                            }
                            
                        }
                        
                        Text("Tap to change roastery")
                            .font(.regularText)
                            .foregroundStyle(Color(red: 149/255, green: 149/255, blue: 149/255))
                            .padding(.bottom, 15)
                        
                        Text(model.currentExtractionMode == "espresso" ? "Espresso Mode" : "Drip Mode")
                            .font(.smallHeading)
                            .foregroundStyle(Color(red: 149/255, green: 149/255, blue: 149/255))
                    }
                    .padding(30)
                    
                    ScrollView(showsIndicators: false) {
                        LazyVGrid(columns: [GridItem(),
                                            GridItem()],
                                  spacing: 30) {
                            
                            let sortedArray = model.currentRoastery!.beans.sorted(by: {u1, u2 in
                                u1.name < u2.name
                            })
                            
                            ForEach(sortedArray) { bean in
                                BeanCardView(size: (proxy.size.width - 90)/2, color: Color(bean.color), name: bean.name)
                                    .onTapGesture {
                                        model.selectedBean = bean
                                    }
                                    .onLongPressGesture {
                                        newBean = bean
                                    }
                            }
                            
                        }
                    }
                    .padding(.leading, 30)
                }
                else if model.data.grinders.isEmpty || model.data.tools.isEmpty {
                    VStack(alignment: .leading, spacing: 0) {
                        Spacer()
                        Text("Add a grinder and tool to get started")
                            .font(.screenHeading)
                            .foregroundStyle(Color(red: 149/255, green: 149/255, blue: 149/255))
                            .padding(.bottom, 20)
                        
                        Picker("Extraction mode",
                               selection: $model.currentExtractionMode) {
                            Text("Espresso")
                                .tag("espresso")
                            Text("Drip")
                                .tag("drip")
                        }
                        .pickerStyle(SegmentedPickerStyle())
                        .padding(.bottom, 15)
                        .onChange(of: model.currentExtractionMode) { oldValue, newValue in
                            model.updateExtractionMode()
                        }
                        
                        TextField("Grinder Name", text: $grinder)
                            .font(.mainText)
                            .padding(10)
                            .overlay(
                                RoundedRectangle(cornerRadius: 20)
                                    .stroke(Color("Gray Text Box"))
                            )
                            .padding(.bottom, 15)
                        
                        
                        TextField("Tool Name", text: $tool)
                            .font(.mainText)
                            .padding(10)
                            .overlay(
                                RoundedRectangle(cornerRadius: 20)
                                    .stroke(Color("Gray Text Box"))
                            )
                            .padding(.bottom, 15)
                        
                        HStack {
                            Spacer()
                            Button("Go") {
                                model.addGrinder(grinder)
                                model.addTool(tool)
                                grinder = ""
                                tool = ""
                            }
                            .buttonStyle(.borderedProminent)
                            .buttonBorderShape(.roundedRectangle(radius: 20))
                            .disabled(grinder.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || tool.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                            Spacer()
                        }
                        
                        Spacer()
                    }
                    .padding(30)
                }
                
                else {
                    // No Roastery
                    VStack(alignment: .center) {
                        Spacer()
                        HStack {
                            Spacer()
                            Button("Tap to add a new roastery") {
                                newRoastery = Roastery(name: "")
                            }
                            .buttonStyle(.bordered)
                            .buttonBorderShape(.roundedRectangle(radius: 20))
                            .foregroundStyle(colorScheme == .dark ? .white : .black)
                            Spacer()
                        }
                        Spacer()
                    }
                }
            }
            .task {
                model.getData()
            }
            .sheet(isPresented: $showRoastery) {
                RoasteryView()
            }
            .sheet(item: $model.selectedBean) { item in
                RecipeView()
            }
            .sheet(item: $newRoastery) { roastery in
                let isEdit = roastery.name.trimmingCharacters(in: .whitespacesAndNewlines) != ""
                
                EditRoasteryView(roastery: roastery, isEditMode: isEdit)
                    .presentationDetents([.fraction(0.2)])
            }
            .sheet(item: $newBean) { bean in
                let isEdit = bean.name.trimmingCharacters(in: .whitespacesAndNewlines) != ""
                
                EditBeanView(bean: bean, isEditMode: isEdit)
                    .presentationDetents([.fraction(0.5)])
            }
        }
    }
}

#Preview {
    HomeView()
}
