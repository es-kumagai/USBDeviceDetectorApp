//
//  MutableAudioDeviceController.swift
//  USBDeviceDetectorApp
//
//  Created by Tomohiro Kumagai on 2021/11/19.
//

import CoreAudio

/// A controller for selecting and muting CoreAudio input devices.
///
/// The controller combines live device capabilities with candidate IDs and configured patterns. It keeps the last
/// requested mute state in memory and writes to the current targets individually.
final class MutableAudioDeviceController {
    
    /// An array of CoreAudio device object IDs.
    typealias AudioDeviceIDs = Array<AudioDevice.ObjectID>
    /// An array of CoreAudio device handles.
    typealias AudioDevices = Array<AudioDevice>

    /// The controller type used for hardware-wide device enumeration.
    static var audioObjectController = AudioObjectController.self
    
    /// The candidate object IDs allowed to receive a mute request.
    var targetDeviceIDs: AudioDeviceIDs
    /// The patterns each target must satisfy. An empty array imposes no pattern restrictions.
    var deviceMatchingPatterns: USBDetection.DeviceMatchingPatterns
    
    /// The last requested mute state, initially `true` and updated before enumeration or writes.
    private(set) var currentMuteState: Bool = true
    
    /// Creates an audio controller with explicitly selected candidate IDs.
    ///
    /// - Parameters:
    ///   - targetDeviceIDs: The IDs to permit when the corresponding devices are present and writable.
    ///   - deviceMatchingPatterns: The additional rules applied to the candidates. Defaults to no pattern restrictions.
    init(targetDeviceIDs: AudioDeviceIDs, deviceMatchingPatterns: USBDetection.DeviceMatchingPatterns = []) {
        
        self.targetDeviceIDs = targetDeviceIDs
        self.deviceMatchingPatterns = deviceMatchingPatterns
    }
    
    /// Creates a controller seeded with the current mute-capable device IDs.
    ///
    /// - Parameter deviceMatchingPatterns: The additional rules applied to the candidates. Defaults to no pattern restrictions.
    /// - Throws: An error from querying the CoreAudio device list.
    convenience init(deviceMatchingPatterns: USBDetection.DeviceMatchingPatterns = []) throws {
    
        try self.init(targetDeviceIDs: Self.currentMutableDeviceIDs, deviceMatchingPatterns: deviceMatchingPatterns)
    }
    
    /// Creates a controller seeded with the IDs of current mute-capable devices whose names match.
    ///
    /// - Parameters:
    ///   - names: The exact CoreAudio names used for the initial ID selection.
    ///   - deviceMatchingPatterns: The additional rules applied when evaluating targets. Defaults to no pattern restrictions.
    /// - Throws: An error from querying the CoreAudio device list.
    convenience init(targetDevicesByNames names: Array<String>, deviceMatchingPatterns: USBDetection.DeviceMatchingPatterns = []) throws {

        let targetDevices = try Self.devices(byNames: names)

        self.init(targetDeviceIDs: targetDevices.map(\.objectID), deviceMatchingPatterns: deviceMatchingPatterns)
    }
    
    /// Selects current mute-capable devices whose names occur in the supplied list.
    ///
    /// Reading a device name uses a forced CoreAudio accessor and can terminate the app on failure.
    ///
    /// - Parameter names: The exact CoreAudio device names to match.
    /// - Returns: The matching devices in enumeration order, or an empty array when none match.
    /// - Throws: An error from querying the CoreAudio device list.
    static func devices(byNames names: Array<String>) throws -> AudioDevices {
        
        try audioObjectController.devices
            .filter(\.canMute)
            .filter { names.contains($0.name) }
    }
    
    /// Finds IDs for current mute-capable devices whose names occur in the supplied list.
    ///
    /// - Parameter names: The exact CoreAudio device names to match.
    /// - Returns: The matched IDs in enumeration order, or an empty array when none match.
    /// - Throws: An error from querying the CoreAudio device list.
    static func deviceIDs(byNames names: Array<String>) throws -> AudioDeviceIDs {
        
        try devices(byNames: names).map(\.objectID)
    }
    
    /// The currently enumerated devices with a writable input mute property, or an empty array when none qualify.
    ///
    /// A failed writability query excludes that device.
    ///
    /// - Throws: An error from reading the CoreAudio device list.
    static var currentMutableDevices: AudioDevices {
        
        get throws {

            try audioObjectController.devices.filter(\.canMute)
        }
    }
    
    /// The IDs of the currently enumerated devices with a writable input mute property.
    ///
    /// The result is empty when no devices qualify.
    ///
    /// - Throws: An error from reading the CoreAudio device list.
    static var currentMutableDeviceIDs: AudioDeviceIDs {
        
        get throws {
            
            try currentMutableDevices.map(\.objectID)
        }
    }

    /// The currently enumerated mute-capable devices that pass every pattern and occur in the candidate ID list.
    ///
    /// The result can be empty. Name-based matching can trap on a failed name read.
    ///
    /// - Throws: An error from reading the CoreAudio device list.
    var currentTargetDevices: AudioDevices {

        get throws {

            try Self.currentMutableDevices
                .filter { deviceMatchingPatterns.matching(to: $0) }
                .filter { targetDeviceIDs.contains($0.objectID) }
        }
    }
        
    /// Replaces the candidate IDs with all currently enumerated mute-capable device IDs.
    ///
    /// - Throws: An error from querying the CoreAudio device list. The previous IDs remain stored if the query throws.
    func updateTargetDeviceIDsByCurrentMutableDevices() throws {
        
        targetDeviceIDs = try Self.currentMutableDeviceIDs
    }
    
    /// Replaces the candidate IDs with those of current mute-capable devices with matching names.
    ///
    /// - Parameter names: The exact CoreAudio names to select. An empty list clears the candidates.
    /// - Throws: An error from querying the CoreAudio device list. The previous IDs remain stored if the query throws.
    func updateTargetDeviceIDsByNames(_ names: Array<String>) throws {
        
        targetDeviceIDs = try Self.deviceIDs(byNames: names)
    }
    
    /// Reapplies the last requested mute state to the current targets.
    ///
    /// - Throws: An error from enumerating the current targets.
    func updateMuteState() throws {
    
        try updateMuteState(currentMuteState)
    }
    
    /// Records and applies a mute request to the current targets.
    ///
    /// - Parameter mute: `true` to request mute or `false` to request unmute.
    /// - Throws: An error from enumerating the current targets. The requested value is recorded before enumeration.
    func updateMuteState(_ mute: Bool) throws {
        
        switch mute {
            
        case true:
            try muteAll()
            
        case false:
            try unmuteAll()
        }
    }
    
    /// Records a mute request, then writes mute to each target and logs each write that returns.
    ///
    /// The request is retained even when there are no targets. A forced write or name-read failure can stop the app
    /// after some targets have already been changed.
    ///
    /// - Throws: An error from enumerating the current targets.
    func muteAll() throws {
        
        currentMuteState = true
        
        for device in try currentTargetDevices {
            
            device.muted = true
            activityLog("The device named '\(device.name)' has been muted.")
        }
    }
    
    /// Records an unmute request, then writes unmute to each target and logs each write that returns.
    ///
    /// The request is retained even when there are no targets. A forced write or name-read failure can stop the app
    /// after some targets have already been changed.
    ///
    /// - Throws: An error from enumerating the current targets.
    func unmuteAll() throws {
        
        currentMuteState = false

        for device in try currentTargetDevices {
            
            device.muted = false
            activityLog("The device named '\(device.name)' has been unmuted.")
        }
    }
}
