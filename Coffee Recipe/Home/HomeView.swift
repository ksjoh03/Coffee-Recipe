//
//  HomeView.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/19/25.
//

import SwiftUI

struct HomeView: View {
    
    @Environment(\.colorScheme) var colorScheme
    
    @State var userData = UserData()
    //@State var selectedBean: String?
    
    var body: some View {
        GeometryReader { proxy in
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(alignment: .bottom) {
                        Text("Stumptown")
                            .font(.screenHeading)
                            .foregroundStyle(colorScheme == .dark ? .white : .black)
                        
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
                
                Text(userData.espresso?.roasteries[0].beans[0].recipe.grinder ?? "Hello")
                
                ScrollView(showsIndicators: false) {
                    LazyVGrid(columns: [GridItem(),
                                        GridItem()],
                              spacing: 30) {
                        
                        //ForEach()
                        BeanCardView(size: (proxy.size.width - 90)/2, color: Color("Dark Red"), name: "Hair Bender")
                            //.onTapGesture {
                            //    selectedBean = "Hair Bender"
                            //}
                        
                    }
                }
                .padding(.leading, 30)
            }
            //.navigationDestination(item: $selectedBean) { recipe in
            //    RecipeView()
            //}
            .task {
                userData = await DataService.getData()
            }
        }
    }
}

#Preview {
    HomeView()
}
