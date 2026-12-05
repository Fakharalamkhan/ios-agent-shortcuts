import SwiftUI

/// Tab 3 — Smart Personal German Notes with Search, Tags, 1-Tap Templates, Interactive Read Mode & Extract Vocab.
struct NotesView: View {
    @EnvironmentObject private var store: AppStore
    @State private var activeNote: PersonalNote? = nil
    @State private var searchText: String = ""
    @State private var selectedTag: NoteTag? = nil

    private var filteredNotes: [PersonalNote] {
        store.notes.filter { note in
            let matchesTag = (selectedTag == nil || note.tag == selectedTag)
            let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
            let matchesSearch = q.isEmpty
                || note.title.localizedCaseInsensitiveContains(q)
                || note.body.localizedCaseInsensitiveContains(q)
            return matchesTag && matchesSearch
        }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                // Header
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Personal Notes")
                            .font(.system(size: 28, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                        Text("\(store.notes.count) \(store.notes.count == 1 ? "page" : "pages") • Read, correct & extract vocab")
                            .font(.caption)
                            .foregroundStyle(GlassTheme.textSecondary)
                    }
                    Spacer()
                    Button {
                        activeNote = PersonalNote(title: "", body: "", tag: selectedTag ?? .general)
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

                // Search Bar
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .font(.subheadline)
                        .foregroundStyle(GlassTheme.textMuted)
                    TextField(
                        "",
                        text: $searchText,
                        prompt: Text("Search notes...").foregroundStyle(GlassTheme.textMuted)
                    )
                    .foregroundStyle(.white)
                    .tint(GlassTheme.lavenderGlow)
                    .font(.subheadline)

                    if !searchText.isEmpty {
                        Button { searchText = "" } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(GlassTheme.textMuted)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(GlassTheme.inputWell)
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(GlassTheme.innerBorder, lineWidth: 1))
                )

                // Tag Filter Chips
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        tagChip(label: "All", icon: "tray.full.fill", isSelected: selectedTag == nil) {
                            selectedTag = nil
                        }
                        ForEach(NoteTag.allCases) { tag in
                            tagChip(label: tag.rawValue, icon: tag.icon, isSelected: selectedTag == tag) {
                                selectedTag = tag
                            }
                        }
                    }
                }

