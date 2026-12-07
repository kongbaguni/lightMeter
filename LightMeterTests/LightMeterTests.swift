//
//  LightMeterTests.swift
//  LightMeterTests
//
//  Created by Changyeol Seo on 6/30/25.
//

import Foundation
import Testing
@testable import LightMeter

struct LightMeterTests {

    @Test func selectsFlashPowerClosestToRequiredGuideNumber() {
        let flash = Flash(GN: 15, stop: 6, stepInterpolation: .none)

        let match = flash.nearestItem(to: 11)

        #expect(match != nil)
        #expect(abs((match?.value ?? 0) - 15 / sqrt(2)) < 0.001)
        #expect(flash.nearestItem(to: 12.7)?.value == 15)
        #expect(flash.nearestItem(to: 100)?.value == 15)
        #expect(flash.nearestItem(to: 0) == nil)
    }

    @Test func example() async throws {
        // Write your test here and use APIs like `#expect(...)` to check expected conditions.
    }

}
