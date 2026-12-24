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

extension UnixSignalsSequence {
    public struct AsyncIterator: AsyncIteratorProtocol {
        var iterator: AsyncStream<UnixSignal>.Iterator

        let storage: Storage

        @concurrent
        public mutating func next() async -> UnixSignal? {
            await iterator.next(isolation: nil)
        }
    }
}
