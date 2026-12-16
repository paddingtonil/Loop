//
//  SettingsView+algorithmExperimentsSection.swift
//  Loop
//
//  Created by Jonas Björkert on 2023-06-03.
//  Copyright © 2023 LoopKit Authors. All rights reserved.
//

import Foundation
import SwiftUI
import LoopKit
import LoopKitUI

extension SettingsView {
    internal var algorithmExperimentsSection: some View {
        NavigationLink(NSLocalizedString("Algorithm Experiments", comment: "The title of the Algorithm Experiments section in settings")) {
            ExperimentsSettingsView(automaticDosingStrategy: viewModel.automaticDosingStrategy)
        }
    }
}

public struct ExperimentRow: View {
    var name: String
    var enabled: Bool

    public var body: some View {
        HStack {
            Text(name)
                .foregroundColor(.primary)
            Spacer()
            Text(enabled ? "On" : "Off")
                .foregroundColor(enabled ? .red : .secondary)
        }
        .padding()
        .background(Color(UIColor.secondarySystemBackground))
        .foregroundColor(.accentColor)
        .cornerRadius(10)
    }
}

public struct ExperimentsSettingsView: View {
    @AppStorage(UserDefaults.Key.GlucoseBasedApplicationFactorEnabled.rawValue) private var isGlucoseBasedApplicationFactorEnabled = false
    @AppStorage(UserDefaults.Key.IntegralRetrospectiveCorrectionEnabled.rawValue) private var isIntegralRetrospectiveCorrectionEnabled = false
    @AppStorage(UserDefaults.Key.GuardAndRunwayEnabled.rawValue) private var isGuardAndRunwayEnabled = false
    @AppStorage(UserDefaults.Key.SlowRetrospectiveCorrectionEnabled.rawValue) private var isSlowRetrospectiveCorrectionEnabled = false
    @AppStorage(UserDefaults.Key.NegativeIOBClampEnabled.rawValue) private var isNegativeIOBClampEnabled = false
    @AppStorage(UserDefaults.autoStartScheduledPresetsKey) private var isAutoStartScheduledPresetsEnabled = false
    var automaticDosingStrategy: AutomaticDosingStrategy

    public var body: some View {
        ScrollView {
            VStack(alignment: .center, spacing: 12) {
                Text(NSLocalizedString("Algorithm Experiments", comment: "Navigation title for algorithms experiments screen"))
                    .font(.headline)
                VStack {
                    Text("⚠️").font(.largeTitle)
                    Text("Caution")
                }
                Divider()
                VStack(alignment: .leading, spacing: 12) {
                    Text(NSLocalizedString("Algorithm Experiments are optional modifications to the Loop Algorithm. These modifications are less tested than the standard Loop Algorithm, so please use carefully.", comment: "Algorithm Experiments description."))
                    Text(NSLocalizedString("In future versions of Loop these experiments may change, end up as standard parts of the Loop Algorithm, or be removed from Loop entirely. Please follow along in the Loop Zulip chat to stay informed of possible changes to these features.", comment: "Algorithm Experiments description second paragraph."))
                }
                .foregroundColor(.secondary)

                Divider()
                NavigationLink(destination: GuardAndRunwaySelectionView(isGuardAndRunwayEnabled: $isGuardAndRunwayEnabled)) {
                    ExperimentRow(
                        name: NSLocalizedString("Guard + Runway v2", comment: "Title of guard and runway experiment, second version"),
                        enabled: isGuardAndRunwayEnabled)
                }
                NavigationLink(destination: SlowRetrospectiveCorrectionSelectionView(isSlowRetrospectiveCorrectionEnabled: $isSlowRetrospectiveCorrectionEnabled)) {
                    ExperimentRow(
                        name: NSLocalizedString("Slow Retrospective Correction", comment: "Title of slow retrospective correction experiment"),
                        enabled: isSlowRetrospectiveCorrectionEnabled)
                }
                NavigationLink(destination: GlucoseBasedApplicationFactorSelectionView(isGlucoseBasedApplicationFactorEnabled: $isGlucoseBasedApplicationFactorEnabled, automaticDosingStrategy: automaticDosingStrategy)) {
                    ExperimentRow(
                        name: NSLocalizedString("Glucose Based Partial Application", comment: "Title of glucose based partial application experiment"),
                        enabled: isGlucoseBasedApplicationFactorEnabled && automaticDosingStrategy == .automaticBolus)
                }
                NavigationLink(destination: IntegralRetrospectiveCorrectionSelectionView(isIntegralRetrospectiveCorrectionEnabled: $isIntegralRetrospectiveCorrectionEnabled)) {
                    ExperimentRow(
                        name: NSLocalizedString("Integral Retrospective Correction", comment: "Title of integral retrospective correction experiment"),
                        enabled: isIntegralRetrospectiveCorrectionEnabled)
                }
                NavigationLink(destination: NegativeIOBClampSelectionView(isNegativeIOBClampEnabled: $isNegativeIOBClampEnabled)) {
                    ExperimentRow(
                        name: NSLocalizedString("Negative IOB Clamp", comment: "Title of negative IOB clamp experiment"),
                        enabled: isNegativeIOBClampEnabled)
                }
                NavigationLink(destination: AutoStartScheduledPresetsSelectionView(isAutoStartScheduledPresetsEnabled: $isAutoStartScheduledPresetsEnabled)) {
                    ExperimentRow(
                        name: NSLocalizedString("Auto-Start Scheduled Presets", comment: "Title of auto-start scheduled presets experiment"),
                        enabled: isAutoStartScheduledPresetsEnabled)
                }
                Text(NSLocalizedString("About 2 weeks with the same setup is a good amount of time to see a change in outcomes such as time in range and lows. Over just a few days, ordinary day-to-day variation can hide or exaggerate the effect.", comment: "Suggested length of time to try an algorithm experiment setup."))
                    .font(.footnote)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Spacer()
            }
            .padding()
        }
        .navigationBarTitleDisplayMode(.inline)
    }
}

