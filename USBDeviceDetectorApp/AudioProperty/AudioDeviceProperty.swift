//
//  AudioDeviceProperty.swift
//  USBDeviceDetectorApp
//
//  Created by Tomohiro Kumagai on 2021/11/18.
//

import CoreAudio

/// An address for a CoreAudio device property.
///
/// The app uses the predefined input-scope mute address to select controllable devices and apply mute requests.
final class AudioDeviceProperty : AudioProperty {
    
    /// The mute flag of the main element in the input scope, represented as a `UInt32`.
    static let mute = AudioDeviceProperty(selector: kAudioDevicePropertyMute, scope: kAudioDevicePropertyScopeInput)
}
