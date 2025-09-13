//
//  TimerButtonView.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 9/1/25.
//

import SwiftUI

struct TimerButtonView: View {
    
    @Environment(\.colorScheme) var colorScheme
    
    var mode: String
    var amount: String
    var time: String
    
    var body: some View {
        HStack {
            Spacer()
            VStack(alignment: .center) {
                Spacer()
                
                Text("Tap the screen to start your \(mode)")
                    .font(.screenHeading)
                    .foregroundStyle(colorScheme == .dark ? .white : .black)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 20)
                
                Text("\(amount)g")
                    .font(.maxText)
                    .foregroundStyle(colorScheme == .dark ? .white : .black)
                    .padding(.bottom, 20)
                
                Text("\(time)s")
                    .font(.maxText)
                    .foregroundStyle(colorScheme == .dark ? .white : .black)
                                     
                Spacer()
            }
            Spacer()
        }
        .background(
            Color("Grass")
                .opacity(0.9)
                .edgesIgnoringSafeArea(.all)
        )
    }
}
