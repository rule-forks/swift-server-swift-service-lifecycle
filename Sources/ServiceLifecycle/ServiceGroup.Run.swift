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

extension ServiceGroup {
    struct Run {
        var group: ThrowingTaskGroup<Event, any Swift.Error>

        let requests: AsyncStream<Request>

        var parts: [Part] = []

        var timeout: Task<Void, Never>?
    }
}

extension ServiceGroup.Run {
    var isOver: Bool { parts.allSatisfy(\.isFinished) }

    mutating func start(_ configuration: ServiceGroupConfiguration.ServiceConfiguration) {
        let part = ServiceGroup.Part(configuration: configuration)
        let index = parts.count
        parts.append(part)
        group.addTask { [manager = part.manager, service = configuration.service] in
            do {
                try await manager.run { try await service.run() }
                return .finished(index: index)
            } catch {
                return .threw(index: index, error: error)
            }
        }
    }

    mutating func listen() {
        group.addTask { [requests] in
            for await request in requests { return .request(request) }
            return .ended
        }
    }
}
