//
//  HomeView.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/19/25.
//

import SwiftUI

struct HomeView: View {
    
    @Environment(CoffeeModel.self) var model
    @Environment(\.colorScheme) var colorScheme
    
    @State var showRoastery = false
    
    //@State var selectedBean: String?
    
    var body: some View {
        @Bindable var model = model
        
        GeometryReader { proxy in
            VStack(alignment: .leading, spacing: 0) {
                if model.currentRoastery != nil {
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
                                // TODO
                            } label: {
                                Image("Plus")
                                    .padding(.bottom, 8)
                            }
                            
                        }
                        
                        Text("Tap to change roastery")
                            .font(.regularText)
                            .foregroundStyle(Color(red: 149/255, green: 149/255, blue: 149/255))
                    }
                    .padding(30)
                    
                    ScrollView(showsIndicators: false) {
                        LazyVGrid(columns: [GridItem(),
                                            GridItem()],
                                  spacing: 30) {
                            
                            ForEach(model.currentRoastery!.beans) { bean in
                                BeanCardView(size: (proxy.size.width - 90)/2, color: Color(bean.color), name: bean.name)
                                    .onTapGesture {
                                        model.selectedBean = bean
                                    }
                            }
                            
                        }
                    }
                    .padding(.leading, 30)
                }
                else {
                    // No Roastery
                    Spacer()
                    HStack {
                        Spacer()
                        Button("Tap to add a new roastery") {
                            //TODO
                        }
                        .buttonStyle(.bordered)
                        .foregroundStyle(colorScheme == .dark ? .white : .black)
                        Spacer()
                    }
                    Spacer()
                }
            }
            //.navigationDestination(item: $selectedBean) { recipe in
            //    RecipeView()
            //}
            .task {
                model.getData()
            }
            .sheet(isPresented: $showRoastery) {
                RoasteryView()
            }
            .sheet(item: $model.selectedBean) { item in
                RecipeView()
            }
        }
    }
}

#Preview {
    HomeView()
}
