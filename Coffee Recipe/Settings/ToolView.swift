//
//  ToolView.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/26/25.
//

import SwiftUI

struct ToolView: View {
    
    @Environment(CoffeeModel.self) var model
    @Environment(\.colorScheme) var colorScheme
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        VStack {
            HStack {
                Button {
                    dismiss()
                } label: {
                    ZStack {
                        Circle()
                            .frame(width: 44)
                            .foregroundStyle(Color("Gray Sheet Button"))
                        
                        Image("Xmark")
                    }
                }
                
                Spacer()
                
                Text("Tool Selection")
                    .foregroundStyle(colorScheme == .dark ? .white : .black)
                    .font(.system(size: 17, weight: .semibold))
                    .padding(.trailing, 44)
                
                Spacer()
            }
            .padding(16)
            .padding(.bottom, 20)
            
            VStack(alignment: .leading, spacing: 0) {
                Divider()
                
                HStack {
                    Button("+ Add new tool") {
                        // TODO
                    }
                    .font(.smallHeading)
                    
                    Spacer()
                }
                .padding(.vertical, 17)
                
                Divider()
                
                List {
                    ForEach(model.data.tools, id: \.self) { tool in
                        Text(tool)
                            .foregroundStyle(colorScheme == .dark ? .white : .black)
                            .font(.bigHeading)
                            .padding(.vertical, 15)
                            .onTapGesture {
                                model.updateCurrentTool(tool)
                                dismiss()
                            }
                    }
                    .listRowInsets(EdgeInsets())
                }
                .listStyle(.plain)
            }
            .padding(.horizontal, 30)
        }
    }
}

#Preview {
    ToolView()
}
