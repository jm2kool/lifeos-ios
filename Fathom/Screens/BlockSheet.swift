import SwiftUI

/// Plan a block, or change one. Everything is already filled in, so adding one is usually a single tap.
struct BlockSheet: View {
    @Environment(Store.self) private var store
    @Environment(Ship.self) private var ship
    @Environment(\.dismiss) private var dismiss
    @State var block: Block
    var isNew: Bool
    @State private var picksTime = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                HStack(alignment: .top) {
                    TextField(placeholder, text: $block.title, axis: .vertical).font(.story(28, .medium)).foregroundStyle(Color.foam).submitLabel(.done).lineLimit(1...3)
                    if !isNew, stage > 0 { CreatureView(kind: .stray(ship.look(block, stage), joy: 0), size: 74).padding(.top, -18).padding(.trailing, -8) }
                }
                if !isNew, stage > 0, block.status == .planned {
                    Text("\(Strays.name(for: block.id)) lives here. \(block.pushCount > 0 ? Words.pushes(block.pushCount).capitalizedFirst : "Slipped by"). \(Voice.worth(block, stage, owed: store.owed(block) ?? 0))")
                        .font(.subheadline).foregroundStyle(Color.haze)
                }
                SubjectChips(chosen: $block.subjectId).onChange(of: block.subjectId) { block.chapters = [] }
                if let s = block.subjectId, !store.chapters(of: s).isEmpty { chapters(s) }
                when
                if !isNew { actions }
            }
            .padding(.horizontal, 22).padding(.top, 30).padding(.bottom, 20)
        }
        .safeAreaInset(edge: .bottom) { SheetButton(title: isNew ? "Add it" : "Save") { save() }.disabled(clash != nil && retimed) }
        // Tall enough for the times and what the block has left to clear the button.
        .presentationDetents([isNew ? .medium : .fraction(0.75), .large])
        .presentationDragIndicator(.visible)
        .scrollDismissesKeyboard(.interactively)
    }

    private var stage: Int { Strays.stage(of: block, at: store.now) }
    /// Whether saving would put it somewhere new. One that's in a meal already can still be renamed.
    private var retimed: Bool { isNew || store.block(block.id).map { $0.startAt != block.startAt || $0.duration != block.duration } ?? true }
    private var placeholder: String { store.names(block) ?? store.subject(block.subjectId)?.name ?? "What is it?" }

    private func chapters(_ s: UUID) -> some View {
        Menu {
            // As many as it covers. The menu stays open while you pick.
            ForEach(store.chapters(of: s)) { c in
                Toggle(name(c), isOn: Binding(get: { block.chapters.contains(c.id) }, set: { on in
                    if on { block.chapters.append(c.id) } else { block.chapters.removeAll { $0 == c.id } }
                }))
            }
        } label: {
            HStack {
                Text(store.names(block) ?? "Which chapters?").foregroundStyle(store.names(block) == nil ? Color.haze : .foam).lineLimit(3).multilineTextAlignment(.leading)
                Spacer()
                Image(systemName: "chevron.up.chevron.down").font(.footnote).foregroundStyle(Color.deep)
            }
            .padding(.horizontal, 16).padding(.vertical, 12).frame(minHeight: 48).key(in: RoundedRectangle(cornerRadius: 18))
        }
        .menuActionDismissBehavior(.disabled).accessibilityIdentifier("chapters")
        .glassEffect(.regular.interactive(), in: RoundedRectangle(cornerRadius: 18))
    }

    private func name(_ c: Chapter) -> String { [c.number.map { "\($0)." }, c.title.nonEmpty].compactMap { $0 }.joined(separator: " ") }

    // MARK: When

    private var when: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("\(Words.day(block.startAt)), \(Words.time(block.startAt))").font(.story(21)).foregroundStyle(Color.foam).contentTransition(.numericText())
                Spacer()
                Menu {
                    ForEach([25, 45, 60, 90], id: \.self) { m in Button(Words.minutes(m)) { block.endAt = block.startAt.addingTimeInterval(Double(m * 60)) } }
                } label: { Text(Words.minutes(Int(block.duration / 60))).font(.subheadline.weight(.medium)).foregroundStyle(Color.lamp).padding(.vertical, 8) }
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    // Small ones first: the free times below are a quarter of an hour apart, and most are a real move.
                    ForEach(nudges, id: \.self) { m in
                        Button { if let from = saved?.startAt { withAnimation(.snappy) { set(from.addingTimeInterval(Double(m * 60))) }; Feel.tick() } } label: {
                            Text("+\(m) min").font(.subheadline.weight(.medium)).foregroundStyle(block.startAt == saved?.startAt.addingTimeInterval(Double(m * 60)) ? Color.lamp : .foam)
                                .padding(.horizontal, 14).frame(height: 38).key()
                        }
                        .buttonStyle(.plain).glassEffect(.regular.interactive(), in: Capsule()).accessibilityLabel("\(m) minutes later").accessibilityIdentifier("nudge-\(m)")
                    }
                    ForEach(openings, id: \.self) { d in
                        Button { withAnimation(.snappy) { set(d) }; Feel.tick() } label: {
                            Text("\(Calendar.current.isDate(d, inSameDayAs: store.now) ? "" : Words.day(d) + " ")\(Words.time(d))").font(.subheadline.weight(.medium))
                                .foregroundStyle(d == block.startAt ? Color.lamp : .foam).padding(.horizontal, 14).frame(height: 38).key()
                        }
                        .buttonStyle(.plain).glassEffect(.regular.interactive(), in: Capsule())
                    }
                    Button { withAnimation(.snappy) { picksTime.toggle() } } label: { Image(systemName: "clock").foregroundStyle(Color.haze).frame(width: 44, height: 38).key() }
                        .buttonStyle(.plain).glassEffect(.regular.interactive(), in: Capsule()).accessibilityLabel("Pick a time")
                }
                .padding(.horizontal, 22)
            }
            .padding(.horizontal, -22).scrollClipDisabled()
            if picksTime {
                DatePicker("Starts", selection: Binding(get: { block.startAt }, set: { set($0) }), displayedComponents: [.date, .hourAndMinute]).datePickerStyle(.graphical).tint(.lamp)
            }
            allowance
            if let clash { Label(clash, systemImage: "fork.knife").font(.footnote).foregroundStyle(Color.coral) }
        }
    }

    /// The block as it was before this sheet touched it.
    private var saved: Block? { isNew ? nil : store.block(block.id) }
    /// Only while they'd still be ahead.
    private var nudges: [Int] {
        guard let b = saved, b.status == .planned else { return [] }
        return [5, 10].filter { b.startAt.addingTimeInterval(Double($0 * 60)) > store.now }
    }

    /// How many nudges and moves it has left. Once a new time is picked, what that would cost.
    @ViewBuilder private var allowance: some View {
        if let b = saved, let line = store.allowance(b) {
            let l = store.left(b), price = store.price(b, to: block.startAt), said = l.flatMap { Voice.price(price, $0) }
            // Coral when it costs, or when the next one would.
            let costs = said == nil || price.counts ? l?.moves == 0 : false
            VStack(alignment: .leading, spacing: 3) {
                Text(said.map { $0.capitalizedFirst + "." } ?? line).font(.footnote.weight(.semibold)).foregroundStyle(costs ? Color.coral : said == nil ? .foam : .lamp)
                if let l, price != .nudge { Text(Voice.explains(l, owed: store.owed(b) ?? 0)).font(.footnote).foregroundStyle(Color.haze) }
            }
            .accessibilityElement(children: .combine).accessibilityIdentifier("allowance")
        }
    }

    /// The next few free gaps, so picking a time is a tap.
    private var openings: [Date] {
        var out: [Date] = [], busy = store.busy(except: block.id), from = store.now
        for _ in 0..<5 {
            guard let d = store.schedule.firstOpening(after: from, length: block.duration, busy: busy) else { break }
            out.append(d)
            busy.append(Span(start: d, end: d.addingTimeInterval(block.duration + 5400)))
            from = d
        }
        return out
    }

    private func set(_ d: Date) {
        let long = block.duration
        block.startAt = d
        block.endAt = d.addingTimeInterval(long)
    }

    private var clash: String? {
        guard block.status == .planned, let m = store.schedule.meals(on: block.startAt).first(where: { $0.span.overlaps(block.span) }) else { return nil }
        return "That runs into \(m.name.lowercased()). It stays free."
    }

    // MARK: Doing things

    private var actions: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                if block.status == .planned { action("Dive now", "arrow.down", .lamp) { dismiss(); ship.dive(store.block(block.id)) } }
                if block.status == .done {
                    action("Not done after all", "arrow.uturn.backward", .foam) { ship.reopen(block); dismiss() }
                } else if let b = store.block(block.id), Calendar.current.isDate(b.startAt, inSameDayAs: store.now) {
                    // Only what's on today can be completed.
                    action("Complete", "checkmark", .foam) { ship.complete(b); dismiss() }
                }
            }
            HStack(spacing: 10) {
                if block.status == .planned, stage > 0 {
                    // Dropping it for good is allowed. It's better than carrying it around.
                    action("Let it go", "wind", .haze) {
                        guard let old = store.block(block.id) else { return }
                        var b = old
                        b.status = .letGo
                        store.put(b)
                        store.toast = .init(text: "\(Strays.name(for: b.id)) swam off happily.") { store.put(old) }
                        dismiss()
                    }
                }
                action("Delete", "trash", Color(hex: "#FF8E86")) {
                    guard let old = store.block(block.id) else { return }
                    store.delete(old)
                    store.toast = .init(text: "Deleted \(store.title(old)).") { store.put(old) }
                    dismiss()
                }
            }
        }
    }

    private func action(_ title: String, _ symbol: String, _ color: Color, _ act: @escaping () -> Void) -> some View {
        Button(action: act) {
            Label(title, systemImage: symbol).font(.subheadline.weight(.medium)).foregroundStyle(color).lineLimit(1).minimumScaleFactor(0.8).frame(maxWidth: .infinity, minHeight: 48).key(in: RoundedRectangle(cornerRadius: 18))
        }
        .buttonStyle(.plain).glassEffect(.regular.interactive(), in: RoundedRectangle(cornerRadius: 18))
    }

    private func save() {
        block.title = block.title.trimmingCharacters(in: .whitespacesAndNewlines)
        if isNew {
            store.put(block)
            Feel.tug()
        } else if let old = store.block(block.id) {
            // The new time goes through `move`, so putting it off from here counts too.
            var b = block
            let changed = retimed
            b.startAt = old.startAt
            b.endAt = old.startAt.addingTimeInterval(block.duration)
            store.put(b)
            if changed { withAnimation(.snappy) { store.move(b, to: block.startAt) } }
        }
        dismiss()
    }
}

