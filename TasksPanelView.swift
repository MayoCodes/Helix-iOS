import SwiftUI

struct TasksPanelView: View {
    @EnvironmentObject var firebase: FirebaseManager
    let isOpen: Bool
    let onClose: () -> Void

    @State private var isGenerating  = false
    @State private var activeTimers: [String: TaskTimerState] = [:]
    @State private var tasksAppeared = false

    var body: some View {
        PanelContainer(title: "Daily Tasks", onClose: onClose) {
            generateButton
            hint
            taskList
        }
        .onAppear { tasksAppeared = true }
    }

    // MARK: - Sub-views

    private var generateButton: some View {
        Button {
            Task { isGenerating = true; await firebase.generateAITasks(); isGenerating = false }
        } label: {
            generateLabel
        }
        .disabled(isGenerating)
        .padding(.bottom, 5)
    }

    private var generateLabel: some View {
        HStack(spacing: 8) {
            if isGenerating {
                ProgressView().tint(.white).scaleEffect(0.85)
            } else {
                Image(systemName: "sparkles").font(.system(size: 13, weight: .semibold))
            }
            Text(isGenerating ? "Generating…" : "Generate AI Tasks")
                .font(.system(size: 14, weight: .semibold, design: .monospaced))
        }
        .foregroundColor(.white)
        .frame(maxWidth: .infinity, minHeight: 46)
        .background(generateBG)
        .cornerRadius(13)
        .shadow(color: isGenerating ? .clear : Color.teal.opacity(0.30), radius: 12, y: 4)
        .animation(.easeOut(duration: 0.18), value: isGenerating)
    }

    @ViewBuilder
    private var generateBG: some View {
        if isGenerating {
            Color.white.opacity(0.08)
        } else {
            LinearGradient(colors: [Color.teal, Color.tealDark],
                           startPoint: .leading, endPoint: .trailing)
        }
    }

    private var hint: some View {
        Text("Complete tasks to earn coins & bond")
            .font(.system(size: 12))
            .foregroundColor(Color.white.opacity(0.28))
            .padding(.bottom, 14)
    }

    private var taskList: some View {
        ForEach(Array(firebase.activeTasks.enumerated()), id: \.element.id) { index, task in
            TaskItemView(
                task: task,
                isCompleted: firebase.petData.tasksCompleted[task.id] == true,
                timerState: activeTimers[task.id],
                onTap: { startTask(task) }
            )
            .padding(.bottom, 8)
            .opacity(tasksAppeared ? 1 : 0)
            .offset(y: tasksAppeared ? 0 : 12)
            .animation(
                .spring(response: 0.40, dampingFraction: 0.80)
                    .delay(Double(index) * 0.055),
                value: tasksAppeared)
        }
    }

    // MARK: - Timer logic

    private func startTask(_ task: TaskItem) {
        guard firebase.petData.tasksCompleted[task.id] != true,
              activeTimers[task.id] == nil else { return }
        let minutes = Int(task.duration
            .components(separatedBy: CharacterSet.decimalDigits.inverted).joined()) ?? 1
        activeTimers[task.id] = TaskTimerState(totalSeconds: minutes * 60)
        Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { timer in
            DispatchQueue.main.async {
                guard var s = self.activeTimers[task.id] else { timer.invalidate(); return }
                s.remaining -= 1
                if s.remaining <= 0 {
                    timer.invalidate()
                    self.activeTimers.removeValue(forKey: task.id)
                    Task { await self.firebase.completeTask(task) }
                } else {
                    self.activeTimers[task.id] = s
                }
            }
        }
    }
}

// MARK: - Timer State
struct TaskTimerState {
    let totalSeconds: Int
    var remaining: Int
    init(totalSeconds: Int) { self.totalSeconds = totalSeconds; self.remaining = totalSeconds }
    init(totalSeconds: Int, remaining: Int) { self.totalSeconds = totalSeconds; self.remaining = remaining }
    var progress: Double { Double(totalSeconds - remaining) / Double(totalSeconds) }
    var displayText: String { "\(remaining / 60):\(String(format: "%02d", remaining % 60))" }
}

// MARK: - Task Item View
struct TaskItemView: View {
    let task: TaskItem
    let isCompleted: Bool
    let timerState: TaskTimerState?
    let onTap: () -> Void

    private var bgColor: Color {
        if isCompleted       { return Color(red: 0.28, green: 0.85, blue: 0.58).opacity(0.07) }
        if timerState != nil { return Color.teal.opacity(0.07) }
        return Color.white.opacity(0.04)
    }

    private var borderColor: Color {
        if isCompleted       { return Color(red: 0.28, green: 0.85, blue: 0.58).opacity(0.30) }
        if timerState != nil { return Color.teal.opacity(0.45) }
        return Color.white.opacity(0.08)
    }

