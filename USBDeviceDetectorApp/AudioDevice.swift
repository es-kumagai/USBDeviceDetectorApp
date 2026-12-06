//
//  AudioDevice.swift
//  USBDeviceDetectorApp
//
//  Created by Tomohiro Kumagai on 2021/11/17.
//

import CoreAudio

/// A CoreAudio device handle identified by its current audio object ID.
///
/// Each property access queries CoreAudio. The ID carries no ownership of the hardware and the device can disappear
/// between a capability check and a read or write. The convenience accessors force the results of those operations.
struct AudioDevice {
    
    /// The CoreAudio identifier type used for device handles.
    typealias ObjectID = AudioObjectID
    
    /// The CoreAudio object to query for this handle.
    let objectID: ObjectID
    
    /// Whether the input-scope mute property exists and CoreAudio reports that it can be written.
    var canMute: Bool {
    
        hasProperty(.mute) && isPropertySettable(.mute)
    }
    
    /// The input-scope mute state, read from or written to CoreAudio.
    ///
    /// A failed read or write, or an incompatible read payload, can terminate the app. Setting the property affects
    /// the hardware through CoreAudio and can be done on a constant handle.
    var muted: Bool {
        
        get {
            
            try! get(from: .mute).boolValue
        }
        
        nonmutating set(mute) {
            
            try! set(AudioObjectPropertyValue(mute), to: .mute)
        }
    }
    
    /// Whether the device exposes its human-readable name property.
    var hasName: Bool {
    
        hasProperty(.name)
    }
    
    /// The human-readable device name. A failed read can terminate the app.
    var name: String {
        
        try! get(from: .name).stringValue
    }
    
    /// Whether the device exposes a model-name property.
    var hasModelName: Bool {
        
        hasProperty(.modelName)
    }
    
    /// The name of the device model. A failed read can terminate the app.
    var modelName: String {
        
        try! get(from: .modelName).stringValue
    }
    
    /// Whether the device exposes a manufacturer property.
    var hasManufacturer: Bool {
        
        hasProperty(.manufacturer)
    }
    
    /// The manufacturer name. A failed read can terminate the app.
    var manufacturer: String {
        
        try! get(from: .manufacturer).stringValue
    }
    
    /// Whether the device exposes the element-name property.
    var hasElementName: Bool {
        
        hasProperty(.elementName)
    }
    
    /// The name of the main element in the global scope. A failed read can terminate the app.
    var elementName: String {
        
        try! get(from: .elementName).stringValue
    }
    
    /// Whether the category-name selector exists for the main element in the global scope.
    var hasCategoryName: Bool {
        
        hasProperty(.categoryName)
    }
    
    /// The string currently read from the element-name selector.
    ///
    /// The availability check queries the category-name selector. This accessor uses the same selector as `elementName`
    /// and can terminate the app if that read fails.
    var categoryName: String {
        
        try! get(from: .elementName).stringValue
    }
    
    /// Whether the number-name selector exists for the main element in the global scope.
    var hasNumberName: Bool {
        
        hasProperty(.numberName)
    }
    
    /// The string currently read from the element-name selector.
    ///
    /// The availability check queries the number-name selector. This accessor uses the same selector as `elementName`
    /// and can terminate the app if that read fails.
    var numberName: String {
        
        try! get(from: .elementName).stringValue
    }
    
    /// Whether the device exposes a hardware identification property.
    var hasIdentify: Bool {
        
        hasProperty(.identify)
    }
    
    /// The hardware identification flag as a CoreAudio `UInt32`. A failed read can terminate the app.
    var identify: UInt32 {
        
        try! get(from: .identify).number
    }
    
    /// Whether the device exposes a serial number property.
    var hasSerialNumber: Bool {
        
        hasProperty(.serialNumber)
    }
    
    /// The informational serial number supplied by the device. A failed read can terminate the app.
    var serialNumber: String {
        
        try! get(from: .serialNumber).stringValue
    }
    
    /// Whether the device exposes a firmware version property.
    var hasFirmwareVersion: Bool {
        
        hasProperty(.firmwareVersion)
    }
    
    /// The device's informational firmware version string. A failed read can terminate the app.
    var firmwareVersion: String {
        
        try! get(from: .firmwareVersion).stringValue
    }
}

/// CoreAudio property operations addressed to this device's object ID.
extension AudioDevice {
    
    /// Checks whether the device implements the specified device property.
    ///
    /// - Parameter property: The device property selector, scope, and element.
    /// - Returns: `true` if CoreAudio reports that the property exists.
    func hasProperty(_ property: AudioDeviceProperty) -> Bool {

        AudioObjectController.propertyExists(property, on: objectID)
    }
    
    /// Checks whether the device implements the specified audio-object property.
    ///
    /// - Parameter property: The audio-object property selector, scope, and element.
    /// - Returns: `true` if CoreAudio reports that the property exists.
    func hasProperty(_ property: AudioObjectProperty) -> Bool {

        AudioObjectController.propertyExists(property, on: objectID)
    }
    
    /// Checks whether CoreAudio allows writes to the specified device property.
    ///
    /// - Parameter property: The device property selector, scope, and element.
    /// - Returns: `true` if the property is writable. Returns `false` on query failure.
    func isPropertySettable(_ property: AudioDeviceProperty) -> Bool {
        
        do {

            return try AudioObjectController.propertySettable(property, on: objectID)
        }
        catch {
            
            return false
        }
    }
    
    /// Reads the raw value of a device property.
    ///
    /// - Parameter property: The device property selector, scope, and element.
    /// - Returns: The property bytes, empty when the size query fails or reports zero bytes.
    /// - Throws: `AudioObjectOperationError` if the property is absent or the data read fails.
    func `get`(from property: AudioDeviceProperty) throws -> AudioObjectPropertyValue {
    
        try AudioObjectController.get(property, from: objectID)
    }
    
    /// Writes a raw value to a device property.
    ///
    /// - Parameters:
    ///   - value: The bytes in the format required by the property.
    ///   - property: The device property selector, scope, and element.
    /// - Throws: `AudioObjectOperationError` if the property is absent, its writability query fails, it is read-only,
    ///   or CoreAudio rejects the write.
    func `set`(_ value: AudioObjectPropertyValue, to property: AudioDeviceProperty) throws {
        
        try AudioObjectController.set(value, for: property, to: objectID)
    }

    /// Reads the raw value of an audio-object property.
    ///
    /// - Parameter property: The audio-object property selector, scope, and element.
    /// - Returns: The property bytes, empty when the size query fails or reports zero bytes.
    /// - Throws: `AudioObjectOperationError` if the property is absent or the data read fails.
    func `get`(from property: AudioObjectProperty) throws -> AudioObjectPropertyValue {
    
        try AudioObjectController.get(property, from: objectID)
    }
    
    /// Writes a raw value to an audio-object property.
    ///
    /// - Parameters:
    ///   - value: The bytes in the format required by the property.
    ///   - property: The audio-object property selector, scope, and element.
    /// - Throws: `AudioObjectOperationError` if the property is absent, its writability query fails, it is read-only,
    ///   or CoreAudio rejects the write.
    func `set`(_ value: AudioObjectPropertyValue, to property: AudioObjectProperty) throws {
        
        try AudioObjectController.set(value, for: property, to: objectID)
    }
}
