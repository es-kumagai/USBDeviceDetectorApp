//
//  ActivityLogOptionDescriptions.swift
//  USBDeviceDetectorApp
//
//  Created by Tomohiro Kumagai on 2021/11/24.
//

/// A result builder for the detail lines of an activity message.
///
/// It turns a scalar into one description or a sequence into one description per element, then indents and joins the lines.
@resultBuilder
struct ActivityLogOptionDescriptions {

    /// Joins the formatted descriptions with newline separators.
    ///
    /// - Parameter component: The description lines in display order.
    /// - Returns: The joined text, or an empty string when there are no lines.
    static func buildFinalResult(_ component: [String]) -> String {
        
        component.joined(separator: "\n")
    }
    
    /// Describes each element of a sequence.
    ///
    /// - Parameter expression: The sequence to consume in iteration order.
    /// - Returns: One description per element, or an empty array for an empty sequence.
    static func buildExpression<S: Sequence>(_ expression: S) -> [String] {
        
        expression.map(String.init(describing:))
    }
    
    /// Describes a single value.
    ///
    /// - Parameter expression: The value to pass to `String(describing:)`.
    /// - Returns: An array containing one description.
    static func buildExpression<T>(_ expression: T) -> [String] {

        [String(describing: expression)]
    }

    /// Indents every description by one tab.
    ///
    /// - Parameter components: The unindented description lines.
    /// - Returns: The indented lines in the same order, or an empty array for empty input.
    static func buildBlock(_ components: [String]) -> [String] {
        
        components.map { "\t\($0)" }
    }
}
