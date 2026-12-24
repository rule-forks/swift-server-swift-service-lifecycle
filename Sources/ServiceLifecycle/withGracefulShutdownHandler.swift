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

public func withGracefulShutdownHandler<T>(
    isolation: isolated (any Actor)? = #isolation,
    operation: @concurrent () async throws -> T,
    onGracefulShutdown handler: @Sendable @escaping () -> Void
) async rethrows -> T {
    try await GracefulShutdownManager.current {
        try await Async.Shutdown.handling(operation, onRequest: handler)
    }
}

@available(*, deprecated, message: "Use the method with the isolation parameter instead.")
@_disfavoredOverload
@concurrent
public func withGracefulShutdownHandler<T>(
    operation: @concurrent () async throws -> T,
    onGracefulShutdown handler: @Sendable @escaping () -> Void
) async rethrows -> T {
    try await withGracefulShutdownHandler(isolation: nil, operation: operation, onGracefulShutdown: handler)
}

public func withTaskCancellationOrGracefulShutdownHandler<T>(
    isolation: isolated (any Actor)? = #isolation,
    operation: @concurrent () async throws -> T,
    onCancelOrGracefulShutdown handler: @Sendable @escaping () -> Void
) async rethrows -> T {
    try await withTaskCancellationHandler {
        try await withGracefulShutdownHandler(isolation: isolation, operation: operation, onGracefulShutdown: handler)
    } onCancel: {
        handler()
    }
}

@available(*, deprecated, message: "Use the method with the isolation parameter instead.")
@_disfavoredOverload
@concurrent
public func withTaskCancellationOrGracefulShutdownHandler<T>(
    operation: @concurrent () async throws -> T,
    onCancelOrGracefulShutdown handler: @Sendable @escaping () -> Void
) async rethrows -> T {
    try await withTaskCancellationOrGracefulShutdownHandler(
        isolation: nil,
        operation: operation,
        onCancelOrGracefulShutdown: handler
    )
}

@concurrent
public func gracefulShutdown() async throws {
    try await GracefulShutdownManager.current { try await Async.Shutdown.wait() }
}

@concurrent
public func cancelWhenGracefulShutdown<T: Sendable>(
    _ operation: @concurrent @Sendable @escaping () async throws -> T
) async rethrows -> T {
    try await GracefulShutdownManager.current { try await Async.Shutdown.cancelling(operation) }
}

@available(*, deprecated, renamed: "cancelWhenGracefulShutdown")
@concurrent
public func cancelOnGracefulShutdown<T: Sendable>(
    _ operation: @concurrent @Sendable @escaping () async throws -> T
) async rethrows -> T? {
    try await cancelWhenGracefulShutdown(operation)
}