struct SubjectChips: View {
    @Environment(Store.self) private var store
    @Binding var chosen: UUID?

    var body: some View {
        ScrollViewReader { reader in
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(store.subjects) { s in
                    let on = chosen == s.id
                    Button { chosen = on ? nil : s.id; Feel.tick() } label: {
                        HStack(spacing: 7) {
                            Circle().fill(on ? Color.black.opacity(0.45) : Color(hex: s.color)).frame(width: 7, height: 7)
                            Text(s.name).font(.subheadline.weight(.medium)).foregroundStyle(on ? Color.black : .foam)
                        }
                        .padding(.horizontal, 14).frame(height: 38).key(!on)
                    }
                    .buttonStyle(.plain)
                    .glassEffect(on ? .regular.tint(Color(hex: s.color)).interactive() : .regular.interactive(), in: Capsule())
                    .accessibilityAddTraits(on ? .isSelected : []).id(s.id)
                }
            }
            .padding(.horizontal, 22)
        }
        .padding(.horizontal, -22).scrollClipDisabled()
        // With ten of them, the chosen one can start off the edge.
        .onChange(of: chosen, initial: true) { _, s in if let s { withAnimation(.smooth) { reader.scrollTo(s, anchor: .center) } } }
        }
    }
}

struct SheetButton: View {
    var title: String
    var act: () -> Void
    @Environment(\.isEnabled) private var on

    var body: some View {
        Button(action: act) {
            Text(title).font(.system(size: 18, weight: .bold)).foregroundStyle(Color(hex: "#241503")).frame(maxWidth: .infinity, minHeight: 54).contentShape(Capsule())
        }
        .buttonStyle(.plain).lampGlass().opacity(on ? 1 : 0.4).padding(.horizontal, 22).padding(.bottom, 8)
        .accessibilityIdentifier("save")
    }
}

extension View {
    /// For anything you tap or type in on a sheet. Glass on a glass sheet can't be seen, so it gets a faint fill,
    /// and all of it takes the tap, not just the words.
    func key(_ filled: Bool = true, in shape: some Shape = Capsule()) -> some View {
        background(Color.white.opacity(filled ? 0.075 : 0), in: shape).contentShape(shape)
    }
}

extension String {
    var nonEmpty: String? { isEmpty ? nil : self }
}
