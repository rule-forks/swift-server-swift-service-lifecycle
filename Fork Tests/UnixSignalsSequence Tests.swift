#if !os(Windows)
    import Testing
    import UnixSignals

    #if canImport(Darwin)
        import Darwin
    #elseif canImport(Glibc)
        import Glibc
    #endif

    @Suite(.serialized) struct `UnixSignalsSequence Tests` {
        @Test(.timeLimit(.minutes(1)))
        func `a trapped signal does not end the process after its sequence is gone`() async {
            for _ in 0..<3 {
                let signals = await UnixSignalsSequence(trapping: .sigusr1)
                var iterator = signals.makeAsyncIterator()
                kill(getpid(), SIGUSR1)
                #expect(await iterator.next() == .sigusr1)
            }
            kill(getpid(), SIGUSR1)
            let signals = await UnixSignalsSequence(trapping: .sigusr2)
            var iterator = signals.makeAsyncIterator()
            kill(getpid(), SIGUSR2)
            #expect(await iterator.next() == .sigusr2)
        }

        @Test(.timeLimit(.minutes(1)))
        func `signals of one number that come while nobody reads are not merged into one`() async {
            let unread = await UnixSignalsSequence(trapping: .sighup)
            let read = await UnixSignalsSequence(trapping: .sighup)
            var pace = read.makeAsyncIterator()
            for _ in 0..<5 {
                kill(getpid(), SIGHUP)
                #expect(await pace.next() == .sighup)
            }
            var iterator = unread.makeAsyncIterator()
            for _ in 0..<2 { #expect(await iterator.next() == .sighup) }
        }

        @Test(.timeLimit(.minutes(1)))
        func `each signal has the number of the platform and its own name`() {
            let signals: [(UnixSignal, Int32, String)] = [
                (.sigabrt, SIGABRT, "SIGABRT"), (.sigill, SIGILL, "SIGILL"), (.sigsegv, SIGSEGV, "SIGSEGV"),
                (.sigwinch, SIGWINCH, "SIGWINCH"), (.sigcont, SIGCONT, "SIGCONT"), (.sigpipe, SIGPIPE, "SIGPIPE"),
            ]
            #expect(signals.map(\.0).map(\.rawValue) == signals.map(\.1))
            for (signal, _, name) in signals {
                #expect(signal.description == name)
            }
        }
    }
#endif
