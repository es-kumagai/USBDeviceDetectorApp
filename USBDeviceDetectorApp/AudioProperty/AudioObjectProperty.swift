//
//  AudioDeviceProperty.swift
//  USBDeviceDetectorApp
//
//  Created by Tomohiro Kumagai on 2021/11/17.
//

import CoreAudio

/// An address for a common CoreAudio object property.
///
/// The predefined addresses use the global scope and main element. They describe selectors and expected payloads
/// that callers can query on an audio object supporting those properties.
final class AudioObjectProperty : AudioProperty {

    /// The standard CoreAudio superclass of the object, as an `AudioClassID`.
    static let baseClass = AudioObjectProperty(selector: kAudioObjectPropertyBaseClass)
    
    /// The object's CoreAudio class, as an `AudioClassID`.
    static let `class` = AudioObjectProperty(selector: kAudioObjectPropertyClass)

    /// The owning object's `AudioObjectID`.
    ///
    /// CoreAudio reports `kAudioObjectUnknown` for the system object because it has no owner.
    static let owner = AudioObjectProperty(selector: kAudioObjectPropertyOwner)

    /// The object's human-readable name, as a `CFString`.
    ///
    /// CoreAudio transfers responsibility for releasing the returned reference to the caller.
    static let name = AudioObjectProperty(selector: kAudioObjectPropertyName)

    /// The object's human-readable model name, as a `CFString`.
    ///
    /// Objects of the same model share this name and can have different instance names.
    static let modelName = AudioObjectProperty(selector: kAudioObjectPropertyModelName)

    /// The hardware manufacturer's name, as a `CFString`.
    ///
    /// CoreAudio transfers responsibility for releasing the returned reference to the caller.
    static let manufacturer = AudioObjectProperty(selector: kAudioObjectPropertyManufacturer)

    /// The addressed element's name, as a `CFString`.
    ///
    /// CoreAudio transfers responsibility for releasing the returned reference to the caller.
    static let elementName = AudioObjectProperty(selector: kAudioObjectPropertyElementName)

    /// The addressed element's category name, as a `CFString`.
    ///
    /// CoreAudio transfers responsibility for releasing the returned reference to the caller.
    static let categoryName = AudioObjectProperty(selector: kAudioObjectPropertyElementCategoryName)

    /// The name for the addressed element's number, as a `CFString`.
    ///
    /// CoreAudio transfers responsibility for releasing the returned reference to the caller.
    static let numberName = AudioObjectProperty(selector: kAudioObjectPropertyElementNumberName)

    /// The array of `AudioObjectID` values for objects owned by the addressed object.
    ///
    /// CoreAudio accepts a class-ID qualifier that limits the result to the listed classes and their subclasses.
    /// The app's raw property reader queries without a qualifier.
    static let ownedObjects = AudioObjectProperty(selector: kAudioObjectPropertyOwnedObjects)

    /// The hardware's identification flag, as a `UInt32`.
    ///
    /// A value of one indicates that identification is active, such as a light on the device. Zero indicates it is off.
    /// This property is typically available on audio devices and audio boxes.
    static let identify = AudioObjectProperty(selector: kAudioObjectPropertyIdentify)

    /// The informational serial number, as a `CFString`.
    ///
    /// Typically available on audio devices and audio boxes, the value carries no uniqueness guarantee.
    /// CoreAudio transfers responsibility for releasing the returned reference to the caller.
    static let serialNumber = AudioObjectProperty(selector: kAudioObjectPropertySerialNumber)

    /// The informational firmware version, as a `CFString`.
    ///
    /// This property is typically available on audio devices and audio boxes.
    /// CoreAudio transfers responsibility for releasing the returned reference to the caller.
    static let firmwareVersion = AudioObjectProperty(selector: kAudioObjectPropertyFirmwareVersion)
}
