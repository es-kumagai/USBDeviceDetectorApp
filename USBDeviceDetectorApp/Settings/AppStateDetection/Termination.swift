//
//  Termination.swift
//  USBDeviceDetectorApp
//  
//  Created by Tomohiro Kumagai on 2022/10/18
//  
//

/// The per-application entry used in sleep-time settings.
extension AppStateDetection {
    
    /// A request to terminate instances of one application.
    ///
    /// The app looks up running instances by bundle identifier and uses the flag to choose a normal or forced request.
    struct Termination {
        
        /// The bundle identifier used to find the running applications.
        var bundleIdentifier: String
        /// Whether to request forced termination. Missing persisted flags decode as `false`.
        var force: Bool
    }
}

/// The keyed representation of an application termination entry.
extension AppStateDetection.Termination : Codable {
    
    /// Creates an entry from a bundle identifier and an optional force flag.
    ///
    /// - Parameter decoder: The decoder positioned at the termination dictionary.
    /// - Throws: A decoding error when the identifier is missing or invalid, or the force flag is present with an invalid value.
    init(from decoder: Decoder) throws {
        
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        bundleIdentifier = try container.decode(String.self, forKey: .bundleIdentifier)
        
        switch container.contains(.force) {
            
        case true:
            force = try container.decode(Bool.self, forKey: .force)
            
        case false:
            force = false
        }
    }
    
    /// Encodes the bundle identifier and the force flag, including a `false` flag.
    ///
    /// - Parameter encoder: The encoder positioned at the termination dictionary.
    /// - Throws: An encoding error reported while writing either field.
    func encode(to encoder: Encoder) throws {
        
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(bundleIdentifier, forKey: .bundleIdentifier)
        try container.encode(force, forKey: .force)
    }
}

/// The text format used to describe the entry in activity messages.
extension AppStateDetection.Termination : CustomStringConvertible {
    
    /// The bundle identifier followed by ` (force)` when forced termination is requested.
    var description: String {
        
        switch force {
            
        case true:
            return "\(bundleIdentifier) (force)"

        case false:
            return "\(bundleIdentifier)"
        }
    }
}

/// Compatibility keys for a persisted termination entry.
private extension AppStateDetection.Termination {
    
    /// Keys for the app identifier and termination mode.
    ///
    /// The raw key spelling `Fource` belongs to the stored format and is used on every write.
    enum CodingKeys : String, CodingKey {
        
        /// The required string identifying the application.
        case bundleIdentifier = "Bundle Identifier"
        /// The Boolean flag whose missing value defaults to normal termination.
        case force = "Fource"
    }
}
