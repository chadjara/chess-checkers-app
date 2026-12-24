import GameCore
import SwiftUI

/// The round emblem of a rank.
struct RankBadge: View {
    let rank: Rank
    var isEarned = true
    @ScaledMetric private var size: CGFloat

    @Environment(\.theme) private var theme

    init(rank: Rank, isEarned: Bool = true, size: CGFloat = 52) {
        self.rank = rank
        self.isEarned = isEarned
        _size = ScaledMetric(wrappedValue: size, relativeTo: .title2)
    }

    var body: some View {
        Image(systemName: isEarned ? rank.symbol : "lock.fill")
            .font(.system(size: size * 0.42, weight: .semibold))
            .foregroundStyle(isEarned ? AnyShapeStyle(theme.board.highlight) : AnyShapeStyle(.secondary))
            .frame(width: size, height: size)
            .background(isEarned ? theme.board.highlightEdge : theme.background, in: .circle)
            .overlay { Circle().strokeBorder(theme.accent, lineWidth: isEarned ? size * 0.05 : 0) }
            .accessibilityHidden(true)
    }
}

/// The way into the campaign from the home screen.
struct CampaignCard: View {
    let open: () -> Void

    @Environment(\.theme) private var theme
    @Environment(CampaignTracker.self) private var campaign

    var body: some View {
        Button(action: open) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Campaign").font(.system(.title2, design: theme.titleDesign).bold())
                        Text("Climb the ranks, one chapter at a time")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right")
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 20) { standings }
                    VStack(alignment: .leading, spacing: 10) { standings }
                }
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(18)
            .background(theme.panel, in: .rect(cornerRadius: 20))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("open-campaign")
    }

    private var standings: some View {
        ForEach(GameKind.allCases, id: \.self) { kind in
            HStack(spacing: 10) {
                RankBadge(rank: campaign[kind].rank, size: 38)
                VStack(alignment: .leading, spacing: 0) {
                    Text(campaign[kind].rank.title).font(.headline)
                    Text("\(kind.title) \(campaign[kind].rating)")
                        .font(.footnote)
                        .foregroundStyle(theme.accent)
                }
                .fixedSize(horizontal: true, vertical: false)
            }
        }
    }
}

/// Shows what a finished ranked game did to the rating.
struct RankedResultView: View {
    let result: RankedResult

    @Environment(\.theme) private var theme

    var body: some View {
        VStack(spacing: 6) {
            Text(change)
                .font(.headline)
                .foregroundStyle(theme.accent)
            if let rank = result.newRank {
                HStack(spacing: 10) {
                    RankBadge(rank: rank, size: 40)
                    Text("New rank: \(rank.title)").font(.headline)
                }
            }
        }
        .padding(.top, 4)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("ranked-result")
    }

    private var change: String {
        let sign = result.change > 0 ? "+" : result.change < 0 ? "−" : ""
        return String(localized: "Rating \(result.after) (\(sign)\(abs(result.change)))")
    }
}

/// The rank, the rating, and how far it is to the next rank.
struct StandingView: View {
    let kind: GameKind
    let record: RankedRecord

    @Environment(\.theme) private var theme
    @State private var isShowingRanks = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 16) {
                RankBadge(rank: record.rank, size: 72)
                VStack(alignment: .leading, spacing: 2) {
                    Text(record.rank.title)
                        .font(.system(.title, design: theme.titleDesign).bold())
                    Text("Rating \(record.rating)")
                        .font(.headline)
                        .foregroundStyle(theme.accent)
                    Text("Won \(record.wins), drew \(record.draws), lost \(record.losses)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("standing")
            if let next = record.rank.next {
                // New players begin at the starting rating, so the first bar starts there.
                let start = max(record.rank.minimumRating, Rating.start)
                let done = Double(max(record.rating - start, 0)) / Double(next.minimumRating - start)
                VStack(alignment: .leading, spacing: 6) {
                    ProgressView(value: min(done, 1)).tint(theme.accent)
                    Text("\(next.minimumRating - record.rating) points to \(next.title)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
            }
            DisclosureGroup("All ranks", isExpanded: $isShowingRanks) {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(Rank.allCases, id: \.self) { rank in
                        let isEarned = rank.rawValue <= record.rank.rawValue
                        HStack(spacing: 12) {
                            RankBadge(rank: rank, isEarned: isEarned, size: 34)
                            Text(rank.title).fontWeight(rank == record.rank ? .semibold : .regular)
                            Spacer()
                            Text(rank.minimumRating, format: .number)
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityValue(isEarned ? Text("Earned") : Text("Not earned yet"))
                    }
                    Text("""
                        Beating a stronger opponent raises your rating more. Losing lowers it, \
                        but a rank you have earned is yours to keep.
                        """)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .padding(.top, 12)
            }
        }
        .padding(18)
        .background(theme.panel, in: .rect(cornerRadius: 20))
    }
}
