//
//  TemporaryScheduleOverrideAlgorithmTests.swift
//  LoopTests
//
//  Copyright © 2026 LoopKit Authors. All rights reserved.
//

import XCTest
import LoopAlgorithm
@testable import LoopKit
@testable import Loop

class TemporaryScheduleOverrideAlgorithmTests: XCTestCase {

    let dateFormatter = ISO8601DateFormatter.localTimeDate(timeZone: .currentFixed)

    private func date(at time: String) -> Date {
        return dateFormatter.date(from: "2019-01-01T\(time):00")!
    }

    func testOverrideScheduleAnnotatingReservoirSplitsDose() {
        let schedule = BasalRateSchedule(dailyItems: [
            RepeatingScheduleValue(startTime: 0, value: 0.225),
            RepeatingScheduleValue(startTime: 3600.0, value: 0.18000000000000002),
            RepeatingScheduleValue(startTime: 10800.0, value: 0.135),
            RepeatingScheduleValue(startTime: 12689.855275034904, value: 0.15),
            RepeatingScheduleValue(startTime: 21600.0, value: 0.2),
            RepeatingScheduleValue(startTime: 32400.0, value: 0.2),
            RepeatingScheduleValue(startTime: 50400.0, value: 0.2),
            RepeatingScheduleValue(startTime: 52403.79680299759, value: 0.16000000000000003),
            RepeatingScheduleValue(startTime: 63743.58014559746, value: 0.2),
            RepeatingScheduleValue(startTime: 63743.58014583588, value: 0.16000000000000003),
            RepeatingScheduleValue(startTime: 69968.05249071121, value: 0.2),
            RepeatingScheduleValue(startTime: 69968.05249094963, value: 0.18000000000000002),
            RepeatingScheduleValue(startTime: 79200.0, value: 0.225),
        ])!

        let start = date(at: "19:25")

        let dose = FixtureInsulinDose(
            deliveryType: .basal,
            startDate: start,
            endDate: date(at: "19:30"),
            volume: 0.8,
            insulinType: .novolog
        )

        let timeline = schedule.between(start: start, end: start.addingTimeInterval(InsulinMath.longestInsulinActivityDuration)).algorithmSchedule()

        let annotated = [dose].annotated(with: timeline)

        XCTAssertEqual(3, annotated.count)
        XCTAssertEqual(dose.volume, annotated.map { $0.volume }.reduce(0, +))
    }

    func testPreMealPreset() {
        let now = ISO8601DateFormatter().date(from: "2020-03-11T12:13:14-0700")!

        var input = AlgorithmInputFixture.mock(for: now)
        input.recommendationType = .tempBasal

        func d(_ interval: TimeInterval) -> Date {
            return now.addingTimeInterval(interval)
        }

        // Flat, in range bg.
        input.glucoseHistory = [
            FixtureGlucoseSample(startDate: d(.minutes(-19)), mgdl: 105),
            FixtureGlucoseSample(startDate: d(.minutes(-14)), mgdl: 105),
            FixtureGlucoseSample(startDate: d(.minutes(-9)), mgdl: 105),
            FixtureGlucoseSample(startDate: d(.minutes(-4)), mgdl: 105),
        ]

        let scheduledRange = LoopQuantity(unit: .milligramsPerDeciliter, doubleValue: 100)...LoopQuantity(unit: .milligramsPerDeciliter, doubleValue: 110)
        let overrideRange = LoopQuantity(unit: .milligramsPerDeciliter, doubleValue: 80)...LoopQuantity(unit: .milligramsPerDeciliter, doubleValue: 90)

        let overrideStartTime = d(.minutes(-10))

        let overrides: [TemporaryScheduleOverride] = [
            .init(
                context: .preMeal,
                settings: .init(targetRange: overrideRange),
                startDate: overrideStartTime,
                duration: .finite(.hours(1)),
                enactTrigger: .local,
                syncIdentifier: UUID()
            )
        ]

        let targetTimeline: [LoopKit.AbsoluteScheduleValue<ClosedRange<LoopQuantity>>] = [
            AbsoluteScheduleValue(startDate: d(.hours(-2)), endDate: d(.hours(10)), value: scheduledRange)
        ]

        input.targetMgdl = overrides.applyTarget(over: targetTimeline, at: now).algorithmMgdlRanges()

        input.doses = []
        input.carbEntries = []

        let output = Algorithm.run(input: input)

        let recommendedRate = output.recommendation!.automatic!.basalAdjustment.unitsPerHour
        let activeInsulin = output.activeInsulin!
        XCTAssertEqual(activeInsulin, 0)
        XCTAssertEqual(recommendedRate, 1.727, accuracy: 0.01)
    }

    // MARK: - DIY: correction ranges of active and future presets, cut at their end

    private func mgdl(_ low: Double, _ high: Double) -> ClosedRange<LoopQuantity> {
        LoopQuantity(unit: .milligramsPerDeciliter, doubleValue: low)...LoopQuantity(unit: .milligramsPerDeciliter, doubleValue: high)
    }

