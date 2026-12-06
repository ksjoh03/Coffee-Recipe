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
    /// What the scale should read once this pour is done.
    var total: String
    /// What this pour adds.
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
                
                Text("\(total)g")
                    .font(.maxText)
                    .foregroundStyle(colorScheme == .dark ? .white : .black)

                Text("+\(amount)g")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(colorScheme == .dark ? .white.opacity(0.8) : .black.opacity(0.7))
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
