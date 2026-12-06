//
//  AppStateDetection.swift
//  USBDeviceDetectorApp
//  
//  Created by Tomohiro Kumagai on 2022/10/18
//  
//

/// Configuration for application termination on Mac sleep.
///
/// The app visits the configured termination entries in order when it receives the workspace sleep event.
struct AppStateDetection {
    
    /// The top-level UserDefaults key for this configuration dictionary.
    static let configurationKey = "Application State Detection"
    
    /// The ordered array of application termination entries.
    typealias Terminations = Array<Termination>
    
    /// The applications selected for a termination request. An empty list sends no requests.
    var terminations: Terminations
}

/// The keyed representation of the sleep-time termination list.
extension AppStateDetection : Codable {
    
    /// Creates the configuration by decoding the required termination array in its stored order.
    ///
    /// - Parameter decoder: The decoder positioned at the application state detection dictionary.
    /// - Throws: A decoding error when the array is absent or malformed, or an entry fails to decode.
    init(from decoder: Decoder) throws {
        
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        terminations = try container.decode(Terminations.self, forKey: .terminations)        
    }
    
    /// Encodes the complete termination array, including an empty array.
    ///
    /// - Parameter encoder: The encoder positioned at the application state detection dictionary.
    /// - Throws: An encoding error reported while writing the array or its entries.
    func encode(to encoder: Encoder) throws {
        
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(terminations, forKey: .terminations)
    }
}

/// The keys used by the persisted application state detection dictionary.
private extension AppStateDetection {
    
    /// Keys for the application's sleep-time settings.
    ///
    /// The raw value is used in both the encoder and the decoder and identifies the required ordered array.
    enum CodingKeys : String, CodingKey {
        
        /// The ordered termination array.
        case terminations = "Terminations"
    }
}
