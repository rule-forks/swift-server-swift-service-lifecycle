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

public struct UnixSignalsSequence: AsyncSequence, Sendable {
    let storage: Storage

    @concurrent
    public init(trapping signals: UnixSignal...) async {
        await self.init(trapping: signals)
    }

    @concurrent
    public init(trapping signals: [UnixSignal]) async {
        storage = Storage(signals: Set(signals))
    }
}

extension UnixSignalsSequence {
    public typealias Element = UnixSignal

    public func makeAsyncIterator() -> AsyncIterator {
        storage.begin()
        return AsyncIterator(iterator: storage.stream.makeAsyncIterator(), storage: storage)
    }
}
