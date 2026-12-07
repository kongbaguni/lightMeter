//
//  Flash.swift
//  LightMeter
//
//  Created by Changyeol Seo on 11/18/25.
//
import SwiftUI

struct Flash {
    enum FlashStepInterpolation : Int, CaseIterable {
        case none        // 기본: 중간스텝 없음
        case halfStep    // 스텝 사이에 1개 (1/2 스톱)
        case thirdStep   // 스텝 사이에 2개 (1/3 스톱)
        
        var localizedString: String {
            switch self {
            case .none: return NSLocalizedString("flashStepInterpolation.none", comment: "flash setting")
            case .halfStep: return NSLocalizedString("flashStepInterpolation.Half Step", comment: "flash setting")
            case .thirdStep: return NSLocalizedString("flashStepInterpolation.Third Step", comment: "flash setting")
            }
        }
        static var items:[Models.Item] {
            FlashStepInterpolation.allCases.map { step in
                .init(value: Double(step.rawValue), title: step.localizedString)
            }
        }
    }
    
    let GN: Double
    let stop : Int
    let stepInterpolation: FlashStepInterpolation

    func nearestItem(to requiredGN: Double) -> Models.Item? {
        guard requiredGN.isFinite, requiredGN > 0 else { return nil }
        return items.min {
            abs(log2($0.value / requiredGN)) < abs(log2($1.value / requiredGN))
        }
    }

    var items: [Models.Item] {
        // Start with Full
        var result: [Models.Item] = [ .init(value: GN, title: "1(Full)") ]

        // Helper to compute GN for a given stop delta (in full stops)
        func gn(atStops s: Double) -> Double {
            // Each full stop reduces GN by 2^(s/2)
            return GN / pow(2.0, s / 2.0)
        }

        // Build by segments: k = 0..<(stop)
        // Segment k spans from 1/2^k (higher power) to 1/2^(k+1) (lower power)
        // Our base label is the lower end of the segment: 1/2^(k+1)
        let maxSegments = max(0, stop)

        for k in 0..<maxSegments {
            let baseDenom = Int(pow(2.0, Double(k + 1)))
            let baseTitle = baseDenom == 1 ? "1(Full)" : "1/\(baseDenom)"

            switch stepInterpolation {
            case .thirdStep:
                // Order within the segment: base+0.7, base+0.3, base
                // Convert fractional steps to total stop deltas from Full
                // k full stops to reach 1/2^k, then add thirds: 2/3, 1/3, 0
                let s1 = Double(k) + 2.0/3.0 // closer to higher power
                let s2 = Double(k) + 1.0/3.0 // closer to lower power
                let s3 = Double(k) + 1.0     // the whole next stop (base)

                result.append(.init(value: gn(atStops: s1), title: "\(baseTitle) + 0.7"))
                result.append(.init(value: gn(atStops: s2), title: "\(baseTitle) + 0.3"))
                result.append(.init(value: gn(atStops: s3), title: baseTitle))

            case .halfStep:
                // Order: base+0.5, base
                let s1 = Double(k) + 0.5
                let s2 = Double(k) + 1.0
                result.append(.init(value: gn(atStops: s1), title: "\(baseTitle) + 0.5"))
                result.append(.init(value: gn(atStops: s2), title: baseTitle))

            case .none:
                // Only whole stop at the base
                let s = Double(k) + 1.0
                result.append(.init(value: gn(atStops: s), title: baseTitle))
            }
        }

        return result
    }
}

#Preview {
    DialView(items: Flash(GN: 15, stop: 6, stepInterpolation: .none).items, currentItem: .constant(.empty))
    
}

