//
//  DistancePanel.swift
//  LightMeter
//
//  Created by 서창열 on 2/12/26.
//

import SwiftUI

struct DistancePanel: View {
    private func formattedDistance(_ meters: Float, useMeters:Bool) -> String {
        if useMeters {
            return String(format: "%.2f m", meters)
        } else {
            let feet = meters * 3.28084
            return String(format: "%.2f ft", feet)
        }
    }
    let useMeters : Bool
    var distance: Float
    
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20)
                .fill(Color.black.opacity(0.7))
                .frame(height: 100)
                .safeGlassEffect(useInteractive: false, inShape:
                    RoundedRectangle(cornerRadius: 20)
                )
            
            Text(formattedDistance(distance, useMeters: useMeters))
                .font(.system(size: 52, weight: .medium, design: .rounded))
                .foregroundColor(.white)
        }.padding(10)
    }
    
    var displayText: String {
        if !distance.isFinite {
            return "∞ m"
        } else if distance < 0.15 {
            return "0.0m"
        } else {
            return String(format: "%.2f m", distance)
        }
    }
}
