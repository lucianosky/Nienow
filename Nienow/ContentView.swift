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
                .overlay {
                    KeyEventView { event in
                        switch event.keyCode {
                        case 123: // ←
                            vm.previousPage()
                        case 124: // →
                            vm.nextPage()
                        default:
                            break
                        }
                    }
                    .frame(width: 0, height: 0)
                }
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

            HStack(spacing: 14) {
                Button("Abrir PDF") { showImporter = true }

                // Slider 1: quadrado menor (100% -> diminui)
                Text("Quadrado")
                Slider(
                    value: Binding(
                        get: { Double(vm.calibration.innerSquareScale) },
                        set: { vm.calibration.innerSquareScale = Float($0) }
                    ),
                    in: 0.20...1.0
                )
                .frame(width: 240)
                Text("\(Int(vm.calibration.innerSquareScale * 100))%")
                    .monospacedDigit()
                    .frame(width: 52, alignment: .leading)

                // Slider 2: tamanho relativo das 4 projeções
                Text("Tiles")
                Slider(
                    value: Binding(
                        get: { Double(vm.calibration.tileScale) },
                        set: { vm.calibration.tileScale = Float($0) }
                    ),
                    in: 0.20...0.95
                )
                .frame(width: 240)

                // (Extra útil) squash inicial — opcional, mas recomendo manter pra você testar no domo depois.
                Text("Squash")
                Slider(
                    value: Binding(
                        get: { Double(vm.calibration.tileSquash) },
                        set: { vm.calibration.tileSquash = Float($0) }
                    ),
                    in: 0.0...0.35
                )
                .frame(width: 200)
                
                Button("◀︎ Anterior") {
                    vm.previousPage()
                }
                .disabled(vm.currentPage == 0)

                Button("Próximo ▶︎") {
                    vm.nextPage()
                }
                .disabled(vm.currentPage + 1 >= vm.pageCount)

                Text("Página \(vm.currentPage + 1) / \(max(vm.pageCount, 1))")
                    .monospacedDigit()
                    .foregroundStyle(.secondary)

                Spacer()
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

                    // sandbox macOS
                    let didStart = url.startAccessingSecurityScopedResource()
                    defer { if didStart { url.stopAccessingSecurityScopedResource() } }

                    try await vm.open(url: url)
                    errorText = nil
                } catch {
                    errorText = error.localizedDescription
                }
            }
        }
    }
}
