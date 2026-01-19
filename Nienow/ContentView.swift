//
//  ContentView.swift
//  Nienow
//
//  Created by Luciano Sclovsky on 15/01/26.
//

import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @StateObject private var vm = ProjectorViewModel()
    @State private var showImporter = false
    @State private var errorText: String?

    var body: some View {
        VStack(spacing: 0) {
            DomeProjectorView(vm: vm)
                .overlay(alignment: .topLeading) {
                    if let errorText {
                        Text(errorText)
                            .padding(8)
                            .background(.black.opacity(0.7))
                            .foregroundStyle(.white)
                            .cornerRadius(8)
                            .padding()
                    }
                }

            Divider()

            HStack(spacing: 12) {
                Button("Abrir PDF") { showImporter = true }

                Text("Fisheye")
                Slider(
                    value: Binding(
                        get: { Double(vm.calibration.fisheyeStrength) },
                        set: { vm.calibration.fisheyeStrength = Float($0) }
                    ),
                    in: 0.5...2.0
                )
                .frame(width: 220)

                Text("Rot")
                Slider(
                    value: Binding(
                        get: { Double(vm.calibration.preRotateRadians) },
                        set: { vm.calibration.preRotateRadians = Float($0) }
                    ),
                    in: -3.14...3.14
                )
                .frame(width: 220)

                Spacer()

                Button("Full Rect") {
                    vm.calibration.normalizedOutputRect = CGRect(x: 0, y: 0, width: 1, height: 1)
                }

                Button("Topo Esq") {
                    vm.calibration.normalizedOutputRect = CGRect(x: 0, y: 0, width: 0.6, height: 0.6)
                }
            }
            .padding(10)
        }
        .fileImporter(
            isPresented: $showImporter,
            allowedContentTypes: [UTType.pdf],
            allowsMultipleSelection: false
        ) { result in
            Task { @MainActor in
                do {
                    let url = try result.get().first!

                    // ✅ IMPORTANTÍSSIMO no macOS sandbox
                    let didStart = url.startAccessingSecurityScopedResource()
                    defer {
                        if didStart { url.stopAccessingSecurityScopedResource() }
                    }

                    try await vm.open(url: url)
                    errorText = nil
                } catch {
                    errorText = error.localizedDescription
                }
            }
        }
    }
}
