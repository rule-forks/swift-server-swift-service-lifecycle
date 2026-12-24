// ===----------------------------------------------------------------------===//
//
// This source file is part of the SwiftServiceLifecycle open source project
//
// Copyright (c) 2023 Apple Inc. and the SwiftServiceLifecycle project authors
// Licensed under Apache License v2.0
//
// See LICENSE.txt for license information
// See CONTRIBUTORS.txt for the list of SwiftServiceLifecycle project authors
//
// SPDX-License-Identifier: Apache-2.0
//
// ===----------------------------------------------------------------------===//

// Changed by rule-forks from the original. The changes are in the history of this repository.

internal import Async_Shutdown

@_spi(TestKit)
public final class GracefulShutdownManager: Sendable {
    private let shutdown = Async.Shutdown()

    @_spi(TestKit)
    public init() {}
}

extension GracefulShutdownManager {
    var isShuttingDown: Bool { shutdown.isRequested }

    nonisolated(nonsending)
        func scope<Value, Failure: Swift.Error>(
            _ operation: nonisolated(nonsending) () async throws(Failure) -> Value
        ) async throws(Failure) -> Value
    {
        try await shutdown.scope(operation)
    }

    nonisolated(nonsending)
        package func run<Value>(
            _ operation: nonisolated(nonsending) () async throws -> Value
        ) async rethrows -> Value
    {
        try await TaskLocals.$gracefulShutdownManager.withValue(self) {
            try await Async.Shutdown.shielding {
                try await scope(operation)
            }
        }
    }

    nonisolated(nonsending)
        static func current<Value, Failure: Swift.Error>(
            _ operation: nonisolated(nonsending) () async throws(Failure) -> Value
        ) async throws(Failure) -> Value
    {
        guard let manager = TaskLocals.gracefulShutdownManager else { return try await operation() }
        return try await manager.scope(operation)
    }
}

extension GracefulShutdownManager {

    @_spi(TestKit)
    public func shutdownGracefully() {
        shutdown.request()
    }
}
