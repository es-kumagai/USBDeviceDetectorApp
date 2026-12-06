//
//  DeviceMatchingPatternItem.swift
//  USBDeviceDetectorApp
//
//  Created by Tomohiro Kumagai on 2021/11/24.
//

/// The device attributes that a conditional selection rule can compare.
extension USBDetection.DeviceMatchingPattern {
    
    /// The CoreAudio attribute and expected value in a conditional match.
    ///
    /// The same item can be used in an inclusion or exclusion rule. Name-based items read the live device name
    /// when the rule is evaluated.
    enum Item {
        
        /// The associated CoreAudio object ID to compare for equality.
        case objectID(AudioDevice.ObjectID)
        /// The associated string to compare with the beginning of the device name.
        case namePrefix(String)
        /// The associated string to compare with the entire device name.
        case name(String)
    }
}

/// The stored attribute identifier and string value for an item.
extension USBDetection.DeviceMatchingPattern.Item : Codable {

    /// Creates an item by reading its attribute identifier and string value.
    ///
    /// - Parameter decoder: The decoder positioned at the item dictionary.
    /// - Throws: A decoding error for missing fields, an unknown key, a non-string value, or an object ID string
    ///   that cannot be converted to `AudioDevice.ObjectID`.
    init(from decoder: Decoder) throws {
        
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let value = try container.decode(String.self, forKey: .value)
        
        switch try container.decode(ItemKey.self, forKey: .key) {
            
        case .objectID:
            guard let value = AudioDevice.ObjectID(value) else {
                throw DecodingError.typeMismatch(AudioDevice.ObjectID.self, .init(codingPath: [CodingKeys.value], debugDescription: "Expected type is \(AudioDevice.ObjectID.self), but actual is \(type(of: value))."))
            }
            self = .objectID(value)
            
        case .namePrefix:
            self = .namePrefix(value)
            
        case .name:
            self = .name(value)
        }
    }
    
    /// Encodes the attribute identifier and associated value, using a decimal string for an object ID.
    ///
    /// - Parameter encoder: The encoder positioned at the item dictionary.
    /// - Throws: An encoding error reported while writing either field.
    func encode(to encoder: Encoder) throws {
        
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(ItemKey(from: self), forKey: .key)

        switch self {
            
        case .objectID(let objectID):
            try container.encode(String(objectID), forKey: .value)

        case .namePrefix(let name), .name(let name):
            try container.encode(name, forKey: .value)
        }
    }
}

/// Compatibility definitions for the persisted item fields and attribute names.
private extension USBDetection.DeviceMatchingPattern.Item {

    /// The stored identifier for a compared device attribute.
    ///
    /// The raw value determines how a decoded string value is interpreted.
    enum ItemKey : String, Codable {
    
        /// The attribute whose value is parsed as a CoreAudio object ID.
        case objectID = "Object ID"
        /// The attribute whose value is tested as a device name prefix.
        case namePrefix = "Name Prefix"
        /// The attribute whose value is tested as an exact device name.
        case name = "Name"
        
        /// Creates the stored identifier for an item's attribute.
        ///
        /// - Parameter item: The item whose case selects the attribute name.
        init(from item: USBDetection.DeviceMatchingPattern.Item) {
            
            switch item {
                
            case .objectID:
                self = .objectID
                
            case .namePrefix:
                self = .namePrefix
                
            case .name:
                self = .name
            }
        }
    }
    
    /// The field names in a persisted rule item.
    ///
    /// A stored item supplies both fields as strings. The key controls how the value is interpreted.
    enum CodingKeys : String, CodingKey {
        
        /// The required attribute identifier.
        case key = "Key"
        /// The required string for the comparison.
        case value = "Value"
    }
}

/// Evaluation of a selection pattern against a single CoreAudio device.
extension USBDetection.DeviceMatchingPattern {
    
    /// Evaluates the unconditional decision or compares the specified device attribute.
    ///
    /// - Parameter device: The device to evaluate. Name comparisons read its CoreAudio name and can trap on a failed read.
    /// - Returns: Whether the device passes this rule, with exclusion rules inverting the associated comparison.
    func matching(to device: AudioDevice) -> Bool {
        
        switch self {
            
        case .matchAll:
            return true
            
        case .notMatchAny:
            return false
            
        case .match(.objectID(let objectID)):
            return device.objectID == objectID

        case .match(.namePrefix(let prefix)):
            return device.name.hasPrefix(prefix)

        case .match(.name(let name)):
            return device.name == name
            
        case .unmatch(.objectID(let objectID)):
            return device.objectID != objectID

        case .unmatch(.namePrefix(let prefix)):
            return !device.name.hasPrefix(prefix)

        case .unmatch(.name(let name)):
            return device.name != name
        }
    }
}

/// The readable form of an item for activity messages.
extension USBDetection.DeviceMatchingPattern.Item : CustomStringConvertible {
    
    /// The text describing the compared attribute and its associated value.
    var description: String {
        
        switch self {
            
        case .name(let name):
            return "the device named '\(name)'"
            
        case .namePrefix(let prefix):
            return "devices with a name begins with '\(prefix)'"
            
        case .objectID(let id):
            return "the object ID is \(id)"
        }
    }
}
