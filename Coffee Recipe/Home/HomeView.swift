//
//  HomeView.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/19/25.
//

import SwiftUI

struct HomeView: View {
    
    @Environment(\.colorScheme) var colorScheme
    
    var body: some View {
        GeometryReader { proxy in
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(alignment: .bottom) {
                        Text("Stumptown")
                            .font(.screenHeading)
                            .foregroundStyle(colorScheme == .dark ? .white : .black)
                        
                        Spacer()
                        
                        Image("Plus")
                            .padding(.bottom, 8)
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
                        BeanCardView(size: (proxy.size.width - 90)/2)
                        BeanCardView(size: (proxy.size.width - 90)/2)
                        BeanCardView(size: (proxy.size.width - 90)/2)
                        BeanCardView(size: (proxy.size.width - 90)/2)
                        BeanCardView(size: (proxy.size.width - 90)/2)
                        BeanCardView(size: (proxy.size.width - 90)/2)
                        BeanCardView(size: (proxy.size.width - 90)/2)
                        
                    }
                }
                .padding(.leading, 30)
            }
        }
    }
}

#Preview {
    HomeView()
}
