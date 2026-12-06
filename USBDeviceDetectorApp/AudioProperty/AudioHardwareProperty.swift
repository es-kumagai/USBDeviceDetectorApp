//
//  AudioHardwareProperty.swift
//  USBDeviceDetectorApp
//
//  Created by Tomohiro Kumagai on 2021/11/18.
//

import CoreAudio

/// An address for a property of the CoreAudio hardware system object.
///
/// The app queries the system object at the predefined device-list address to enumerate current devices.
final class AudioHardwareProperty : AudioProperty {
    
    /// The global device-list property containing a sequence of CoreAudio object IDs.
    static let devices = AudioHardwareProperty(selector: kAudioHardwarePropertyDevices)
}
