// ===----------------------------------------------------------------------===//
//
// This source file is part of the SwiftServiceLifecycle open source project
//
// Copyright (c) 2026 Apple Inc. and the SwiftServiceLifecycle project authors
// Licensed under Apache License v2.0
//
// See LICENSE.txt for license information
// See CONTRIBUTORS.txt for the list of SwiftServiceLifecycle project authors
//
// SPDX-License-Identifier: Apache-2.0
//
// ===----------------------------------------------------------------------===//

// Changed by rule-forks from the original. The changes are in the history of this repository.

@available(macOS 10.15, iOS 13.0, watchOS 6.0, tvOS 13.0, *)
public struct ClosureService: Service {
    private let closure: @concurrent @Sendable () async throws -> Void

    public init(_ closure: @escaping @concurrent @Sendable () async throws -> Void) {
        self.closure = closure
    }
}

@available(macOS 10.15, iOS 13.0, watchOS 6.0, tvOS 13.0, *)
extension ClosureService {

    @concurrent
    public func run() async throws {
        try await closure()
    }
}
