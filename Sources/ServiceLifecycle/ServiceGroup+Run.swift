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

internal import Logging
internal import UnixSignals

extension ServiceGroup {
    func run(
        _ services: [ServiceGroupConfiguration.ServiceConfiguration],
        until requests: AsyncStream<Request>
    ) async throws {
        debug(
            "Starting service lifecycle",
            [
                keys.gracefulShutdownSignalsKey: "\(configuration.gracefulShutdownSignals)",
                keys.cancellationSignalsKey: "\(configuration.cancellationSignals)",
                keys.servicesKey: "\(services.map(\.serviceName))",
            ]
        )
        let (result, timeout) = await withThrowingTaskGroup(of: Event.self) { group in
            var run = Run(group: group, requests: requests)
            for signals in [configuration.gracefulShutdownSignals, configuration.cancellationSignals] {
                let caught = await UnixSignalsSequence(trapping: signals)
                run.group.addTask {
                    for await signal in caught { return .signal(signal) }
                    return .ended
                }
            }
            run.group.addTask { [isNested = TaskLocals.gracefulShutdownManager != nil] in
                do {
                    try await ServiceLifecycle.gracefulShutdown()
                    return .inheritedShutdown
                } catch {
                    return isNested ? .inheritedShutdown : .ended
                }
            }
            for service in services {
                debug("Starting service", [keys.serviceKey: "\(service.serviceName)"])
                run.start(service)
            }
            run.group.addTask {
                let (stream, continuation) = AsyncStream.makeStream(of: Never.self)
                for await _ in stream {}
                continuation.finish()
                return .cancellation
            }
            run.listen()
            do {
                try await follow(&run)
                return (Result<Void, any Swift.Error>.success(()), run.timeout)
            } catch {
                return (.failure(error), run.timeout)
            }
        }
        debug("Service lifecycle ended")
        timeout?.cancel()
        try result.get()
    }

    private func follow(_ run: inout Run) async throws {
        while let event = try await run.group.next() {
            switch event {
            case .request(.service(let service)):
                debug("Starting added service", [keys.serviceKey: "\(service.serviceName)"])
                run.start(service)
                run.listen()

            case .request(.gracefulShutdown), .inheritedShutdown:
                debug("Graceful shutdown caught. Cascading shutdown to services")
                return try await shutDown(&run)

            case .finished(let index):
                if run.group.isCancelled { continue }
                let part = run.parts[index]
                switch part.configuration.successTerminationBehavior.behavior {
                case .cancelGroup:
                    debug("Service finished unexpectedly. Cancelling group.", metadata(part))
                    cancel(&run)
                    throw ServiceGroupError.serviceFinishedUnexpectedly(service: part.name)

                case .gracefullyShutdownGroup:
                    debug("Service finished. Gracefully shutting down group.", metadata(part))
                    run.parts[index].isFinished = true
                    return try await shutDown(&run)

                case .ignore:
                    debug("Service finished.", metadata(part))
                    run.parts[index].isFinished = true
                }
                if run.isOver { return end(&run) }

            case .threw(let index, let error):
                let part = run.parts[index]
                switch part.configuration.failureTerminationBehavior.behavior {
                case .cancelGroup:
                    debug("Service threw error. Cancelling group.", metadata(part, error))
                    cancel(&run)
                    throw error

                case .gracefullyShutdownGroup:
                    debug("Service threw error. Shutting down group.", metadata(part, error))
                    run.parts[index].isFinished = true
                    do { try await shutDown(&run) } catch {}
                    throw error

                case .ignore:
                    debug("Service threw error.", metadata(part, error))
                    run.parts[index].isFinished = true
                }
                if run.isOver { return end(&run) }

            case .signal(let signal) where configuration.gracefulShutdownSignals.contains(signal):
                debug("Signal caught. Shutting down the group.", [keys.signalKey: "\(signal)"])
                return try await shutDown(&run)

            case .signal(let signal):
                debug("Signal caught. Cancelling the group.", [keys.signalKey: "\(signal)"])
                cancel(&run)

            case .cancellation:
                debug("Caught cancellation.")
                cancel(&run)

            case .timeout, .ended:
                continue
            }
        }
    }

