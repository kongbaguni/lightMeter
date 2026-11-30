//
//  MenuView.swift
//  LightMeter
//
//  Created by 서창열 on 11/26/26.
//

import SwiftUI

struct MenuView : View {
    func imageText(image:String, text:Text) -> some View {
        HStack {
            Image(systemName: image)
            text
        }
    }
    
    var body: some View {
        List {
            Section {
                NavigationLink {
                    NormalModeView()
                } label: {
                    imageText(
                        image: "camera.aperture",
                        text: .init("light metter"))
                }
                
                NavigationLink {
                    FlashModeView()
                } label: {
                    imageText(
                        image: "bolt.fill",
                        text: .init("Guide Number calculator"))
                    
                }
                
                NavigationLink {
                    RangeModeView()
                } label: {
                    imageText(
                        image: "ruler.fill",
                        text: .init("range finder"))
                }
            }
            
            Section {
                NavigationLink {
                    SettingView()
                } label: {
                    imageText(image: "gearshape", text: .init("Setting"))
                }
                
            }
            

        }
    }
    
}

#Preview {
    MenuView()
}