                // 1-Tap Quick Templates Strip
                VStack(alignment: .leading, spacing: 8) {
                    Text("QUICK TEMPLATES")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(GlassTheme.warmChampagne)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach([NoteTag.journal, .email, .grammar, .speaking], id: \.id) { tmpl in
                                Button {
                                    activeNote = PersonalNote(
                                        title: tmpl.templateTitle,
                                        body: tmpl.templateBody,
                                        tag: tmpl
                                    )
                                } label: {
                                    Label(tmpl.templateTitle, systemImage: tmpl.icon)
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .background(
                                            Capsule()
                                                .fill(GlassTheme.cardTint)
                                                .overlay(Capsule().strokeBorder(GlassTheme.lavenderGlow.opacity(0.32), lineWidth: 1))
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                // Notes List
                if filteredNotes.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(store.notes.isEmpty ? "Create your first German note page" : "No matching notes")
                            .font(.headline)
                            .foregroundStyle(.white)
                        Text(store.notes.isEmpty
                             ? "Pick a template above or tap + New to write a Tagebuch, email, or study note. Switch to Read Mode inside any note to tap German words for meaning & voice, or extract new vocabulary in 1 tap."
                             : "Try clearing your search or selecting “All” tags.")
                            .font(.caption)
                            .foregroundStyle(GlassTheme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .glassCard(cornerRadius: 20)
                } else {
                    LazyVStack(spacing: 12) {
                        ForEach(filteredNotes) { note in
                            Button {
                                activeNote = note
                            } label: {
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack(spacing: 8) {
                                        Label(note.tag.rawValue, systemImage: note.tag.icon)
                                            .font(.caption2.weight(.semibold))
                                            .foregroundStyle(GlassTheme.lavenderGlow)
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 4)
                                            .background(Capsule().fill(GlassTheme.innerSurface))
                                        Spacer()
                                        Text(note.updatedAt, style: .relative)
                                            .font(.caption2)
                                            .foregroundStyle(GlassTheme.textMuted)
                                    }

                                    Text(note.title.isEmpty ? "Untitled Note" : note.title)
                                        .font(.headline)
                                        .foregroundStyle(.white)
                                        .lineLimit(1)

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
        .scrollDismissesKeyboard(.interactively)
        .sheet(item: $activeNote) { note in
            NoteEditorSheet(note: note)
                .environmentObject(store)
        }
    }

    private func tagChip(label: String, icon: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(label, systemImage: icon)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 11)
                .padding(.vertical, 7)
                .background(
                    Capsule()
                        .fill(isSelected ? AnyShapeStyle(GlassTheme.ctaGradient) : AnyShapeStyle(GlassTheme.cardTint))
                        .overlay(Capsule().strokeBorder(Color.white.opacity(isSelected ? 0.25 : 0.14), lineWidth: 1))
                )
        }
        .buttonStyle(.plain)
    }
}

/// Full Personal Note Editor with Edit/Read Mode (InteractiveGermanText), Tags, Extract Vocab, and Built-In Gemini Coach Bar.
struct NoteEditorSheet: View {
    @EnvironmentObject private var store: AppStore
    @ObservedObject private var voice = GermanVoiceService.shared
    @Environment(\.dismiss) private var dismiss

    @State private var noteId: UUID
    @State private var title: String
    @State private var noteBody: String
    @State private var tag: NoteTag
    @State private var isReadMode: Bool = false
    @State private var agentInstruction: String = ""
    @State private var isAssisting: Bool = false
    @State private var isExtractingVocab: Bool = false
    @State private var assistResult: NoteAssistResult? = nil

    init(note: PersonalNote) {
        _noteId = State(initialValue: note.id)
        _title = State(initialValue: note.title)
        _noteBody = State(initialValue: note.body)
        _tag = State(initialValue: note.tag)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AmbientGlassBackground()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        // Edit / Read Mode Switcher + Tag Picker
                        HStack(spacing: 10) {
                            HStack(spacing: 4) {
                                modePill("Edit", icon: "pencil", active: !isReadMode) { isReadMode = false }
                                modePill("Read", icon: "book.fill", active: isReadMode) { isReadMode = true }
                            }
                            .padding(3)
                            .background(
                                Capsule()
                                    .fill(GlassTheme.cardTint)
                                    .overlay(Capsule().strokeBorder(Color.white.opacity(0.16), lineWidth: 1))
                            )

                            Spacer()

                            Menu {
                                ForEach(NoteTag.allCases) { t in
                                    Button {
                                        tag = t
                                    } label: {
                                        Label(t.rawValue, systemImage: t.icon)
                                    }
                                }
                            } label: {
                                Label(tag.rawValue, systemImage: tag.icon)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(GlassTheme.warmChampagne)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(
                                        Capsule()
                                            .fill(GlassTheme.cardTint)
                                            .overlay(Capsule().strokeBorder(GlassTheme.innerBorder, lineWidth: 1))
                                    )
                            }
                        }

                        // Title Field
                        VStack(alignment: .leading, spacing: 6) {
                            Text("NOTE TITLE")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(GlassTheme.textMuted)
                            TextField(
                                "",
                                text: $title,
                                prompt: Text("e.g. Mein Tagebuch, E-Mail Entwurf").foregroundStyle(GlassTheme.textMuted)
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

                        // Note Content (Edit Mode vs Interactive Tap-Any-Word Read Mode)
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 10) {
                                Text(isReadMode ? "READ MODE (TAP ANY WORD)" : "NOTE CONTENT")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(isReadMode ? GlassTheme.lavenderGlow : GlassTheme.textMuted)
                                Spacer()
                                if !noteBody.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                    Button {
                                        voice.speak(noteBody, slow: store.slowVoiceDefault)
                                    } label: {
                                        Label("Listen", systemImage: "speaker.wave.2.fill")
                                            .font(.caption2.weight(.semibold))
                                            .foregroundStyle(GlassTheme.warmChampagne)
                                    }
                                    .buttonStyle(.plain)

                                    Button {
                                        Task { await extractVocab() }
                                    } label: {
                                        if isExtractingVocab {
                                            ProgressView().tint(.white).scaleEffect(0.7)
                                        } else {
                                            Label("Extract Vocab", systemImage: "bookmark.fill")
                                                .font(.caption2.weight(.semibold))
                                                .foregroundStyle(GlassTheme.lavenderGlow)
                                        }
                                    }
                                    .disabled(isExtractingVocab)
                                    .buttonStyle(.plain)
                                }
                            }

                            if isReadMode {
                                if noteBody.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                    Text("Switch to Edit mode to write German text first.")
                                        .font(.subheadline)
                                        .foregroundStyle(GlassTheme.textMuted)
                                        .padding(16)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .glassCard(cornerRadius: 16)
                                } else {
                                    VStack(alignment: .leading, spacing: 10) {
                                        ForEach(Array(noteBody.components(separatedBy: "\n").enumerated()), id: \.offset) { _, line in
                                            let trimmed = line.trimmingCharacters(in: .whitespaces)
                                            if !trimmed.isEmpty {
                                                InteractiveGermanText(text: trimmed, font: .subheadline, textColor: .white) { word in
                                                    store.selectedWordForInspection = SelectedWordContext(word: word, sentence: trimmed)
                                                }
                                            }
                                        }
                                    }
                                    .padding(14)
                                    .frame(maxWidth: .infinity, minHeight: 140, alignment: .topLeading)
                                    .background(
                                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                                            .fill(GlassTheme.inputWell)
                                            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(GlassTheme.lavenderGlow.opacity(0.32), lineWidth: 1))
                                    )
                                }
                            } else {
                                ZStack(alignment: .topLeading) {
                                    if noteBody.isEmpty {
                                        Text("Write your German notes, journal, or email draft here...")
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
                        }

                        // Built-in AI Agent Bar for this Note
                        VStack(alignment: .leading, spacing: 12) {
                            Label("Ask Coach on This Note", systemImage: "sparkles")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(GlassTheme.lavenderGlow)

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    quickPill("Correct German", instruction: "Check and correct all German grammar and spelling mistakes, keeping my meaning.")
                                    quickPill("Rewrite for \(store.targetLevel.rawValue)", instruction: "Rewrite this note cleanly at \(store.targetLevel.rawValue) German level.")
                                    quickPill("Make Formal", instruction: "Rewrite this German text in polite formal German (Sie-Form) suitable for work or emails.")
                                    quickPill("Add Examples", instruction: "Add 3 short example sentences in Present and Past (Perfekt) tense related to this note.")
                                }
                            }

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

                            // Clear Original -> Corrected Preview + Apply button
                            if let res = assistResult {
                                VStack(alignment: .leading, spacing: 10) {
                                    Text(res.feedback)
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(GlassTheme.warmChampagne)
                                        .fixedSize(horizontal: false, vertical: true)

                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("REVISED GERMAN")
                                            .font(.caption2.weight(.bold))
                                            .foregroundStyle(GlassTheme.success)
                                        Text(res.revisedBody)
                                            .font(.caption)
                                            .foregroundStyle(.white)
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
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
                                body: finalBody,
                                tag: tag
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

    private func modePill(_ label: String, icon: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(label, systemImage: icon)
                .font(.caption.weight(.semibold))
                .foregroundStyle(active ? .white : GlassTheme.textMuted)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Capsule().fill(active ? AnyShapeStyle(GlassTheme.ctaGradient) : AnyShapeStyle(Color.clear)))
        }
        .buttonStyle(.plain)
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

    private func extractVocab() async {
        let trimmed = noteBody.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        isExtractingVocab = true
        let extracted = await GermanCoachService.shared.extractVocabFromNote(
            text: trimmed,
            targetLevel: store.targetLevel,
            existingVocab: store.vocabulary,
            apiKey: store.geminiAPIKey
        )
        isExtractingVocab = false
        if extracted.isEmpty {
            store.showToast("No new vocabulary words found")
        } else {
            for w in extracted {
                store.saveWord(w)
            }
            store.showToast("Extracted \(extracted.count) words to Vocabulary ✓")
        }
    }
}
