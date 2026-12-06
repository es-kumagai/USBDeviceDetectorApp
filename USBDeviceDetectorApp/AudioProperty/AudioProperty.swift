//
//  AudioProperty.swift
//  USBDeviceDetectorApp
//
//  Created by Tomohiro Kumagai on 2021/11/18.
//

import CoreAudio

/// An owned CoreAudio property address.
///
/// The instance allocates storage for one selector, scope, and element and frees that storage on deinitialization.
/// Callers can pass the pointer to CoreAudio while retaining the instance.
class AudioProperty : RawRepresentable {
    
    /// A read-only pointer into storage owned by this instance.
    let address: UnsafePointer<AudioObjectPropertyAddress>
    
    /// Creates an instance with its own copy of an address.
    ///
    /// - Parameter value: The selector, scope, and element to store.
    init(address value: AudioObjectPropertyAddress) {
        
        let buffer = UnsafeMutablePointer<AudioObjectPropertyAddress>.allocate(capacity: 1)
        
        buffer.pointee = value
        address = UnsafePointer(buffer)
    }
    
    /// Creates an address from the three CoreAudio address components.
    ///
    /// - Parameters:
    ///   - selector: The property selector.
    ///   - scope: The property scope. Defaults to the global scope.
    ///   - element: The element of the property. Defaults to the main element.
    convenience init(selector: AudioObjectPropertySelector, scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal, element: AudioObjectPropertyElement = kAudioObjectPropertyElementMain) {
        
        let value = AudioObjectPropertyAddress(mSelector: selector, mScope: scope, mElement: element)
        
        self.init(address: value)
    }
    
    /// Creates an instance from the address used as its raw value.
    ///
    /// - Parameter rawValue: The address value to copy into owned storage.
    convenience required init(rawValue: AudioObjectPropertyAddress) {
        
        self.init(address: rawValue)
    }

    /// Releases the storage behind the property address.
    deinit {
        
        address.deallocate()
    }
    
    /// A value copy of the stored address.
    var rawValue: AudioObjectPropertyAddress {
        
        address.pointee
    }
}
