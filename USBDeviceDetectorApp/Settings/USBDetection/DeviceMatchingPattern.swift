//
//  DeviceMatchingPattern.swift
//  USBDeviceDetectorApp
//
//  Created by Tomohiro Kumagai on 2021/11/24.
//

/// The rule type used to select audio-device candidates.
extension USBDetection {
    
    /// A single inclusion or exclusion rule for a CoreAudio device.
    ///
    /// Rules either decide unconditionally or test one matching item. The controller requires every rule in a sequence to pass.
    enum DeviceMatchingPattern {
        
        /// An unconditional match for any device.
        case matchAll
        /// An unconditional rejection for any device.
        case notMatchAny
        /// A match when the device satisfies the associated item.
        case match(Item)
        /// A match when the device fails the associated item's condition.
        case unmatch(Item)
    }
}

/// The persisted method-and-item representation of a selection rule.
extension USBDetection.DeviceMatchingPattern : Codable {

    /// Decodes a rule from a method and a required item key.
    ///
    /// Unconditional methods require a nil item value. Conditional methods require a populated item.
    ///
    /// - Parameter decoder: The decoder positioned at the pattern dictionary.
    /// - Throws: A decoding error for missing or malformed fields, an unrecognized method, or an incompatible method and item.
    init(from decoder: Decoder) throws {
        
        let container = try decoder.container(keyedBy: CodingKeys.self)

        let method = try container.decode(MethodKey.self, forKey: .method)
        let item = try container.decode(Item?.self, forKey: .item)
        
        switch (method, item) {
            
        case (.matchAll, nil):
            self = .matchAll
            
        case (.notMatchAny, nil):
            self = .notMatchAny
            
        case (.notMatchAny, _?), (.matchAll, _?):
            throw DecodingError.dataCorruptedError(forKey: .item, in: container, debugDescription: "An item is associated with the method.")
            
        case (.match, let item?):
            self = .match(item)
            
        case (.unmatch, let item?):
            self = .unmatch(item)
            
        case (.match, nil), (.unmatch, nil):
            throw DecodingError.dataCorruptedError(forKey: .item, in: container, debugDescription: "No item is associated with the method.")
        }
    }
    
    /// Encodes the method and writes the item for conditional rules.
    ///
    /// Unconditional rules omit the item key. The current decoder requires that key for all methods, so its own encoded output
    /// for an unconditional rule fails to decode.
    ///
    /// - Parameter encoder: The encoder positioned at the pattern dictionary.
    /// - Throws: An encoding error reported while writing the method or the item.
    func encode(to encoder: Encoder) throws {
        
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(MethodKey(from: self), forKey: .method)
        
        switch self {
            
        case .matchAll, .notMatchAny:
            break

        case .match(let item), .unmatch(let item):
            try container.encode(item as Optional, forKey: .item)
        }
    }
}

/// The keys and method names used by the stored selection rule.
private extension USBDetection.DeviceMatchingPattern {

    /// Field names for the stored rule.
    ///
    /// Both fields are read by the decoder, and the encoder omits the item for an unconditional rule.
    enum CodingKeys : String, CodingKey {
        
        /// The string identifying the operation the rule performs.
        case method = "Method"
        /// The item field read as an optional value.
        case item = "Item"
    }
    
    /// The set of persisted selection method names.
    ///
    /// Each raw string identifies a rule independently of the associated item it may carry.
    enum MethodKey : String, Codable {
    
        /// The stored name for the unconditional match.
        case matchAll = "Match All"
        /// The stored name for the unconditional rejection.
        case notMatchAny = "Not Match Any"
        /// The stored name for an inclusion test.
        case match = "Match"
        /// The stored name for an exclusion test.
        case unmatch = "Unmatch"
        
        /// Creates the method identifier corresponding to a selection rule.
        ///
        /// - Parameter item: The rule whose case determines the stored method name.
        init(from item: USBDetection.DeviceMatchingPattern) {
            
            switch item {
                
            case .matchAll:
                self = .matchAll
                
            case .notMatchAny:
                self = .notMatchAny
                
            case .match:
                self = .match
                
            case .unmatch:
                self = .unmatch
            }
        }
    }
}

/// The readable form of a rule for activity messages.
extension USBDetection.DeviceMatchingPattern : CustomStringConvertible {

    /// A sentence stating what the rule matches or excludes.
    var description: String {
        
        switch self {
            
        case .matchAll:
            return "Matches all."
            
        case .notMatchAny:
            return "Matches nothing."
            
        case .match(let item):
            return "Matches \(item)."
            
        case .unmatch(let item):
            return "Doesn't match \(item)."
        }
    }
}

/// Conjunctive matching for a sequence of audio-device selection rules.
extension Sequence where Element == USBDetection.DeviceMatchingPattern {
    
    /// Tests the device against each rule until one fails.
    ///
    /// - Parameter device: The CoreAudio device to compare against each pattern.
    /// - Returns: `true` when every rule passes, including for an empty sequence.
    func matching(to device: AudioDevice) -> Bool {
        
        allSatisfy { $0.matching(to: device) }
    }
}
