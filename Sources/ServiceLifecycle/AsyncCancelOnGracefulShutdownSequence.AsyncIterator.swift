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

extension AsyncCancelOnGracefulShutdownSequence {
    public struct AsyncIterator: AsyncIteratorProtocol {
        var base: Async.Shutdown.Sequence<Base>.Iterator

        @concurrent
        public mutating func next() async rethrows -> Element? {
            let cancellation = Async.Shutdown()
            return try await withTaskCancellationHandler {
                try await GracefulShutdownManager.current {
                    try await cancellation.scope { try await base.next() }
                }
            } onCancel: {
                cancellation.request()
            }
        }
    }
}
