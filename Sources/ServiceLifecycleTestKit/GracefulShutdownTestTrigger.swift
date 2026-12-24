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

@_spi(TestKit) internal import ServiceLifecycle

public struct GracefulShutdownTestTrigger: Sendable {
    let gracefulShutdownManager: GracefulShutdownManager
}

@concurrent
public func testGracefulShutdown<T>(operation: @concurrent (GracefulShutdownTestTrigger) async throws -> T) async rethrows -> T {
    let gracefulShutdownManager = GracefulShutdownManager()
    return try await gracefulShutdownManager.run {
        try await operation(GracefulShutdownTestTrigger(gracefulShutdownManager: gracefulShutdownManager))
    }
}

extension GracefulShutdownTestTrigger {

    public func triggerGracefulShutdown() {
        gracefulShutdownManager.shutdownGracefully()
    }
}
