import SwiftUI

struct DashboardView: View {
    @Bindable var model: AppModel
    private let language = AppLanguage.current

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            header
            content
            footer
        }
        .padding(16)
        .frame(width: 380, height: 500, alignment: .topLeading)
        .background(.regularMaterial)
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(language.t("app.title"))
                    .font(.title3.bold())
                Text(model.server)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer()
            Button(action: model.refresh) {
                if model.isRefreshing {
                    ProgressView().controlSize(.small)
                } else {
                    Image(systemName: "arrow.clockwise")
                }
            }
            .buttonStyle(.borderless)
            .help(language.t("action.refresh"))
        }
    }

    @ViewBuilder private var content: some View {
        switch model.state {
        case .loading:
            Spacer()
            ProgressView(language.t("status.loading"))
                .frame(maxWidth: .infinity)
            Spacer()
        case .loginNeeded:
            loginView(message: language.t("error.noConfig"))
        case .waitingForApproval(let code, _):
            loginView(message: code)
        case .error(let message):
            errorView(message)
        case .ready(let data):
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    todaySection(data)
                    rankSection(data.me)
                    linksSection(data.me)
                }
            }
        }
    }

    private func loginView(message: String) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle(language.t("status.login"))
            Text(message)
                .font(.body)
                .foregroundStyle(.secondary)
            Button(language.t("action.login")) {
                model.beginDeviceLogin()
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
    }

    private func errorView(_ message: String) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle(language.t("status.error"))
            Text(message)
                .font(.body)
                .foregroundStyle(.secondary)
            Button(language.t("action.refresh")) {
                model.refresh()
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
    }

    private func todaySection(_ data: DashboardData) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                sectionTitle(language.t("today.title"))
                Spacer()
                Text(language.t("note.price"))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            if let today = data.today, !today.models.isEmpty {
                HStack(alignment: .firstTextBaseline) {
                    Text(today.total.tokenText ?? "0")
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                    Spacer()
                    Text(today.total.rmb ?? "")
                        .font(.title3.bold())
                        .foregroundStyle(.secondary)
                }
                ForEach(today.models) { item in
                    HStack(spacing: 10) {
                        Text(item.model)
                            .font(.callout.weight(.medium))
                            .lineLimit(1)
                        Spacer()
                        Text(item.tokenText)
                            .font(.callout.monospacedDigit())
                        Text(item.rmb ?? "")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .frame(width: 52, alignment: .trailing)
                    }
                    .padding(.vertical, 2)
                }
            } else {
                Text(language.t("today.empty"))
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 8)
            }
        }
        .padding(12)
        .background(.background.opacity(0.7), in: RoundedRectangle(cornerRadius: 10))
    }

    private func rankSection(_ me: MeResponse) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle(language.t("rank.title"))
            RankRow(label: language.t("rank.today"), info: me.ranks?["today"], language: language)
            RankRow(label: language.t("rank.month"), info: me.ranks?["month"], language: language)
            let all = me.ranks?["all"] ?? .init(rank: me.rank, total: me.total, beat: me.beat)
            RankRow(label: language.t("rank.all"), info: all, language: language)
        }
        .padding(12)
        .background(.background.opacity(0.7), in: RoundedRectangle(cornerRadius: 10))
    }

    private func linksSection(_ me: MeResponse) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle(language.t("links.title"))
            HStack {
                LinkTile(title: language.t("links.home"), systemImage: "house", action: { model.open(.home) })
                LinkTile(title: language.t("links.board"), systemImage: "trophy", action: { model.open(.board) })
                LinkTile(title: language.t("links.profile"), systemImage: "person.crop.circle", action: { model.open(.profile) })
            }
        }
        .padding(12)
        .background(.background.opacity(0.7), in: RoundedRectangle(cornerRadius: 10))
    }

    private var footer: some View {
        HStack {
            if case .ready(let data) = model.state {
                Text("\(language.t("note.updated")) \(data.loadedAt.formatted(date: .omitted, time: .shortened))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button(language.t("action.quit")) {
                NSApp.terminate(nil)
            }
            .buttonStyle(.borderless)
        }
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.headline)
    }
}

private struct RankRow: View {
    let label: String
    let info: MeResponse.RankInfo?
    let language: AppLanguage

    var body: some View {
        HStack {
            Text(label)
                .font(.callout.weight(.medium))
            Spacer()
            if let rank = info?.rank, let total = info?.total, total > 0 {
                Text("#\(rank) / \(total)")
                    .font(.callout.monospacedDigit())
                Text("\(language.t("rank.beat")) \(String(format: "%.1f", info?.beat ?? 0))%")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Text(language.t("rank.unranked"))
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

private struct LinkTile: View {
    let title: String
    let systemImage: String
    let action: () -> Void

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: systemImage)
            Text(title)
                .lineLimit(1)
        }
        .font(.caption.weight(.semibold))
        .foregroundStyle(.primary)
        .frame(width: 100, height: 34)
        .background(.gray.opacity(0.16), in: RoundedRectangle(cornerRadius: 8))
        .contentShape(RoundedRectangle(cornerRadius: 8))
        .onTapGesture(perform: action)
    }
}