    var body: some View {
        taskContent
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.ultraThinMaterial)
            .background(bgColor)
            .cornerRadius(14)
            .overlay(RoundedRectangle(cornerRadius: 14)
                .strokeBorder(borderColor, lineWidth: 1.5))
            .shadow(color: .black.opacity(0.08), radius: 6, y: 2)
            .opacity(isCompleted ? 0.70 : 1)
            .onTapGesture { if !isCompleted && timerState == nil { onTap() } }
            .animation(.easeOut(duration: 0.18), value: isCompleted)
    }

    @ViewBuilder
    private var taskContent: some View {
        if let timer = timerState {
            TaskTimerRing(timer: timer)
        } else {
            TaskNormalContent(task: task, isCompleted: isCompleted)
        }
    }
}

// MARK: - Timer Ring
struct TaskTimerRing: View {
    let timer: TaskTimerState
    @State private var pulse = false

    var body: some View {
        HStack {
            Spacer()
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.07), lineWidth: 6)
                    .frame(width: 70, height: 70)
                Circle()
                    .trim(from: 0, to: CGFloat(timer.progress))
                    .stroke(
                        LinearGradient(colors: [Color.teal, Color.tealLight],
                                       startPoint: .leading, endPoint: .trailing),
                        style: StrokeStyle(lineWidth: 6, lineCap: .round)
                    )
                    .frame(width: 70, height: 70)
                    .rotationEffect(.degrees(-90))
                    .animation(.linear(duration: 1), value: timer.progress)
                Text(timer.displayText)
                    .font(.system(size: 15, weight: .bold, design: .monospaced))
                    .foregroundColor(Color.white.opacity(0.86))
            }
            .scaleEffect(pulse ? 1.03 : 1)
            .onAppear {
                withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) {
                    pulse = true
                }
            }
            .padding(.vertical, 8)
            Spacer()
        }
    }
}

// MARK: - Normal Task Content
struct TaskNormalContent: View {
    let task: TaskItem
    let isCompleted: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            taskHeader
            taskFooter
        }
    }

    private var taskHeader: some View {
        HStack(alignment: .top, spacing: 11) {
            checkbox
            Text(task.name)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(isCompleted ? Color.white.opacity(0.38) : Color.white.opacity(0.84))
                .strikethrough(isCompleted, color: Color.white.opacity(0.22))
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var checkbox: some View {
        ZStack {
            Circle()
                .fill(isCompleted
                    ? Color(red: 0.28, green: 0.85, blue: 0.58).opacity(0.18)
                    : Color.clear)
                .frame(width: 22, height: 22)
            Circle()
                .strokeBorder(
                    isCompleted
                        ? Color(red: 0.28, green: 0.85, blue: 0.58)
                        : Color.white.opacity(0.20),
                    lineWidth: 1.5)
                .frame(width: 22, height: 22)
            if isCompleted {
                Image(systemName: "checkmark")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundColor(Color(red: 0.28, green: 0.85, blue: 0.58))
            }
        }
        .padding(.top, 1)
        .animation(.spring(response: 0.28), value: isCompleted)
    }

    private var taskFooter: some View {
        HStack(spacing: 0) {
            durationLabel
            if task.isAI { aiLabel }
            Spacer()
            rewardLabels
        }
    }

    private var durationLabel: some View {
        HStack(spacing: 4) {
            Image(systemName: "clock").font(.system(size: 10))
            Text(task.duration).font(.system(size: 11, design: .monospaced))
        }
        .foregroundColor(Color.white.opacity(0.28))
        .padding(.leading, 33)
    }

    private var aiLabel: some View {
        HStack(spacing: 3) {
            Image(systemName: "sparkles").font(.system(size: 9))
            Text("AI").font(.system(size: 10, weight: .semibold))
        }
        .foregroundColor(Color(red: 0.52, green: 0.90, blue: 0.88))
        .padding(.horizontal, 7).padding(.vertical, 2)
        .background(Color.teal.opacity(0.13))
        .cornerRadius(5)
        .overlay(RoundedRectangle(cornerRadius: 5)
            .strokeBorder(Color.teal.opacity(0.24), lineWidth: 1))
        .padding(.leading, 8)
    }

    private var rewardLabels: some View {
        HStack(spacing: 10) {
            HStack(spacing: 3) {
                Image(systemName: "bitcoinsign.circle.fill")
                    .font(.system(size: 11))
                    .foregroundColor(Color(red: 1.0, green: 0.80, blue: 0.30))
                Text("+\(task.coins)")
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundColor(Color(red: 1.0, green: 0.80, blue: 0.30))
            }
            HStack(spacing: 3) {
                Image(systemName: "heart.fill")
                    .font(.system(size: 10))
                    .foregroundColor(Color(red: 1.0, green: 0.55, blue: 0.68))
                Text("+\(task.bond)")
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundColor(Color(red: 1.0, green: 0.55, blue: 0.68))
            }
        }
    }
}
