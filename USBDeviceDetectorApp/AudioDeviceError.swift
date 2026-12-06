//
//  AudioDeviceError.swift
//  USBDeviceDetectorApp
//
//  Created by Tomohiro Kumagai on 2021/11/17.
//

import Foundation

/// Errors describing a CoreAudio property operation failure.
///
/// Each operation can supply the affected property and the context it captured, such as a failing status or
/// an attempted value. Some cases describe validation failures and carry no CoreAudio status.
enum AudioObjectOperationError : Error {
    
    /// The associated property does not exist on the queried object.
    case propertyNotExist(AudioProperty)
    /// The associated property exists but is read-only.
    case propertyNotSettable(AudioProperty)
    /// CoreAudio rejected the attempted `value` for the associated property.
    case propertySetFailure(AudioProperty, value: AudioObjectPropertyValue)
    /// Reading the associated property's data failed with the given CoreAudio `status`.
    case propertyGetFailure(AudioProperty, status: OSStatus)
    /// A property operation, currently the writability query, failed with the given CoreAudio `status`.
    case propertyOperationFailure(AudioProperty, status: OSStatus)
    /// A byte count differed from the `expected` size by reporting the `actual` size.
    case propertyValueSizeMismatch(expected: UInt32, actual: UInt32)
}
