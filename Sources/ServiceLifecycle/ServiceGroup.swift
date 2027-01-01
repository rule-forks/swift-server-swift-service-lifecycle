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

public import Logging
public import UnixSignals

public actor ServiceGroup: Service {
    let configuration: ServiceGroupConfiguration

    let logger: Logger

    var state: State

    public init(configuration: ServiceGroupConfiguration) {
        precondition(
            Set(configuration.gracefulShutdownSignals).isDisjoint(with: configuration.cancellationSignals),
            "Overlapping graceful shutdown and cancellation signals"
        )
        precondition(configuration.logger.label != deprecatedLoggerLabel, "Please migrate to the new initializers")
        self.configuration = configuration
        logger = configuration.logger
        state = .initial(services: configuration.services, isShutdownRequested: false)
    }

    public init(
        services: [any Service],
        gracefulShutdownSignals: [UnixSignal] = [],
        cancellationSignals: [UnixSignal] = [],
        logger: Logger = .current
    ) {
        self.init(
            configuration: ServiceGroupConfiguration(
                services: services,
                gracefulShutdownSignals: gracefulShutdownSignals,
                cancellationSignals: cancellationSignals,
                logger: logger
            )
        )
    }

    @available(*, deprecated, renamed: "init(services:gracefulShutdownSignals:cancellationSignals:logger:)")
    public init(
        services: [any Service],
        configuration: ServiceGroupConfiguration,
        logger: Logger
    ) {
        precondition(configuration.services.isEmpty, "Please migrate to the new initializers")
        self.configuration = configuration
        self.logger = logger
        state = .initial(
            services: services.map { ServiceGroupConfiguration.ServiceConfiguration(service: $0) },
            isShutdownRequested: false
        )
    }
}

extension ServiceGroup {
    public func addServiceUnlessShutdown(_ serviceConfiguration: ServiceGroupConfiguration.ServiceConfiguration) async {
        switch state {
        case .initial(let services, let isShutdownRequested):
            guard !isShutdownRequested else { return }
            state = .initial(services: services + [serviceConfiguration], isShutdownRequested: false)

        case .running(let requests):
            requests.yield(.service(serviceConfiguration))

        case .finished:
            return
        }
    }

    public func addServiceUnlessShutdown(_ service: any Service) async {
        await addServiceUnlessShutdown(ServiceGroupConfiguration.ServiceConfiguration(service: service))
    }

    @_disfavoredOverload
    public func run() async throws {
        try await run(file: #filePath, line: #line)
    }

    public func run(file: String = #filePath, line: Int = #line) async throws {
        switch state {
        case .initial(let services, let isShutdownRequested):
            guard !services.isEmpty else {
                state = .finished
                return
            }
            let (requests, continuation) = AsyncStream.makeStream(of: Request.self)
            state = .running(requests: continuation)
            defer { state = .finished }
            if isShutdownRequested { continuation.yield(.gracefulShutdown) }
            try await run(services, until: requests)

        case .running:
            throw ServiceGroupError.alreadyRunning(file: (file), line: line)

        case .finished:
            throw ServiceGroupError.alreadyFinished(file: (file), line: line)
        }
    }

    /// Triggers the graceful shutdown of all services.
    ///
    /// A request made before ``run()`` is kept: the group then starts its services and shuts them down.
    public func triggerGracefulShutdown() async {
        switch state {
        case .initial(let services, _):
            state = .initial(services: services, isShutdownRequested: true)

        case .running(let requests):
            requests.yield(.gracefulShutdown)

        case .finished:
            return
        }
    }
}
