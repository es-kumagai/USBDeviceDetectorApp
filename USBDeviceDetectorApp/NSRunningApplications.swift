//
//  NSRunningApplications.swift
//  USBDeviceDetectorApp
//  
//  Created by Tomohiro Kumagai on 2022/10/18
//  
//

import AppKit

/// A snapshot of the running-application handles returned by an AppKit lookup.
typealias NSRunningApplications = Array<NSRunningApplication>

/// Termination requests and blocking wait helpers for one application.
extension NSRunningApplication {

    /// The delay between termination checks, in nanoseconds.
    static let terminationCheckIntervalInNanoseconds: UInt64 = 100_000_000
    
    /// Blocks the caller while a detached task checks whether this application has terminated.
    ///
    /// The task looks up the process once and signals immediately if it cannot find it. The current implementation
    /// returns normally when the semaphore wait times out. The detached task can continue polling after that return.
    ///
    /// - Parameter timeout: The semaphore deadline. Defaults to `.distantFuture`.
    /// - Throws: `CancellationError` when the semaphore reports a successful wait.
    func waitForFinishingTermination(timeout: DispatchTime = .distantFuture) throws {
    
        let semaphore = DispatchSemaphore(value: 0)
        let processIdentifier = processIdentifier
        
        Task.detached {
            
            defer {
                semaphore.signal()
            }

            guard let runningApplication = NSRunningApplication(processIdentifier: processIdentifier) else {
                
                return
            }
            
            while !runningApplication.isTerminated {
                
                try? await Task.sleep(nanoseconds: Self.terminationCheckIntervalInNanoseconds)
            }
        }
        
        guard case .timedOut = semaphore.wait(timeout: timeout) else {
            
            throw CancellationError()
        }
    }
    
    /// Requests normal termination and performs the blocking termination wait.
    ///
    /// The termination request's Boolean result is discarded.
    ///
    /// - Parameter timeout: The semaphore deadline. Defaults to `.distantFuture`.
    /// - Throws: `CancellationError` when the semaphore reports a successful wait.
    func terminatewithWaitingUntilDone(timeout: DispatchTime = .distantFuture) throws {
        
        terminate()
        try waitForFinishingTermination(timeout: timeout)
    }
    
    /// Requests forced termination and performs the blocking termination wait.
    ///
    /// The termination request's Boolean result is discarded.
    ///
    /// - Parameter timeout: The semaphore deadline. Defaults to `.distantFuture`.
    /// - Throws: `CancellationError` when the semaphore reports a successful wait.
    func forceTerminateWithWaitingUntilDone(timeout: DispatchTime = .distantFuture) throws {
        
        forceTerminate()
        try waitForFinishingTermination(timeout: timeout)
    }
}

/// AppKit lookups that build arrays of running-application handles.
extension NSRunningApplications {

    /// The delay between checks in the multi-application wait, in nanoseconds.
    static let terminationCheckIntervalInNanoseconds: UInt64 = 100_000_000

    /// Creates an array of running applications with the given bundle identifier.
    ///
    /// An identifier with no running instance produces an empty array.
    ///
    /// - Parameter bundleIdentifier: The bundle identifier to look up in AppKit.
    init(withBundleIdentifier bundleIdentifier: String) {
        
        self = NSRunningApplication.runningApplications(withBundleIdentifier: bundleIdentifier)
    }
    
    /// Creates an array of application handles by process ID, omitting IDs AppKit cannot resolve.
    ///
    /// - Parameter processIdentifiers: The process IDs to look up in input iteration order.
    init<ProcessIdentifiers: Sequence>(processIdentifiers: ProcessIdentifiers) where ProcessIdentifiers.Element == pid_t {
        
        self = processIdentifiers.compactMap(NSRunningApplication.init(processIdentifier:))
    }
}

/// Termination queries, requests, and wait helpers for a sequence of applications.
extension Sequence where Element == NSRunningApplication {
    
    /// Whether every application in the sequence reports termination. An empty sequence yields `true`.
    var isAllTerminated: Bool {
        
        allSatisfy(\.isTerminated)
    }
    
    /// Blocks the caller while a detached task polls the original process IDs.
    ///
    /// Each poll ignores IDs AppKit can no longer resolve and signals when all resolved applications have terminated.
    /// The current implementation returns on timeout, after which the detached task can continue polling.
    ///
    /// - Parameter timeout: The semaphore deadline. Defaults to `.distantFuture`.
    /// - Throws: `CancellationError` when the semaphore reports a successful wait.
    func waitForFinishingAllTermination(timeout: DispatchTime = .distantFuture) throws {
        
        let semaphore = DispatchSemaphore(value: 0)
        let processIdentifiers = map(\.processIdentifier)
        
        Task.detached {
            
            defer {
                semaphore.signal()
            }
            
            while !NSRunningApplications(processIdentifiers: processIdentifiers).isAllTerminated {
                
                try? await Task.sleep(nanoseconds: NSRunningApplications.terminationCheckIntervalInNanoseconds)
            }
        }
        
        guard case .timedOut = semaphore.wait(timeout: timeout) else {
            
            throw CancellationError()
        }
    }
    
    /// Sends a normal termination request to each application and discards each request result.
    func terminate() {
        
        forEach { $0.terminate() }
    }
    
    /// Sends a forced termination request to each application and discards each request result.
    func forceTerminate() {
        
        forEach { $0.forceTerminate() }
    }
    
    /// Sends normal termination requests, then performs the blocking wait for the sequence.
    ///
    /// - Parameter timeout: The semaphore deadline. Defaults to `.distantFuture`.
    /// - Throws: `CancellationError` when the semaphore reports a successful wait.
    func terminateWithWaitingUntilDone(timeout: DispatchTime = .distantFuture) throws {
        
        terminate()
        try waitForFinishingAllTermination(timeout: timeout)
    }
    
    /// Sends forced termination requests, then performs the blocking wait for the sequence.
    ///
    /// - Parameter timeout: The semaphore deadline. Defaults to `.distantFuture`.
    /// - Throws: `CancellationError` when the semaphore reports a successful wait.
    func forceTerminateWithWaitingUntilDone(timeout: DispatchTime = .distantFuture) throws {
        
        forceTerminate()
        try waitForFinishingAllTermination(timeout: timeout)
    }
}