public struct NegativeIOBClampSelectionView: View {
    @Binding var isNegativeIOBClampEnabled: Bool

    public var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                Text(NSLocalizedString("Negative IOB Clamp", comment: "Title for negative IOB clamp experiment description"))
                    .font(.headline)
                    .padding(.bottom, 20)

                Divider()

                Text(NSLocalizedString("Active insulin (IOB) goes negative when Loop has delivered less than your scheduled basal, for example after a suspension or low temp basals.\n\nWithout this experiment, Loop forecasts that missing insulin as a future rise in glucose, and may give more insulin to cover it. With it, while IOB is negative, the forecast does not let the insulin effect add a rise beyond the current point, and negative IOB does not add room under your maximum active insulin limit.\n\nThe result is less insulin, or the same, never more. It has no effect while IOB is zero or positive.", comment: "Description of Negative IOB Clamp experiment."))
                    .foregroundColor(.secondary)
                Divider()

                Toggle(NSLocalizedString("Enable Negative IOB Clamp", comment: "Title for Negative IOB Clamp toggle"), isOn: $isNegativeIOBClampEnabled)
                    .padding(.top, 20)
            }
            .padding()
        }
        .navigationBarTitleDisplayMode(.inline)
    }
}
public struct AutoStartScheduledPresetsSelectionView: View {
    @Binding var isAutoStartScheduledPresetsEnabled: Bool

    public var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                Text(NSLocalizedString("Auto-Start Scheduled Presets", comment: "Title for auto-start scheduled presets experiment description"))
                    .font(.headline)
                    .padding(.bottom, 20)

                Divider()

                Text(NSLocalizedString("Without this experiment, a preset with a schedule only sends a reminder at its start time, and starts when you tap Yes, Start Now.\n\nWith it, Loop starts a scheduled preset by itself on the first loop after its start time, without asking, ending any active preset. If no loop runs within 15 minutes of the start time, that occurrence is skipped. If you end the preset, it is not started again until its next scheduled time.\n\nBefore the start time, Loop already doses toward the preset's correction range for the forecast points after the start time, up to about 6 hours ahead. The forecast uses the preset's correction range only until the preset's end. Its insulin needs setting takes effect when it starts.", comment: "Description of auto-start scheduled presets experiment."))
                    .foregroundColor(.secondary)
                Divider()

                Toggle(NSLocalizedString("Enable Auto-Start Scheduled Presets", comment: "Title for auto-start scheduled presets toggle"), isOn: $isAutoStartScheduledPresetsEnabled)
                    .padding(.top, 20)
            }
            .padding()
        }
        .navigationBarTitleDisplayMode(.inline)
    }
}

extension UserDefaults {
    fileprivate enum Key: String {
        case GlucoseBasedApplicationFactorEnabled = "com.loopkit.algorithmExperiments.glucoseBasedApplicationFactorEnabled"
        case IntegralRetrospectiveCorrectionEnabled = "com.loopkit.algorithmExperiments.integralRetrospectiveCorrectionEnabled"
        case GuardAndRunwayEnabled = "com.loopkit.algorithmExperiments.guardAndRunwayEnabled"
        case SlowRetrospectiveCorrectionEnabled = "com.loopkit.algorithmExperiments.slowRetrospectiveCorrectionEnabled"
        case NegativeIOBClampEnabled = "com.loopkit.algorithmExperiments.negativeIOBClampEnabled"
    }

    var glucoseBasedApplicationFactorEnabled: Bool {
        get {
            bool(forKey: Key.GlucoseBasedApplicationFactorEnabled.rawValue) as Bool
        }
        set {
            set(newValue, forKey: Key.GlucoseBasedApplicationFactorEnabled.rawValue)
        }
    }

    var integralRetrospectiveCorrectionEnabled: Bool {
        get {
            bool(forKey: Key.IntegralRetrospectiveCorrectionEnabled.rawValue) as Bool
        }
        set {
            set(newValue, forKey: Key.IntegralRetrospectiveCorrectionEnabled.rawValue)
        }
    }

    var negativeIOBClampEnabled: Bool {
        get {
            bool(forKey: Key.NegativeIOBClampEnabled.rawValue) as Bool
        }
        set {
            set(newValue, forKey: Key.NegativeIOBClampEnabled.rawValue)
        }
    }

    var guardAndRunwayEnabled: Bool {
        get {
            bool(forKey: Key.GuardAndRunwayEnabled.rawValue) as Bool
        }
        set {
            set(newValue, forKey: Key.GuardAndRunwayEnabled.rawValue)
        }
    }

    var slowRetrospectiveCorrectionEnabled: Bool {
        get {
            bool(forKey: Key.SlowRetrospectiveCorrectionEnabled.rawValue) as Bool
        }
        set {
            set(newValue, forKey: Key.SlowRetrospectiveCorrectionEnabled.rawValue)
        }
    }

}
