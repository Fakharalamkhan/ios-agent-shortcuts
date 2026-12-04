import SwiftUI

/// Tab 3 — Personal German Notes Pages with Built-In AI Agent Assistant (check, correct, write, expand).
struct NotesView: View {
    @EnvironmentObject private var store: AppStore
    @State private var activeNote: PersonalNote? = nil

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                // Header
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Personal Notes")
                            .font(.system(size: 28, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                        Text("\(store.notes.count) note \(store.notes.count == 1 ? "page" : "pages") • Coach can read & edit too")
                            .font(.caption)
                            .foregroundStyle(GlassTheme.textSecondary)
                    }
                    Spacer()
                    Button {
                        let fresh = PersonalNote(title: "", body: "")
                        activeNote = fresh
                    } label: {
                        Label("New", systemImage: "plus")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(
                                Capsule()
                                    .fill(GlassTheme.ctaGradient)
                                    .overlay(Capsule().strokeBorder(Color.white.opacity(0.22), lineWidth: 1))
                            )
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 12)

                if store.notes.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Create your first German note page")
                            .font(.headline)
                            .foregroundStyle(.white)
                        Text("Write essays, class notes, or study plans — then ask the built-in AI inside any note to check your German, correct mistakes, or add examples. You can also tell your Coach to create or edit notes for you.")
                            .font(.caption)
                            .foregroundStyle(GlassTheme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .glassCard(cornerRadius: 20)
                } else {
                    LazyVStack(spacing: 12) {
                        ForEach(store.notes) { note in
                            Button {
                                activeNote = note
                            } label: {
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack {
                                        Text(note.title.isEmpty ? "Untitled Note" : note.title)
                                            .font(.headline)
                                            .foregroundStyle(.white)
                                            .lineLimit(1)
                                        Spacer()
                                        Text(note.updatedAt, style: .relative)
                                            .font(.caption2)
                                            .foregroundStyle(GlassTheme.textMuted)
                                    }

                                    if !note.body.isEmpty {
                                        Text(note.body)
                                            .font(.subheadline)
                                            .foregroundStyle(GlassTheme.textSecondary)
                                            .lineLimit(3)
                                            .multilineTextAlignment(.leading)
                                    }
                                }
                                .padding(16)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .glassCard(cornerRadius: 20)
                            }
                            .buttonStyle(.plain)
                            .contextMenu {
                                Button(role: .destructive) {
                                    withAnimation { store.deleteNote(note.id) }
                                } label: {
                                    Label("Delete Note", systemImage: "trash")
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 24)
        }
        .sheet(item: $activeNote) { note in
            NoteEditorSheet(note: note)
                .environmentObject(store)
        }
    }
}

/// Full Personal Note Editor with built-in Gemini AI Agent bar (Correct German, Rewrite for Level, Write/Expand).
struct NoteEditorSheet: View {
    @EnvironmentObject private var store: AppStore
    @ObservedObject private var voice = GermanVoiceService.shared
    @Environment(\.dismiss) private var dismiss

    @State private var noteId: UUID
    @State private var title: String
    @State private var noteBody: String
    @State private var agentInstruction: String = ""
    @State private var isAssisting: Bool = false
    @State private var assistResult: NoteAssistResult? = nil

    init(note: PersonalNote) {
        _noteId = State(initialValue: note.id)
        _title = State(initialValue: note.title)
        _noteBody = State(initialValue: note.body)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AmbientGlassBackground()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        // Title Field
                        VStack(alignment: .leading, spacing: 6) {
                            Text("NOTE TITLE")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(GlassTheme.textMuted)
                            TextField(
                                "",
                                text: $title,
                                prompt: Text("e.g. A2 Exam Notes, My Day in German").foregroundStyle(GlassTheme.textMuted)
                            )
                            .font(.headline)
                            .foregroundStyle(.white)
                            .tint(GlassTheme.lavenderGlow)
                            .padding(14)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(GlassTheme.inputWell)
                                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(GlassTheme.innerBorder, lineWidth: 1))
                            )
                        }

                        // Note Body Editor
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text("NOTE CONTENT")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(GlassTheme.textMuted)
                                Spacer()
                                if !noteBody.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                    Button {
                                        voice.speak(noteBody, slow: store.slowVoiceDefault)
                                    } label: {
                                        Label("Read Aloud", systemImage: "speaker.wave.2.fill")
                                            .font(.caption2.weight(.semibold))
                                            .foregroundStyle(GlassTheme.warmChampagne)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }

                            ZStack(alignment: .topLeading) {
                                if noteBody.isEmpty {
                                    Text("Write your German notes, sentences, or draft here...")
                                        .font(.subheadline)
                                        .foregroundStyle(GlassTheme.textMuted)
                                        .padding(.horizontal, 15)
                                        .padding(.vertical, 18)
                                        .allowsHitTesting(false)
                                }
                                TextEditor(text: $noteBody)
                                    .scrollContentBackground(.hidden)
                                    .foregroundStyle(.white)
                                    .tint(GlassTheme.lavenderGlow)
                                    .font(.subheadline)
                                    .frame(minHeight: 160)
                                    .padding(10)
                            }
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(GlassTheme.inputWell)
                                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(GlassTheme.innerBorder, lineWidth: 1))
                            )
                        }

                        // Built-in AI Agent Bar for this Note
                        VStack(alignment: .leading, spacing: 12) {
                            Label("Ask Coach on This Note", systemImage: "sparkles")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(GlassTheme.lavenderGlow)

                            // Quick 1-tap AI action pills
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    quickPill("Correct German", instruction: "Check and correct all German grammar and spelling mistakes, keeping my meaning.")
                                    quickPill("Rewrite for \(store.targetLevel.rawValue)", instruction: "Rewrite this note cleanly at \(store.targetLevel.rawValue) German level.")
                                    quickPill("Add Examples", instruction: "Add 3 short example sentences in Present and Past (Perfekt) tense related to this note.")
                                }
                            }

                            // Custom instruction box
                            HStack(spacing: 8) {
                                TextField(
                                    "",
                                    text: $agentInstruction,
                                    prompt: Text("Ask agent to check, write, or edit...").foregroundStyle(GlassTheme.textMuted)
                                )
                                .foregroundStyle(.white)
                                .tint(GlassTheme.lavenderGlow)
                                .font(.subheadline)
                                .submitLabel(.send)
                                .onSubmit { runCustomAssist() }

                                Button(action: runCustomAssist) {
                                    if isAssisting {
                                        ProgressView().tint(.white).frame(width: 34, height: 34)
                                    } else {
                                        Image(systemName: "arrow.up")
                                            .font(.system(size: 14, weight: .bold))
                                            .foregroundStyle(.white)
                                            .frame(width: 34, height: 34)
                                            .background(Circle().fill(GlassTheme.ctaGradient))
                                    }
                                }
                                .disabled(agentInstruction.trimmingCharacters(in: .whitespaces).isEmpty || isAssisting)
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 9)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(GlassTheme.inputWell)
                                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(GlassTheme.innerBorder, lineWidth: 1))
                            )

                            // AI Suggestion Preview + Apply button
                            if let res = assistResult {
                                VStack(alignment: .leading, spacing: 10) {
                                    Text(res.feedback)
                                        .font(.caption.weight(.medium))
                                        .foregroundStyle(GlassTheme.warmChampagne)
                                        .fixedSize(horizontal: false, vertical: true)

                                    Text(res.revisedBody)
                                        .font(.caption)
                                        .foregroundStyle(.white)
                                        .padding(10)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .background(RoundedRectangle(cornerRadius: 12).fill(GlassTheme.innerSurface))

                                    HStack(spacing: 10) {
                                        Button {
                                            if !res.revisedTitle.isEmpty { title = res.revisedTitle }
                                            noteBody = res.revisedBody
                                            assistResult = nil
                                            store.showToast("Applied Coach edits to note")
                                        } label: {
                                            Label("Apply to Note", systemImage: "checkmark")
                                                .font(.caption.weight(.semibold))
                                                .foregroundStyle(.white)
                                                .frame(maxWidth: .infinity, minHeight: 40)
                                                .background(Capsule().fill(GlassTheme.ctaGradient))
                                        }
                                        .buttonStyle(.plain)

                                        Button {
                                            assistResult = nil
                                        } label: {
                                            Text("Dismiss")
                                                .font(.caption.weight(.semibold))
                                                .foregroundStyle(GlassTheme.textSecondary)
                                                .padding(.horizontal, 14)
                                                .frame(minHeight: 40)
                                                .background(Capsule().fill(GlassTheme.innerSurface))
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                                .padding(12)
                                .background(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .fill(GlassTheme.violetGlow.opacity(0.14))
                                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(GlassTheme.lavenderGlow.opacity(0.35), lineWidth: 1))
                                )
                            }
                        }
                        .padding(16)
                        .glassCard(cornerRadius: 20)
                    }
                    .padding(20)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .navigationTitle(title.isEmpty ? "New Note" : title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        let finalTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
                        let finalBody = noteBody.trimmingCharacters(in: .whitespacesAndNewlines)
                        if !finalTitle.isEmpty || !finalBody.isEmpty {
                            store.saveNote(PersonalNote(
                                id: noteId,
                                title: finalTitle.isEmpty ? "German Note" : finalTitle,
                                body: finalBody
                            ))
                        }
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .tint(GlassTheme.lavenderGlow)
        .preferredColorScheme(.dark)
    }

    private func quickPill(_ label: String, instruction: String) -> some View {
        Button {
            runAssist(instruction: instruction)
        } label: {
            Text(label)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(
                    Capsule()
                        .fill(GlassTheme.innerSurface)
                        .overlay(Capsule().strokeBorder(GlassTheme.lavenderGlow.opacity(0.35), lineWidth: 1))
                )
        }
        .disabled(isAssisting)
        .buttonStyle(.plain)
    }

    private func runCustomAssist() {
        let instr = agentInstruction.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !instr.isEmpty else { return }
        agentInstruction = ""
        runAssist(instruction: instr)
    }

    private func runAssist(instruction: String) {
        isAssisting = true
        Task {
            assistResult = await GermanCoachService.shared.assistWithNote(
                title: title,
                body: noteBody,
                instruction: instruction,
                targetLevel: store.targetLevel,
                vocabulary: store.vocabulary,
                apiKey: store.geminiAPIKey
            )
            isAssisting = false
        }
    }
}
