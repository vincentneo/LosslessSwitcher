//
//  MediaRemoteController.swift
//  LosslessSwitcher
//
//  Created by Vincent Neo on 1/5/22.
//

import Cocoa
//import Combine
//import PrivateMediaRemote
import MediaRemoteAdapter

fileprivate let kMusicAppBundle = "com.apple.Music"

class MediaRemoteController {
    
    private var controller: MediaController?
    private weak var outputDevices: OutputDevices?
    private var pendingTrackWorkItem: DispatchWorkItem?
    private var workspaceObservers: [NSObjectProtocol] = []
    private var appTerminateObserver: NSObjectProtocol?
    
    init(outputDevices: OutputDevices) {
        self.outputDevices = outputDevices
        registerLifecycleObservers()
        
        if isMusicRunning() {
            startListeningIfNeeded()
        }
    }
    
    deinit {
        removeObservers()
        stopListeningIfNeeded()
    }
    
    private func isMusicRunning() -> Bool {
        !NSRunningApplication.runningApplications(withBundleIdentifier: kMusicAppBundle).isEmpty
    }
    
    private func startListeningIfNeeded() {
        guard controller == nil else { return }
        
        let controller = MediaController()
        controller.onTrackInfoReceived = { [weak self] trackInfo in
            self?.handleTrackInfo(trackInfo)
        }
        self.controller = controller
        controller.startListening()
    }
    
    private func stopListeningIfNeeded() {
        pendingTrackWorkItem?.cancel()
        pendingTrackWorkItem = nil
        
        controller?.onTrackInfoReceived = nil
        controller?.stopListening()
        controller = nil
        
        outputDevices?.cancelTimer()
    }
    
    private func handleTrackInfo(_ trackInfo: TrackInfo?) {
        guard let trackInfo,
              trackInfo.payload.bundleIdentifier == kMusicAppBundle,
              trackInfo.payload.isPlaying != false else {
            return
        }
        
        print("track \(trackInfo.payload.uniqueIdentifier) \(trackInfo.payload.title ?? "nil")")
        
        pendingTrackWorkItem?.cancel()
        let workItem = DispatchWorkItem { [weak self] in
            guard let self, self.controller != nil, let outputDevices = self.outputDevices else {
                return
            }
            outputDevices.trackDidChange(trackInfo)
        }
        pendingTrackWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + 1, execute: workItem)
    }
    
    private func registerLifecycleObservers() {
        let workspaceCenter = NSWorkspace.shared.notificationCenter
        
        let launchObserver = workspaceCenter.addObserver(
            forName: NSWorkspace.didLaunchApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard Self.isMusicNotification(notification) else { return }
            self?.startListeningIfNeeded()
        }
        
        let terminateObserver = workspaceCenter.addObserver(
            forName: NSWorkspace.didTerminateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard let self, Self.isMusicNotification(notification), !self.isMusicRunning() else {
                return
            }
            self.stopListeningIfNeeded()
        }
        
        workspaceObservers = [launchObserver, terminateObserver]
        
        appTerminateObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.willTerminateNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.stopListeningIfNeeded()
        }
    }
    
    private static func isMusicNotification(_ notification: Notification) -> Bool {
        let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
        return app?.bundleIdentifier == kMusicAppBundle
    }
    
    private func removeObservers() {
        let workspaceCenter = NSWorkspace.shared.notificationCenter
        for observer in workspaceObservers {
            workspaceCenter.removeObserver(observer)
        }
        workspaceObservers.removeAll()
        
        if let appTerminateObserver {
            NotificationCenter.default.removeObserver(appTerminateObserver)
            self.appTerminateObserver = nil
        }
    }
    
}
