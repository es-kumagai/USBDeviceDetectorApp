//
//  AudioController.swift
//  USBDeviceDetectorApp
//
//  Created by Tomohiro Kumagai on 2021/11/17.
//

import Foundation
import CoreAudio

/// The static adapter for CoreAudio hardware and audio-object properties.
///
/// It enumerates devices through the system object and translates CoreAudio status codes into domain errors or
/// empty property values according to the operation. Returned `Data` owns the allocated byte storage after a successful read.
final class AudioObjectController {
    
    /// The CoreAudio system object used for hardware-wide queries.
    static let systemObject = AudioObjectID(kAudioObjectSystemObject)
    
    /// The currently enumerated CoreAudio devices, as object-ID handles.
    ///
    /// An empty device-list payload produces an empty array.
    ///
    /// - Throws: `AudioObjectOperationError` if the device-list property is absent or its data cannot be read.
    static var devices: Array<AudioDevice> {
        
        get throws {

            let value = try get(AudioHardwareProperty.devices, from: systemObject)
            let devices = value.buffer(as: AudioObjectID.self)
            
            return devices.map { AudioDevice(objectID: $0) }
        }
    }
}

/// Unqualified queries and raw property data transfers for a CoreAudio object.
internal extension AudioObjectController {

    /// Checks for a property at the given CoreAudio address.
    ///
    /// - Parameters:
    ///   - property: The selector, scope, and element to query.
    ///   - object: The CoreAudio object ID to query.
    /// - Returns: `true` when CoreAudio reports that the property exists for the object.
    static func propertyExists(_ property: AudioProperty, on object: AudioObjectID) -> Bool {

        return AudioObjectHasProperty(object, property.address)
    }

    /// Queries whether the addressed property can be written.
    ///
    /// - Parameters:
    ///   - property: The selector, scope, and element to query.
    ///   - object: The CoreAudio object ID to query.
    /// - Returns: Whether CoreAudio reports the property as writable.
    /// - Throws: `AudioObjectOperationError.propertyOperationFailure` with the status of a failed query.
    static func propertySettable(_ property: AudioProperty, on object: AudioObjectID) throws -> Bool {
        
        var settable: DarwinBoolean = false
        let status = AudioObjectIsPropertySettable(object, property.address, &settable)
        
        guard case KERN_SUCCESS = status else {
            
            throw AudioObjectOperationError.propertyOperationFailure(property, status: status)
        }

        return settable.boolValue
    }
    
    /// Queries the byte size of an unqualified property value.
    ///
    /// - Parameters:
    ///   - property: The selector, scope, and element to query.
    ///   - object: The CoreAudio object ID to query.
    /// - Returns: The size in bytes, or zero when the size query returns a failure status.
    /// - Throws: `AudioObjectOperationError.propertyNotExist` when the property is absent.
    static func propertyValueSize(of property: AudioProperty, on object: AudioObjectID) throws -> UInt32 {
        
        guard propertyExists(property, on: object) else {
            
            throw AudioObjectOperationError.propertyNotExist(property)
        }
        
        let size = UnsafeMutablePointer<UInt32>.allocate(capacity: 1)
        
        defer {
            
            size.deallocate()
        }
        
        guard case KERN_SUCCESS = AudioObjectGetPropertyDataSize(object, property.address, 0, nil, size) else {
            
            return 0
        }
        
        return size.pointee
    }

    /// Reads the unqualified property value into owned byte storage.
    ///
    /// - Parameters:
    ///   - property: The selector, scope, and element to read.
    ///   - object: The CoreAudio object ID to read.
    /// - Returns: The bytes actually read, or an empty value when the size query fails or reports zero bytes.
    /// - Throws: `AudioObjectOperationError.propertyNotExist` for an absent property or
    ///   `AudioObjectOperationError.propertyGetFailure` for a failed data read.
    static func `get`(_ property: AudioProperty, from object: AudioObjectID) throws -> AudioObjectPropertyValue {
    
        var size = try propertyValueSize(of: property, on: object)
        
        guard size > 0 else {
            
            return AudioObjectPropertyValue()
        }
        
        let buffer = UnsafeMutableRawPointer.allocate(byteCount: Int(size), alignment: 1)
        let status = AudioObjectGetPropertyData(object, property.address, 0, nil, &size, buffer)
        
        guard case KERN_SUCCESS = status else {
            
            buffer.deallocate()
            throw AudioObjectOperationError.propertyGetFailure(property, status: status)
        }
        
        let deallocator = Data.Deallocator.custom { pointer, _ in pointer.deallocate() }
        let data = Data(bytesNoCopy: buffer, count: Int(size), deallocator: deallocator)
        
        return AudioObjectPropertyValue(data: data)
    }
    
    /// Writes the supplied bytes to a writable CoreAudio property.
    ///
    /// - Parameters:
    ///   - value: The payload in the format expected by the property.
    ///   - property: The selector, scope, and element to write.
    ///   - object: The CoreAudio object ID to update.
    /// - Throws: `AudioObjectOperationError` if the property is absent, its writability query fails, it is read-only,
    ///   or the data write fails.
    static func `set`(_ value: AudioObjectPropertyValue, for property: AudioProperty, to object: AudioObjectID) throws {
        
        guard propertyExists(property, on: object) else {
            
            throw AudioObjectOperationError.propertyNotExist(property)
        }
        
        guard try propertySettable(property, on: object) else {
            
            throw AudioObjectOperationError.propertyNotSettable(property)
        }
        
        try value.withUnsafeBytes { bytes, size in
            
            guard case KERN_SUCCESS = AudioObjectSetPropertyData(object, property.address, 0, nil, size, bytes) else {
                
                throw AudioObjectOperationError.propertySetFailure(property, value: value)
            }
        }
    }

}
