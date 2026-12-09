//
//  MenuView.swift
//  LosslessSwitcher
//
//  Created by Vincent Neo on 23/6/25.
//

import SwiftUI

struct MenuView: View {
    
    @EnvironmentObject private var outputDevices: OutputDevices
    @EnvironmentObject private var defaults: Defaults

    private var bitDepthBinding: Binding<Bool> {
        Binding(
            get: { defaults.userPreferBitDepthDetection },
            set: { defaults.setPreferBitDepthDetection(newValue: $0) }
        )
    }

    private var selectedDeviceBinding: Binding<String?> {
        Binding(
            get: { outputDevices.selectedOutputDevice?.uid },
            set: { uid in
                outputDevices.selectedOutputDevice = uid.flatMap { uid in
                    outputDevices.outputDevices.first(where: { $0.uid == uid })
                }
                defaults.selectedDeviceUID = uid
            }
        )
    }

    var body: some View {
        VStack {
            ContentView()
            
            Divider()
            
            Picker("Menu Bar Shows", selection: $defaults.userPreferIconStatusBarItem) {
                Text("Icon").tag(true)
                Text("Sample Rate").tag(false)
            }

            // Toggles render as native menu items with checkmarks in `.menu` style;
            // an Image inside a Button label is dropped.
            Toggle("Bit Depth Switching", isOn: bitDepthBinding)

            Toggle("Prefer Closest Sample Rate Multiple", isOn: $defaults.userPreferSampleRateMultiples)

            Picker("Selected Device", selection: selectedDeviceBinding) {
                Text("Default Device").tag(String?.none)

                ForEach(outputDevices.outputDevices, id: \.uid) { device in
                    Text(device.name).tag(device.uid)
                }
            }
            
            Menu {
                Text("Version - \(currentVersion)")
                Text("Build - \(currentBuild)")
            } label: {
                Text("About")
            }
            
            Menu {
                Button("Select Script...") {
                    let panel = NSOpenPanel()
                    panel.canChooseFiles = true
                    panel.canChooseDirectories = false
                    panel.allowsMultipleSelection = false
                    panel.message = "Select a script that should be invoked when sample rate changes."
                    
                    panel.begin { response in
                        let path = panel.url?.path
                        DispatchQueue.main.async { [weak defaults] in
                            defaults?.shellScriptPath = path
                        }
                    }
                }
                
                Button("Clear Selection") {
                    defaults.shellScriptPath = nil
                }
                
                Text(defaults.shellScriptPath ?? "No selection")
                
            } label: {
                Text("Scripting")
            }
            
            Button {
                NSApp.terminate(self)
            } label: {
                Text("Quit LosslessSwitcher")
            }
        }
    }
}
