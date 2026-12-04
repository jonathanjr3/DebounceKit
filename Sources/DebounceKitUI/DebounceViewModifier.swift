//
//  DebounceViewModifier.swift
//  DebounceKit
//
//  Created by Jonathan Rajya on 25/10/2025.
//

#if canImport(SwiftUI)
import SwiftUI

private struct DebounceModifier<Value: Equatable>: ViewModifier {
    let value: Value
    let delay: Duration
    let initial: Bool
    let action: (Value, Value) -> Void

    /// Where the caller wants the pending task kept, so that it can cancel it. The modifier keeps it otherwise.
    let parentTask: Binding<Task<Void, Never>?>?
    @State private var internalTask: Task<Void, Never>?

    private var currentTask: Binding<Task<Void, Never>?> {
        parentTask ?? $internalTask
    }

    func body(content: Content) -> some View {
        content
            .onChange(of: value, initial: initial) { oldValue, newValue in
                currentTask.wrappedValue?.cancel()
                currentTask.wrappedValue = Task {
                    do {
                        try await Task.sleep(for: delay)
                    } catch {
                        return
                    }
                    action(oldValue, newValue)
                    currentTask.wrappedValue = nil
                }
            }
            .onDisappear {
                // A task the caller keeps is the caller's to cancel.
                internalTask?.cancel()
                internalTask = nil
            }
    }
}

public extension View {
    /// Calls `action` once `value` has stopped changing for `dueTime`.
    ///
    /// A pending action is dropped when the view disappears, unless you keep its task with `task`.
    func onChangeDebounced<Value: Equatable>(
        of value: Value,
        for dueTime: Duration,
        task: Binding<Task<Void, Never>?>? = nil,
        initial: Bool = false,
        _ action: @escaping (_ oldValue: Value, _ newValue: Value) -> Void
    ) -> some View {

        modifier(
            DebounceModifier(
                value: value,
                delay: dueTime,
                initial: initial,
                action: action,
                parentTask: task
            )
        )
    }
}
#endif
