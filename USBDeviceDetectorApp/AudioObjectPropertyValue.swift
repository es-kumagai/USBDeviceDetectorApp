//
//  AudioObjectPropertyValue.swift
//  USBDeviceDetectorApp
//
//  Created by Tomohiro Kumagai on 2021/11/17.
//

import Foundation

/// The byte payload of a CoreAudio property.
///
/// The value holds its bytes in `Data`. Each typed interpretation requires the caller to know the payload layout
/// and, for reference values, the lifetime of the referenced object.
struct AudioObjectPropertyValue {
    
    /// The backing bytes used for raw and typed access.
    private(set) var data: Data
    
    /// Creates a property value from raw bytes.
    ///
    /// - Parameter data: The payload in the format of the associated CoreAudio property.
    init(data: Data) {
        
        self.data = data
    }
    
    /// Creates a value with zero bytes.
    init() {
        
        self.data = Data()
    }
    
    /// Creates a property value containing one native-layout integer.
    ///
    /// - Parameter number: The unsigned 32-bit value to store.
    init(number: UInt32) {
        
        let buffer = UnsafeMutablePointer<UInt32>.allocate(capacity: 1)
        let deallocator = Data.Deallocator.custom { pointer, _ in
            
            pointer.deallocate()
        }
        
        buffer.pointee = number
        
        self.init(data: Data(bytesNoCopy: buffer, count: MemoryLayout<UInt32>.size, deallocator: deallocator))
    }
    
    /// Creates a property value by copying the bytes produced by an initializing closure.
    ///
    /// The current implementation allocates scratch storage and leaves it allocated after the copy or a thrown error.
    ///
    /// - Parameters:
    ///   - capacity: The buffer capacity in bytes, representable as `UInt32`. Defaults to four bytes.
    ///   - initializer: The closure that fills the buffer and sets the number of initialized bytes. The count starts at
    ///     `capacity` and must remain within the buffer.
    /// - Throws: Any error thrown by `initializer`.
    init(maxCapacity capacity: Int = 4, initializer: (_ buffer: UnsafeMutableRawPointer, _ size: inout UInt32) throws -> Void) rethrows {
        
        let buffer = UnsafeMutableRawPointer.allocate(byteCount: capacity, alignment: 1)
        var effectiveSize = UInt32(capacity)
        
        try initializer(buffer, &effectiveSize)
        
        data = Data(bytes: buffer, count: Int(effectiveSize))
    }
    
    /// The number of stored bytes as a `UInt32`. The count must fit in that type.
    var size: UInt32 {
        
        UInt32(data.count)
    }
    
    /// Whether the value contains zero bytes.
    var isEmpty: Bool {
        
        data.isEmpty
    }
    
    /// Provides temporary read-only access to the raw bytes.
    ///
    /// The implementation force-unwraps the base address. An empty payload must have a base address for this call to succeed.
    ///
    /// - Parameter body: The closure called once with the base address and the byte count as a `UInt32`. The pointer may be
    ///   used only while the closure runs.
    /// - Throws: Any error thrown by `body`.
    func withUnsafeBytes(_ body: (_ bytes: UnsafeRawPointer, _ byteSize: UInt32) throws -> Void) rethrows {
        
        try data.withUnsafeBytes {
            
            try body($0.baseAddress!, UInt32($0.count))
        }
    }
    
    /// The payload interpreted as one native-layout `UInt32`.
    ///
    /// The byte count must equal the size of one `UInt32`, and the underlying load requires suitable alignment.
    var number: UInt32 {
        
        let expectedSize = MemoryLayout<UInt32>.size
        let actualSize = data.count
        
        guard expectedSize == actualSize else {
            
            fatalError("Expected size is '\(expectedSize)', but actual is '\(actualSize)'.")
        }
        
        return data.withUnsafeBytes { body in
            
            body.load(as: UInt32.self)
        }
    }
}

/// Boolean, string reference, and typed-buffer interpretations of the stored bytes.
extension AudioObjectPropertyValue {

    /// Creates a property value using CoreAudio's integer representation for a flag.
    ///
    /// - Parameter value: The flag to encode as one for `true` or zero for `false`.
    init(_ value: Bool) {
    
        self.init(number: value ? 1 : 0)
    }
    
    /// The unsigned 32-bit payload interpreted as a flag, with any nonzero value treated as `true`.
    var boolValue: Bool {
        
        number != 0
    }
    
    /// The Swift string obtained from the stored `NSString` reference.
    ///
    /// The payload must contain a live reference with the size and alignment required by the raw load.
    var stringValue: String {

        let string = data.withUnsafeBytes { buffer in
            
            buffer.load(as: NSString.self)
        }
        
        return string as String
    }
    
    /// Reinterprets the stored bytes as a typed buffer.
    ///
    /// The nonempty buffer borrows storage from `Data.withUnsafeBytes`. This implementation returns it after that
    /// closure ends, so dereferencing the returned pointer lacks a valid lifetime guarantee.
    ///
    /// - Parameter type: The element type whose layout and alignment must match the stored bytes.
    /// - Returns: An empty buffer with a nil base address for an empty payload, or a borrowed view of the bound bytes.
    func buffer<T>(as type: T.Type) -> UnsafeBufferPointer<T> {
        
        guard !isEmpty else {
            
            return UnsafeBufferPointer<T>(start: nil, count: 0)
        }

        return data.withUnsafeBytes { buffer in

            buffer.bindMemory(to: type)
        }
    }
}
