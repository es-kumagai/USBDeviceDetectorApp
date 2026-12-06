//
//  Configuration.swift
//  USBDeviceDetectorApp
//
//  Created by Tomohiro Kumagai on 2022/03/22.
//

import Foundation
import USBDeviceDetector

/// A snapshot of the two preference dictionaries used by the app.
///
/// Initialization reads the standard preferences domain. In-memory edits persist only when a writer updates that domain.
struct Configuration {
    
    /// The trigger name and rules for selecting audio devices.
    var usbDetection: USBDetection
    /// The rules for requesting application termination on Mac sleep.
    var appStateDetection: AppStateDetection
    
    /// Creates a snapshot by loading both supported dictionaries from standard preferences.
    ///
    /// - Throws: The current implementation propagates no errors. Invalid stored values can trap during conversion or decoding.
    init() throws {
        
        usbDetection = Self.usbDetectionInUserDefaults
        appStateDetection = Self.appStateDetectionInUserDefaults
    }
}

/// Directory-related error definitions retained alongside configuration.
extension Configuration {

    /// Errors describing configuration directory setup failures.
    ///
    /// The current UserDefaults-based loading and saving path has no directory setup step and does not emit these cases.
    enum ConfigurationError : Error {
        
        /// An expected directory path refers to something other than a directory.
        case folderPathIsNotDirectory
        /// Directory creation failed with the associated underlying error.
        case failedToCreateDirectory(Error)
    }
}

/// Serialization and access to the standard preferences domain.
extension Configuration {
    
    /// The standard preferences store used by both settings dictionaries.
    static let userDefaults = UserDefaults.standard
        
    /// The persisted USB detection dictionary.
    ///
    /// Reading an absent key returns no trigger and an empty pattern array. Writing replaces the entire dictionary.
    /// Serialization or decoding failures trap.
    static var usbDetectionInUserDefaults: USBDetection {
        
        get {
            
            guard let dictionary = userDefaults.object(forKey: USBDetection.configurationKey) else {
                
                return USBDetection(triggerDeviceName: nil, deviceMatchingPatterns: [])
            }

            let decoder = PropertyListDecoder()
            let data = try! PropertyListSerialization.data(fromPropertyList: dictionary, format: .xml, options: 0)
            
            return try! decoder.decode(USBDetection.self, from:
data)
        }
        
        set (patterns) {
            
            let encoder = PropertyListEncoder()
            
            let data = try! encoder.encode(patterns)
            let dictionary = try! PropertyListSerialization.propertyList(from: data, format: nil)

            userDefaults.set(dictionary, forKey: USBDetection.configurationKey)
        }
    }
    
    /// The persisted application state detection dictionary.
    ///
    /// Reading an absent key returns an empty termination list. Writing replaces the entire dictionary.
    /// Serialization or decoding failures trap.
    static var appStateDetectionInUserDefaults: AppStateDetection {
        
        get {
            
            guard let dictionary = userDefaults.object(forKey: AppStateDetection.configurationKey) else {
                
                return AppStateDetection(terminations: [])
            }

            let decoder = PropertyListDecoder()
            let data = try! PropertyListSerialization.data(fromPropertyList: dictionary, format: .xml, options: 0)
            
            return try! decoder.decode(AppStateDetection.self, from:
data)
        }
        
        set (patterns) {
            
            let encoder = PropertyListEncoder()
            
            let data = try! encoder.encode(patterns)
            let dictionary = try! PropertyListSerialization.propertyList(from: data, format: nil)

            userDefaults.set(dictionary, forKey: AppStateDetection.configurationKey)
        }
    }
    
    /// Writes the current USB and application state dictionaries to standard preferences in that order.
    ///
    /// - Throws: The current implementation propagates no errors. Encoding and property-list conversion failures trap.
    func save() throws {
        
        Self.usbDetectionInUserDefaults = usbDetection
        Self.appStateDetectionInUserDefaults = appStateDetection
    }
}