    private func end(_ run: inout Run) {
        debug("All services finished.")
        cancel(&run)
    }
}

extension ServiceGroup {
    private func shutDown(_ run: inout Run) async throws {
        if case .running(let requests) = state { requests.finish() }
        if let limit = configuration.maximumGracefulShutdownDuration {
            run.group.addTask {
                try? await Task.sleep(for: limit)
                return .timeout
            }
        }
        var failure: (any Swift.Error)?
        for index in run.parts.indices.reversed() {
            guard !run.parts[index].isFinished else {
                debug("Service already finished. Skipping shutdown")
                continue
            }
            debug("Triggering graceful shutdown for service", metadata(run.parts[index]))
            run.parts[index].manager.shutdownGracefully()
            try await wait(for: index, in: &run, failure: &failure)
        }
        run.group.cancelAll()
        if let failure { throw failure }
    }

    private func wait(for asked: Int, in run: inout Run, failure: inout (any Swift.Error)?) async throws {
        while let event = try await run.group.next() {
            switch event {
            case .finished(let index):
                run.parts[index].isFinished = true
                if run.group.isCancelled { return }
                let part = run.parts[index]
                guard index == asked else {
                    debug(
                        "Service finished unexpectedly during graceful shutdown. Cancelling all other services now",
                        metadata(part)
                    )
                    cancel(&run)
                    throw ServiceGroupError.serviceFinishedUnexpectedly(service: part.name)
                }
                debug("Service finished", metadata(part))
                return

            case .threw(let index, let error):
                run.parts[index].isFinished = true
                let part = run.parts[index]
                switch part.configuration.failureTerminationBehavior.behavior {
                case .cancelGroup:
                    debug("Service threw error during graceful shutdown. Cancelling group.", metadata(part, error))
                    run.group.cancelAll()
                    throw error

                case .gracefullyShutdownGroup: failure = failure ?? error

                case .ignore: break
                }
                guard index == asked else {
                    debug(
                        "Another service than the service that we were shutting down threw. Continuing with the next one.",
                        metadata(part, error)
                    )
                    continue
                }
                debug("The service that we were shutting down threw. Continuing with the next one.", metadata(part, error))
                return

            case .signal(let signal) where configuration.cancellationSignals.contains(signal):
                debug("Signal caught. Cancelling the group.", [keys.signalKey: "\(signal)"])
                cancel(&run)

            case .timeout:
                debug(
                    "Graceful shutdown took longer than allowed by the configuration. Cancelling the group now.",
                    metadata(run.parts[asked])
                )
                cancel(&run)

            case .cancellation:
                debug("Caught cancellation.")
                cancel(&run)

            case .signal, .request, .inheritedShutdown, .ended:
                continue
            }
        }
    }

    private func cancel(_ run: inout Run) {
        guard run.timeout == nil else {
            debug("Task cancellation timeout task already running.")
            return
        }
        run.group.cancelAll()
        guard let limit = configuration.maximumCancellationDuration else { return }
        run.timeout = Task {
            debug("Task cancellation timeout task started.")
            do { try await Task.sleep(for: limit) } catch { return }
            debug("Cancellation took longer than allowed by the configuration.")
            fatalError("Cancellation took longer than allowed by the configuration.")
        }
    }
}

extension ServiceGroup {
    private var keys: ServiceGroupConfiguration.LoggingConfiguration.Keys { configuration.logging.keys }

    private func debug(_ message: Logger.Message, _ metadata: @autoclosure () -> Logger.Metadata? = nil) {
        logger.debug(message, metadata: metadata())
    }

    private func metadata(_ part: Part, _ error: (any Swift.Error)? = nil) -> Logger.Metadata {
        var metadata: Logger.Metadata = [keys.serviceKey: "\(part.name)"]
        if let error { metadata[keys.errorKey] = "\(error)" }
        return metadata
    }
}
