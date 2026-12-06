//
//  USBDetection.swift
//  USBDeviceDetectorApp
//  
//  Created by Tomohiro Kumagai on 2022/10/17
//  
//

/// The trigger and target selection settings for USB-driven mute control.
///
/// The app compares one configured name with CoreAudio devices at startup and with USB devices at runtime.
/// The patterns select which CoreAudio devices can receive the resulting mute requests.
struct USBDetection {
    
    /// The top-level UserDefaults key for the USB detection dictionary.
    static let configurationKey = "USB Detection"
    
    /// An array of required selection rules for a CoreAudio device.
    typealias DeviceMatchingPatterns = Array<DeviceMatchingPattern>
    
    /// The exact trigger name, or `nil` when no device should be recognized as the trigger.
    var triggerDeviceName: String?
    /// The conditions each target must satisfy. An empty array matches every candidate.
    var deviceMatchingPatterns: DeviceMatchingPatterns
}

/// The persisted dictionary format for trigger and target selection settings.
extension USBDetection : Codable {
    
    /// Creates USB detection settings from the two required dictionary keys.
    ///
    /// The trigger key can carry a nil value. An absent trigger key fails decoding.
    ///
    /// - Parameter decoder: The decoder positioned at the USB detection dictionary.
    /// - Throws: A decoding error if either key is absent, a value has the wrong type, or a pattern fails to decode.
    init(from decoder: Decoder) throws {
        
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        triggerDeviceName = try container.decode(String?.self, forKey: .triggerDeviceName)
        deviceMatchingPatterns = try container.decode(DeviceMatchingPatterns.self, forKey: .deviceMatchingPatterns)
    }
    
    /// Encodes the trigger value and all target patterns, including a nil trigger or empty pattern array.
    ///
    /// - Parameter encoder: The encoder positioned at the USB detection dictionary.
    /// - Throws: An encoding error reported while writing the fields or their contents.
    func encode(to encoder: Encoder) throws {
        
        var container = encoder.container(keyedBy: CodingKeys.self)

        try container.encode(triggerDeviceName, forKey: .triggerDeviceName)
        try container.encode(deviceMatchingPatterns, forKey: .deviceMatchingPatterns)
    }
}

/// The property-list keys for USB detection settings.
private extension USBDetection {
    
    /// The persisted names of the two USB detection fields.
    ///
    /// Both raw names are used as required keys by the decoder.
    enum CodingKeys : String, CodingKey {
        
        /// The optional string encoded at a required trigger key.
        case triggerDeviceName = "Trigger Device Name"
        /// The array of rules used for audio-device selection.
        case deviceMatchingPatterns = "Device Matching Patterns"
    }
}