    private func preset(_ range: ClosedRange<LoopQuantity>, start: Date, hours: Double) -> TemporaryScheduleOverride {
        TemporaryScheduleOverride(
            context: .custom,
            settings: .init(targetRange: range),
            startDate: start,
            duration: .finite(.hours(hours)),
            enactTrigger: .local,
            syncIdentifier: UUID()
        )
    }

    private func scheduled(from start: Date) -> [LoopKit.AbsoluteScheduleValue<ClosedRange<LoopQuantity>>] {
        [LoopKit.AbsoluteScheduleValue(startDate: start, endDate: start.addingTimeInterval(.hours(6.25)), value: mgdl(100, 110))]
    }

    func testFuturePresetAppliesFromItsStartUntilItsEnd() {
        let now = date(at: "00:00")
        let overrides = [preset(mgdl(120, 180), start: date(at: "04:00"), hours: 1)]

        let target = overrides.applyingCorrectionRanges(over: scheduled(from: now), from: now)

        XCTAssertEqual(target.count, 3)
        XCTAssertEqual(target[0].startDate, now)
        XCTAssertEqual(target[0].endDate, date(at: "04:00"))
        XCTAssertEqual(target[0].value, mgdl(100, 110))
        XCTAssertEqual(target[1].startDate, date(at: "04:00"))
        XCTAssertEqual(target[1].endDate, date(at: "05:00"))
        XCTAssertEqual(target[1].value, mgdl(120, 180))
        XCTAssertEqual(target[2].startDate, date(at: "05:00"))
        XCTAssertEqual(target[2].value, mgdl(100, 110))
    }

    func testActivePresetIsCutAtItsEnd() {
        let now = date(at: "00:00")
        let overrides = [preset(mgdl(140, 160), start: date(at: "23:00").addingTimeInterval(.days(-1)), hours: 2)]

        let target = overrides.applyingCorrectionRanges(over: scheduled(from: now), from: now)

        XCTAssertEqual(target.count, 2)
        XCTAssertEqual(target[0].startDate, now)
        XCTAssertEqual(target[0].endDate, date(at: "01:00"))
        XCTAssertEqual(target[0].value, mgdl(140, 160))
        XCTAssertEqual(target[1].startDate, date(at: "01:00"))
        XCTAssertEqual(target[1].value, mgdl(100, 110))
    }

    func testEndedAndDeletedPresetsChangeNothing() {
        let now = date(at: "02:00")
        let ended = preset(mgdl(140, 160), start: date(at: "00:00"), hours: 1)
        var deleted = preset(mgdl(140, 160), start: date(at: "03:00"), hours: 1)
        deleted.actualEnd = .deleted

        let timeline = scheduled(from: now)
        let target = [ended, deleted].applyingCorrectionRanges(over: timeline, from: now)

        XCTAssertEqual(target, timeline)
    }

    func testPlannedPresetEndsTheActiveOne() {
        let now = date(at: "00:00")
        let active = preset(mgdl(140, 160), start: now, hours: 4)
        let planned = preset(mgdl(120, 130), start: date(at: "02:00"), hours: 1)

        let target = [planned, active].applyingCorrectionRanges(over: scheduled(from: now), from: now)

        XCTAssertEqual(target.map(\.value), [mgdl(140, 160), mgdl(120, 130), mgdl(100, 110)])
        XCTAssertEqual(target.map(\.startDate), [now, date(at: "02:00"), date(at: "03:00")])
    }
}

fileprivate extension AlgorithmInputFixture {
    /// Mocks stable, in range glucose, no insulin, no carbs, with reasonable settings
    static func mock(for now: Date = Date()) -> AlgorithmInputFixture {

        func d(_ interval: TimeInterval) -> Date {
            return now.addingTimeInterval(interval)
        }

        let forecastEnd = now.addingTimeInterval(InsulinMath.defaultInsulinActivityDuration).dateCeiledToTimeInterval(GlucoseMath.defaultDelta)

        return AlgorithmInputFixture(
            predictionStart: now,
            glucoseHistory: [
                FixtureGlucoseSample(startDate: d(.minutes(-19)), mgdl: 100),
                FixtureGlucoseSample(startDate: d(.minutes(-14)), mgdl: 120),
                FixtureGlucoseSample(startDate: d(.minutes(-9)), mgdl: 140),
                FixtureGlucoseSample(startDate: d(.minutes(-4)), mgdl: 160),
            ],
            doses: [],
            carbEntries: [],
            basal: [LoopAlgorithm.AbsoluteScheduleValue(startDate: d(.hours(-10)), endDate: now, value: 1.0)],
            sensitivityMgdlPerUnit: [LoopAlgorithm.AbsoluteScheduleValue(startDate: d(.hours(-10)), endDate: forecastEnd, value: 55)],
            carbRatio: [LoopAlgorithm.AbsoluteScheduleValue(startDate: d(.hours(-10)), endDate: now, value: 10)],
            targetMgdl: [LoopAlgorithm.AbsoluteScheduleValue(startDate: d(.hours(-10)), endDate: now, value: 100...110)],
            suspendThresholdMgdl: 65,
            maxBolus: 6,
            maxBasalRate: 8,
            recommendationInsulinType: .novolog,
            recommendationType: .tempBasal
        )
    }
}
