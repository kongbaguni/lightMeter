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

    @Test func thirdStepPowerIncreasesFromPlus03ToPlus07() {
        let items = Flash(GN: 15, stop: 1, stepInterpolation: .thirdStep).items

        #expect(items[1].title == "1/2 + 0.7")
        #expect(items[2].title == "1/2 + 0.3")
        #expect(items[1].value > items[2].value)
        #expect(items[2].value > items[3].value)
    }

    @Test func example() async throws {
        // Write your test here and use APIs like `#expect(...)` to check expected conditions.
    }

}
